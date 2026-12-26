import Foundation
import AppKit

/// One CPU cluster reported by `powermetrics` (root mode): its name, active
/// frequency and active residency. Per-cluster *watts* are only present if the
/// installed powermetrics emits them; on macOS 27.3 it does not.
struct RootClusterInfo: Equatable, Identifiable {
    let name: String
    let freqMHz: Double?
    /// 0…1 active residency (`1 - idle_ratio`).
    let activeRatio: Double?

    var id: String { name }
    var isEfficiency: Bool { name.uppercased().hasPrefix("E") }
    var isPerformance: Bool { name.uppercased().hasPrefix("P") }
}

/// One task row from the root `powermetrics` `tasks` sampler.
struct RootTaskSample: Identifiable, Equatable {
    let pid: Int32
    let name: String
    /// `energy_impact_per_s` (falling back to `energy_impact`): powermetrics'
    /// composite Energy Impact covering CPU, GPU time and wakeups. A score,
    /// not watts.
    let energyImpact: Double
    let cpuMsPerS: Double?
    let gpuMsPerS: Double?
    /// Estimate only: the task's Energy Impact share × SoC combined power.
    /// Covers every process root can see, not just the current user.
    var estimatedWatts: Double?

    var id: Int32 { pid }
}

/// One decoded `powermetrics -f plist` sample produced by the root helper.
struct RootPowermetricsReading: Equatable {
    /// Hardware power from `processor` (CPU / GPU / ANE / combined). nil when
    /// the plist carried no processor power keys.
    let hardware: HardwarePowerReading?
    let clusters: [RootClusterInfo]
    let tasks: [RootTaskSample]
    /// Total watts apportioned across the positive Energy Impact tasks:
    /// the hardware CPU + GPU + ANE combined power (or hardware total when
    /// combined is missing). nil when there is no positive task score or no
    /// usable hardware total — never a fake 0 W. In root mode this is the
    /// Software Power total shown in the hover panel.
    let estimatedTotalW: Double?
    /// File modification time of the sample.
    let sampledAt: Date
    let elapsedNs: UInt64?

    /// Freshness window for the "data may be stale · waiting for an update"
    /// hint. It never hides the root section or switches hardware back to
    /// rootless: while root mode is on the last valid sample stays on screen
    /// (PowerMonitor keeps it as a sticky cache).
    func isFresh(now: Date = Date()) -> Bool {
        now.timeIntervalSince(sampledAt) >= -1.0 && now.timeIntervalSince(sampledAt) < 5.0
    }
}

/// Tolerant decoder for the XML plist written by `powermetrics -f plist`.
/// Keys are taken from the powermetrics binary's own XML templates and from
/// the asitop parser (cpu_power / gpu_power / ane_power / combined_power are
/// milliwatts; cpu_energy / gpu_energy / ane_energy are the same values in
/// older outputs). Anything missing decodes to nil — never to a fake 0 W.
enum RootPowermetricsParser {
    static func parse(data: Data, sampledAt: Date) -> RootPowermetricsReading? {
        // powermetrics separates multiple plists with NULs; the helper writes
        // one sample per run, but tolerate trailing NULs / a second sample.
        let slice = data.split(separator: 0, maxSplits: 1, omittingEmptySubsequences: true).first.map { Data($0) } ?? data
        guard let plist = try? PropertyListSerialization.propertyList(from: slice, options: [], format: nil),
              let root = plist as? [String: Any] else { return nil }
        return parse(dictionary: root, sampledAt: sampledAt)
    }

    static func parse(dictionary root: [String: Any], sampledAt: Date) -> RootPowermetricsReading? {
        let processor = root["processor"] as? [String: Any] ?? [:]

        var clusters: [RootClusterInfo] = []
        var efficiencyClusterW: Double?
        var performanceClusterW: Double?
        var anyClusterW = false
        for raw in processor["clusters"] as? [[String: Any]] ?? [] {
            let name = raw["name"] as? String ?? "Cluster"
            let freq = number(raw["freq_hz"]).map { $0 / 1_000_000 }
            let idle = number(raw["idle_ratio"])
            let active = idle.map { max(0, min(1, 1 - $0)) }
            clusters.append(RootClusterInfo(name: name, freqMHz: freq, activeRatio: active))
            // Future / other powermetrics builds may publish per-cluster power.
            if let mW = number(raw["cpu_power"]) ?? number(raw["cpu_energy"]) {
                let watts = mW / 1000
                anyClusterW = true
                if name.uppercased().hasPrefix("E") {
                    efficiencyClusterW = (efficiencyClusterW ?? 0) + watts
                } else if name.uppercased().hasPrefix("P") {
                    performanceClusterW = (performanceClusterW ?? 0) + watts
                }
            }
        }

        let cpuW = watts(processor["cpu_power"])
            ?? watts(processor["cpu_energy"])
            ?? (anyClusterW ? (efficiencyClusterW ?? 0) + (performanceClusterW ?? 0) : nil)
        let gpuW = watts(processor["gpu_power"]) ?? watts(processor["gpu_energy"])
        let aneW = watts(processor["ane_power"]) ?? watts(processor["ane_energy"])
        let combinedW = watts(processor["combined_power"])

        var hardware: HardwarePowerReading?
        if cpuW != nil || gpuW != nil || aneW != nil || combinedW != nil {
            hardware = HardwarePowerReading(
                source: .powermetricsRoot,
                cpuW: cpuW,
                gpuW: gpuW,
                aneW: aneW,
                dramW: nil,
                dcsW: nil,
                packageW: combinedW,
                efficiencyW: efficiencyClusterW,
                performanceW: performanceClusterW,
                sampledAt: sampledAt
            )
        }

        let elapsed = number(root["elapsed_ns"]).map { UInt64(max(0, $0)) }
        let (tasks, estimatedTotalW) = parseTasks(root: root, combinedW: combinedW ?? hardware?.totalW)
        guard hardware != nil || !tasks.isEmpty else { return nil }
        return RootPowermetricsReading(
            hardware: hardware,
            clusters: clusters,
            tasks: tasks,
            estimatedTotalW: estimatedTotalW,
            sampledAt: sampledAt,
            elapsedNs: elapsed
        )
    }

    // MARK: Tasks

    private static func parseTasks(root: [String: Any], combinedW: Double?) -> ([RootTaskSample], Double?) {
        var raw: [[String: Any]] = []
        if let tasks = root["tasks"] as? [[String: Any]] { raw += tasks }
        if let all = root["all_tasks"] as? [[String: Any]] { raw += all }
        if let coalitions = root["coalitions"] as? [[String: Any]] {
            for coalition in coalitions {
                if let tasks = coalition["tasks"] as? [[String: Any]] { raw += tasks }
            }
        }
        guard !raw.isEmpty else { return ([], nil) }

        struct Accumulator {
            var pid: Int32
            var name: String
            var energy: Double
            var cpu: Double?
            var gpu: Double?
        }
        var byPID: [Int32: Accumulator] = [:]
        for task in raw {
            if (task["invalid"] as? Bool) == true { continue }
            let pidValue = number(task["pid"]) ?? number(task["id"])
            guard let pidValue, pidValue >= 0, pidValue <= Double(Int32.max) else { continue }
            let pid = Int32(pidValue)
            let name = task["name"] as? String ?? "pid \(pid)"
            let perSecond = number(task["energy_impact_per_s"])
            let cumulative = number(task["energy_impact"])
            // Prefer the current rate; fall back to the decayed score.
            let energy = (perSecond ?? 0) > 0 ? perSecond! : (cumulative ?? 0)
            let cpu = number(task["cputime_ms_per_s"])
            let gpu = number(task["gputime_ms_per_s"])
            if var existing = byPID[pid] {
                existing.energy = max(existing.energy, energy)
                if let cpu { existing.cpu = max(existing.cpu ?? 0, cpu) }
                if let gpu { existing.gpu = max(existing.gpu ?? 0, gpu) }
                byPID[pid] = existing
            } else {
                byPID[pid] = Accumulator(pid: pid, name: name, energy: max(0, energy), cpu: cpu, gpu: gpu)
            }
        }

        let positive = byPID.values.filter { $0.energy > 0 }
        let totalEnergy = positive.reduce(0.0) { $0 + $1.energy }
        let totalW = combinedW.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
        // Sum of every positive task's estimated watts equals totalW (each
        // task's share sums to 1). No positive score or no usable hardware
        // total -> nil, so the UI shows no fake value.
        let estimatedTotalW: Double? = (totalEnergy > 0 && totalW != nil) ? totalW : nil

        let rows = byPID.values.map { item -> RootTaskSample in
            var estimate: Double?
            if let totalW, totalEnergy > 0, item.energy > 0 {
                let watts = item.energy / totalEnergy * totalW
                estimate = watts.isFinite ? watts : nil
            }
            return RootTaskSample(
                pid: item.pid,
                name: item.name,
                energyImpact: item.energy,
                cpuMsPerS: item.cpu,
                gpuMsPerS: item.gpu,
                estimatedWatts: estimate
            )
        }
        .filter { $0.energyImpact > 0 || ($0.cpuMsPerS ?? 0) >= 1 }
        .sorted { $0.energyImpact > $1.energyImpact }
        return (Array(rows.prefix(12)), estimatedTotalW)
    }

    // MARK: Numbers

    /// powermetrics power values are milliwatts (`combined_power`, `cpu_power`,
    /// `gpu_power`, `ane_power`; the *_energy keys carry the same mW figures in
    /// older builds — asitop divides both by 1000 to get watts).
    private static func watts(_ any: Any?) -> Double? {
        guard let mW = number(any) else { return nil }
        let w = mW / 1000
        return w.isFinite && w >= 0 ? w : nil
    }

    private static func number(_ any: Any?) -> Double? {
        if let value = any as? NSNumber {
            let d = value.doubleValue
            return d.isFinite ? d : nil
        }
        if let value = any as? Double { return value.isFinite ? value : nil }
        if let value = any as? Int { return Double(value) }
        if let value = any as? String { return Double(value) }
        return nil
    }
}

// MARK: - Helper installation (experimental root mode)

enum RootPrecisionError: Error {
    case cancelled
    case commandFailed(String)

    var userMessage: String {
        switch self {
        case .cancelled:
            return String(localized: "Administrator authorization was cancelled. High-Precision mode stays off and rootless readings are unchanged.")
        case .commandFailed(let detail):
            return String(format: String(localized: "The helper could not be installed or removed: %@. Rootless readings are unchanged."), detail)
        }
    }
}

/// Paths and privileged commands for the optional experimental root helper.
///
/// The helper is a minimal LaunchDaemon running a shell loop that invokes
/// `/usr/bin/powermetrics` once per second and atomically replaces a single
/// dedicated output file. It never reads or writes anything else. The job's
/// `KeepAlive.PathState` points at a flag file owned by the user's PowerTop
/// directory, so the daemon only runs while PowerTop is running with the mode
/// enabled; quitting PowerTop removes the flag and launchd stops the job.
enum RootPrecisionSupport {
    static let daemonLabel = "com.powertop.powermetrics-helper"
    static let daemonPlistPath = "/Library/LaunchDaemons/\(daemonLabel).plist"
    static let supportDirectory = "/Library/Application Support/PowerTop"
    static let scriptPath = supportDirectory + "/powermetrics-helper.sh"
    static let outputPath = supportDirectory + "/powermetrics.plist"
    static let stdoutLogPath = supportDirectory + "/helper.out"
    static let errorLogPath = supportDirectory + "/helper.err"

    static var userSupportDirectory: String {
        NSHomeDirectory() + "/Library/Application Support/PowerTop"
    }
    static var activeFlagPath: String {
        userSupportDirectory + "/root-mode.active"
    }

    static var isInstalled: Bool {
        FileManager.default.fileExists(atPath: daemonPlistPath)
    }

    /// Create the user-owned flag that tells launchd the job should run.
    static func activateFlag() {
        let fm = FileManager.default
        try? fm.createDirectory(atPath: userSupportDirectory, withIntermediateDirectories: true)
        if !fm.fileExists(atPath: activeFlagPath) {
            fm.createFile(atPath: activeFlagPath, contents: Data())
        }
    }

    /// Remove the flag so launchd stops the job (no privileges needed).
    static func deactivateFlag() {
        try? FileManager.default.removeItem(atPath: activeFlagPath)
    }

    /// The root loop. Single-quoted paths are generated by PowerTop; the user
    /// name in the flag path comes from NSHomeDirectory().
    static func helperScript() -> String {
        """
        #!/bin/sh
        FLAG='\(activeFlagPath)'
        DIR='\(supportDirectory)'
        OUT="$DIR/powermetrics.plist"
        TMP="$DIR/powermetrics.plist.tmp"
        while [ -f "$FLAG" ]; do
          /usr/bin/powermetrics -n 1 -i 1000 --samplers cpu_power,gpu_power,ane_power,tasks --show-process-energy -f plist -o "$TMP" >/dev/null 2>>"$DIR/helper.err"
          if [ -s "$TMP" ]; then
            /bin/mv -f "$TMP" "$OUT"
            /bin/chmod 644 "$OUT"
          fi
        done
        /bin/rm -f "$TMP"
        exit 0
        """
    }

    static func daemonPlistData() -> Data? {
        let plist: [String: Any] = [
            "Label": daemonLabel,
            "ProgramArguments": ["/bin/sh", scriptPath],
            "RunAtLoad": true,
            "KeepAlive": ["PathState": [activeFlagPath: true]],
            "ThrottleInterval": 1,
            "ProcessType": "Background",
            "StandardOutPath": stdoutLogPath,
            "StandardErrorPath": errorLogPath,
        ]
        return try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
    }

    /// Install the daemon (one administrator prompt) and start it.
    static func install() async -> Result<Void, RootPrecisionError> {
        guard let plistData = daemonPlistData() else {
            return .failure(.commandFailed("plist"))
        }
        activateFlag()
        let scriptB64 = Data(helperScript().utf8).base64EncodedString()
        let plistB64 = plistData.base64EncodedString()
        let command = [
            "/bin/mkdir -p '\(supportDirectory)'",
            "/usr/sbin/chown root:wheel '\(supportDirectory)'",
            "/bin/chmod 755 '\(supportDirectory)'",
            "printf '%s' '\(scriptB64)' | /usr/bin/base64 -D -o '\(scriptPath)'",
            "printf '%s' '\(plistB64)' | /usr/bin/base64 -D -o '\(daemonPlistPath)'",
            "/usr/sbin/chown root:wheel '\(scriptPath)' '\(daemonPlistPath)'",
            "/bin/chmod 755 '\(scriptPath)'",
            "/bin/chmod 644 '\(daemonPlistPath)'",
            "(/bin/launchctl bootout system/\(daemonLabel) >/dev/null 2>&1 || true)",
            "/bin/launchctl bootstrap system '\(daemonPlistPath)'",
        ].joined(separator: " && ")
        let result = await runPrivileged(command)
        if case .failure = result { deactivateFlag() }
        return result
    }

    /// Stop and remove the daemon, its script, logs and output (one prompt).
    static func uninstall() async -> Result<Void, RootPrecisionError> {
        let command = [
            "(/bin/launchctl bootout system/\(daemonLabel) >/dev/null 2>&1 || true)",
            "/bin/rm -f '\(daemonPlistPath)'",
            "/bin/rm -rf '\(supportDirectory)'",
        ].joined(separator: " && ")
        let result = await runPrivileged(command)
        if case .success = result { deactivateFlag() }
        return result
    }

    /// Run a shell command through `osascript` with administrator privileges.
    /// The password is typed into macOS's own dialog; PowerTop never sees it.
    private static func runPrivileged(_ shellCommand: String) async -> Result<Void, RootPrecisionError> {
        await Task.detached(priority: .userInitiated) { () -> Result<Void, RootPrecisionError> in
            let escaped = shellCommand
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
            let script = "do shell script \"\(escaped)\" with administrator privileges"
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            task.arguments = ["-e", script]
            let errorPipe = Pipe()
            task.standardError = errorPipe
            task.standardOutput = Pipe()
            do {
                try task.run()
            } catch {
                return .failure(.commandFailed(error.localizedDescription))
            }
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            task.waitUntilExit()
            guard task.terminationStatus == 0 else {
                let message = String(data: errorData, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if message.contains("User canceled") || message.contains("-128") {
                    return .failure(.cancelled)
                }
                return .failure(.commandFailed(message.isEmpty ? "osascript exit \(task.terminationStatus)" : message))
            }
            return .success(())
        }.value
    }
}
