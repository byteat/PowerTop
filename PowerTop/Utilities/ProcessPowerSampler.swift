import Foundation
import AppKit

struct AppPowerSample: Identifiable {
    let pid: Int32
    let name: String
    let cpuPercent: Double
    let estimatedWatts: Double
    var id: Int32 { pid }
}

/// 采样 CPU 占用最高的若干进程，并把系统总功率按 CPU 占比分摊给各进程。
@MainActor
final class ProcessPowerSampler: ObservableObject {
    @Published private(set) var topApps: [AppPowerSample] = []

    /// 用 `ps` 取进程列表，按 CPU 降序（-r）取前 5。
    ///
    /// 注意：estimatedWatts = 系统功率 × (该进程 CPU / 所有进程 CPU 总和)。
    /// 这是 **CPU 占比 × 系统功率的估算，不是 Apple 官方的每进程瓦数**。
    /// macOS 没有公开的每进程实时瓦数 API，这个数值只能用于相对比较。
    func refresh(systemPowerW: Double) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        task.arguments = ["-axo", "pid=,comm=,%cpu=", "-r"]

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

        // 按 pid 建立显示名映射；comm 列在 macOS 上只有 16 字符，会被截断。
        var namesByPID: [Int32: String] = [:]
        for app in NSWorkspace.shared.runningApplications {
            if let localizedName = app.localizedName {
                namesByPID[app.processIdentifier] = localizedName
            }
        }

        // 每行形如 "  9704 /Applications/Xc  97.9"。
        // comm 可能含空格，用正则切出 pid / comm / cpu 三段。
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
                  let commRange = Range(match.range(at: 2), in: line),
                  let cpuRange = Range(match.range(at: 3), in: line),
                  let pid = Int32(line[pidRange]),
                  let cpu = Double(line[cpuRange]) else { continue }

            let comm = String(line[commRange])
            let name = namesByPID[pid] ?? (comm as NSString).lastPathComponent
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
    }
}
