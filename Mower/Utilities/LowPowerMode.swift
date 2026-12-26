import Foundation

enum LowPowerModeError: LocalizedError {
    case denied

    var errorDescription: String? {
        "需要管理员权限或系统拒绝修改低电量模式"
    }
}

/// 读取与设置 macOS 低电量模式（Low Power Mode）。
/// 只调用系统 `pmset`，不弹授权窗口、不尝试提权。
enum LowPowerMode {
    /// 通过 `pmset -g` 读取当前状态。任何失败都返回 false。
    static func isEnabled() -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        task.arguments = ["pmset", "-g"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
        } catch {
            return false
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()

        guard task.terminationStatus == 0,
              let text = String(data: data, encoding: .utf8) else { return false }

        // pmset 输出形如 " lowpowermode         1"：有前导空格，值前有多个空格。
        // 用正则匹配整个单词，避免把其它包含 lowpowermode 字样的行误判。
        let pattern = #"\blowpowermode\s+(\d+)\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return false }
        let fullRange = NSRange(location: 0, length: (text as NSString).length)

        guard let match = regex.firstMatch(in: text, range: fullRange),
              let valueRange = Range(match.range(at: 1), in: text),
              let value = Int(text[valueRange]) else { return false }

        return value == 1
    }

    /// 通过 `pmset -a lowpowermode 1|0` 设置状态。仅在退出码为 0 时返回成功。
    /// 设置通常需要管理员权限；被系统拒绝时返回 LowPowerModeError.denied。
    static func setEnabled(_ enabled: Bool) -> Result<Void, Error> {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        task.arguments = ["pmset", "-a", "lowpowermode", enabled ? "1" : "0"]

        do {
            try task.run()
        } catch {
            return .failure(error)
        }

        task.waitUntilExit()
        guard task.terminationStatus == 0 else {
            return .failure(LowPowerModeError.denied)
        }
        return .success(())
    }
}
