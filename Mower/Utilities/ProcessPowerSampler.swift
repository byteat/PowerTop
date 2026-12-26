import Foundation
import AppKit
import Darwin

struct AppPowerSample: Identifiable {
    let pid: Int32
    let name: String
    let cpuPercent: Double
    let estimatedWatts: Double
    var id: Int32 { pid }
}

/// How the software (per-process) power figures were obtained.
enum SoftwarePowerSource: Equatable {
    /// Kernel per-process energy counters (`proc_pid_rusage`, RUSAGE_INFO_V6,
    /// `ri_energy_nj`): measured for processes owned by the current user.
    case measured
    /// Fallback: CPU share × system power from `ps` (older systems or when the
    /// energy counters are unreadable). Always an estimate, never official.
    case estimated
    /// Experimental root mode: the Software Power total is the apportioned
    /// Energy Impact estimate over all root-visible processes (sum of the
    /// per-process ≈W values). Always an estimate, not a kernel measurement.
    case rootEstimate
}

/// One sampling interval's software-side summary.
struct SoftwarePowerReading: Equatable {
    /// Sum of every readable process's measured CPU energy, in watts.
    let watts: Double?
    let source: SoftwarePowerSource
    /// Processes whose energy counter could be read.
    let readableCount: Int
    /// Processes the kernel refused (root / other users; needs privileges).
    let deniedCount: Int
}

/// Per-process software power sampler.
///
/// Preferred source: `proc_pid_rusage(pid, RUSAGE_INFO_V6)` → `ri_energy_nj`,
/// the kernel's own per-process CPU energy counter. Its delta over the actual
/// elapsed time is watts. Only processes owned by the current user can be read
/// without root; system and other users' processes return EPERM and are
/// excluded (they are counted in `deniedCount`, never invented).
///
/// Fallback when the energy counters are unavailable (older macOS): the
/// previous estimate — `ps` CPU share × system power. The UI labels the two
/// modes differently; neither is presented as official per-app watts from
/// Apple, and the measured figure covers CPU energy only (no GPU attribution).
@MainActor
final class ProcessPowerSampler: ObservableObject {
    @Published private(set) var topApps: [AppPowerSample] = []
    @Published private(set) var softwarePower: SoftwarePowerReading?

    /// Preview / screenshot hook: injects caller-supplied sample values without
    /// reading the machine's real running processes. Never called at runtime.
    func setSamplesForPreview(
        _ samples: [AppPowerSample],
        measured: Bool = true,
        totalWatts: Double? = nil,
        readableCount: Int = 0,
        deniedCount: Int = 0
    ) {
        topApps = samples
        if measured {
            let sum = totalWatts ?? samples.reduce(0) { $0 + $1.estimatedWatts }
            softwarePower = SoftwarePowerReading(
                watts: sum,
                source: .measured,
                readableCount: readableCount,
                deniedCount: deniedCount
            )
        } else {
            softwarePower = SoftwarePowerReading(
                watts: nil,
                source: .estimated,
                readableCount: 0,
                deniedCount: 0
            )
        }
    }

    // MARK: proc_pid_rusage bindings

    private typealias ProcListPidsFn = @convention(c) (UInt32, UInt32, UnsafeMutableRawPointer?, Int32) -> Int32
    private typealias ProcPidRusageFn = @convention(c) (Int32, Int32, UnsafeMutableRawPointer?) -> Int32

    private static let procListPids: ProcListPidsFn? = {
        guard let handle = dlopen("/usr/lib/libproc.dylib", RTLD_NOW) else { return nil }
        guard let pointer = dlsym(handle, "proc_listpids") else { return nil }
        return unsafeBitCast(pointer, to: ProcListPidsFn.self)
    }()

    private static let procPidRusage: ProcPidRusageFn? = {
        guard let handle = dlopen("/usr/lib/libproc.dylib", RTLD_NOW) else { return nil }
        guard let pointer = dlsym(handle, "proc_pid_rusage") else { return nil }
        return unsafeBitCast(pointer, to: ProcPidRusageFn.self)
    }()

    /// rusage_info_v6 offsets (macOS SDK `sys/resource.h`; verified against
    /// macmon's layout tests: `ri_energy_nj` at 336, struct size 464).
    private enum Rusage {
        static let flavorV6: Int32 = 6
        static let userTimeOffset = 16
        static let systemTimeOffset = 24
        static let startAbstimeOffset = 80
        static let energyOffset = 336
        static let bufferSize = 464
    }

    private struct Snapshot {
        let energyNJ: UInt64
        let cpuTicks: UInt64
        let startAbstime: UInt64
        let name: String
    }

    private struct Tick {
        let pid: Int32
        let energyNJ: UInt64
        let cpuNs: UInt64
        let startAbstime: UInt64
        let name: String
    }

    private var previous: [Int32: Snapshot] = [:]
    private var previousNs: UInt64 = 0
    private var timebase: mach_timebase_info_data_t = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return info
    }()
    private var tickCount = 0

    // MARK: Refresh

    /// Sample once. Measured mode runs every tick (a few ms of syscalls);
    /// the `ps` estimate fallback runs only every third tick to bound spawns.
    func refresh(systemPowerW: Double) {
        tickCount += 1
        if sampleMeasured() { return }
        // Energy counters unavailable → keep/fall back to the estimate, but do
        // not spawn `ps` more than every third tick.
        if tickCount % 3 != 0 && softwarePower?.source == .estimated && !topApps.isEmpty { return }
        sampleEstimated(systemPowerW: systemPowerW)
    }

    private func sampleMeasured() -> Bool {
        guard let listPids = Self.procListPids, let pidRusage = Self.procPidRusage else { return false }
        let now = DispatchTime.now().uptimeNanoseconds

        let bytes = listPids(1, 0, nil, 0)
        let capacity = Int(bytes) / MemoryLayout<pid_t>.size
        guard capacity > 0 else { return false }
        var pids = [pid_t](repeating: 0, count: capacity)
        let got = listPids(1, 0, &pids, Int32(capacity * MemoryLayout<pid_t>.size))
        let count = min(capacity, Int(got) / MemoryLayout<pid_t>.size)
        guard count > 0 else { return false }

        let numer = UInt64(max(timebase.numer, 1))
        let denom = UInt64(max(timebase.denom, 1))
        var buffer = [UInt8](repeating: 0, count: Rusage.bufferSize)
        var ticks: [Int32: Tick] = [:]
        ticks.reserveCapacity(count)
        var readable = 0
        var denied = 0

        for index in 0..<count {
            let pid = pids[index]
            guard pid > 0 else { continue }
            for byte in 0..<Rusage.bufferSize { buffer[byte] = 0 }
            let result = buffer.withUnsafeMutableBytes { pidRusage(pid, Rusage.flavorV6, $0.baseAddress) }
            guard result == 0 else {
                denied += 1
                continue
            }
            readable += 1
            let (energy, userTicks, systemTicks, start) = buffer.withUnsafeBytes { raw -> (UInt64, UInt64, UInt64, UInt64) in
                let energy = raw.loadUnaligned(fromByteOffset: Rusage.energyOffset, as: UInt64.self)
                let user = raw.loadUnaligned(fromByteOffset: Rusage.userTimeOffset, as: UInt64.self)
                let system = raw.loadUnaligned(fromByteOffset: Rusage.systemTimeOffset, as: UInt64.self)
                let start = raw.loadUnaligned(fromByteOffset: Rusage.startAbstimeOffset, as: UInt64.self)
                return (energy, user, system, start)
            }
            let cpuTicks = userTicks &+ systemTicks
            let cpuNs = cpuTicks.multipliedFullWidth(by: numer).high == 0 ? cpuTicks * numer / denom : cpuTicks / denom * numer
            ticks[pid] = Tick(pid: pid, energyNJ: energy, cpuNs: cpuNs, startAbstime: start, name: Self.processName(pid: pid))
        }

        // `rusage_info_v6` (with `ri_energy_nj`) is only accepted on macOS 13+.
        // When no process could be read at all the API is unavailable here and
        // the caller falls back to the estimate; zero-valued counters on a
        // readable process are a genuine idle reading, not a failure.
        guard readable > 0 else {
            previous = [:]
            previousNs = now
            return false
        }

        let hadBaseline = previousNs > 0 && !previous.isEmpty
        let seconds = Double(now &- previousNs) / 1_000_000_000
        var newPrevious: [Int32: Snapshot] = [:]
        newPrevious.reserveCapacity(ticks.count)
        for (pid, tick) in ticks {
            newPrevious[pid] = Snapshot(
                energyNJ: tick.energyNJ,
                cpuTicks: tick.cpuNs,
                startAbstime: tick.startAbstime,
                name: tick.name
            )
        }
        defer {
            previous = newPrevious
            previousNs = now
        }
        guard hadBaseline, seconds > 0.001 else { return true }

        var rows: [AppPowerSample] = []
        rows.reserveCapacity(ticks.count)
        var totalW = 0.0
        for (pid, tick) in ticks {
            guard let old = previous[pid], old.startAbstime == tick.startAbstime else { continue }
            guard tick.energyNJ >= old.energyNJ, tick.cpuNs >= old.cpuTicks else { continue }
            let deltaEnergy = tick.energyNJ - old.energyNJ
            let watts = Double(deltaEnergy) / seconds / 1_000_000_000
            guard watts.isFinite else { continue }
            totalW += watts
            let cpuPercent = Double(tick.cpuNs - old.cpuTicks) / (seconds * 1_000_000_000) * 100
            if watts > 0.0005 || cpuPercent >= 0.5 {
                rows.append(AppPowerSample(pid: pid, name: tick.name, cpuPercent: cpuPercent, estimatedWatts: watts))
            }
        }
        rows.sort { $0.estimatedWatts > $1.estimatedWatts }
        topApps = Array(rows.prefix(5))
        softwarePower = SoftwarePowerReading(
            watts: totalW.isFinite ? totalW : nil,
            source: .measured,
            readableCount: readable,
            deniedCount: denied
        )
        return true
    }

    private static func processName(pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: 256)
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        if length > 0 {
            return String(cString: buffer)
        }
        return "pid \(pid)"
    }

    // MARK: Fallback estimate (ps CPU share × system power)

    private func sampleEstimated(systemPowerW: Double) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        // `ucomm` is the executable name without a path and is not truncated to 16
        // chars; `comm` truncates to "/Applications/Xc" and `command` is also capped
        // by ps's output width. ucomm gives "DeepSeek Harness", "Surge", etc.
        task.arguments = ["-axo", "pid=,ucomm=,%cpu=", "-r"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
        } catch {
            return
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        guard task.terminationStatus == 0,
              let text = String(data: data, encoding: .utf8) else { return }

        // 按 pid 建立显示名映射；ucomm 已可读，NSWorkspace 再补本地化 App 名。
        var namesByPID: [Int32: String] = [:]
        for app in NSWorkspace.shared.runningApplications {
            if let localizedName = app.localizedName {
                namesByPID[app.processIdentifier] = localizedName
            }
        }

        // 每行形如 "  9704 DeepSeek Harness  97.9"。
        // 名称可含空格，用正则切出 pid / name / cpu 三段。
        let pattern = #"^\s*(\d+)\s+(.+?)\s+([\d.]+)\s*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return }

        struct Entry {
            let pid: Int32
            let name: String
            let cpu: Double
        }

        var entries: [Entry] = []
        for rawLine in text.split(separator: "\n") {
            let line = String(rawLine)
            let range = NSRange(location: 0, length: (line as NSString).length)
            guard let match = regex.firstMatch(in: line, range: range),
                  let pidRange = Range(match.range(at: 1), in: line),
                  let nameRange = Range(match.range(at: 2), in: line),
                  let cpuRange = Range(match.range(at: 3), in: line),
                  let pid = Int32(line[pidRange]),
                  let cpu = Double(line[cpuRange]) else { continue }

            let shortName = String(line[nameRange])
            let name = namesByPID[pid] ?? shortName
            entries.append(Entry(pid: pid, name: name, cpu: cpu))
        }

        let cpuTotal = entries.reduce(0.0) { $0 + $1.cpu }
        var samples: [AppPowerSample] = []
        for entry in entries.prefix(5) {
            let watts = cpuTotal > 0 ? systemPowerW * (entry.cpu / cpuTotal) : 0
            samples.append(AppPowerSample(
                pid: entry.pid,
                name: entry.name,
                cpuPercent: entry.cpu,
                estimatedWatts: watts
            ))
        }
        topApps = samples
        softwarePower = SoftwarePowerReading(watts: nil, source: .estimated, readableCount: 0, deniedCount: 0)
    }
}
