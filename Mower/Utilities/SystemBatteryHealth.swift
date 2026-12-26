import Foundation

/// macOS's own battery health figure ("Maximum Capacity" in System Settings /
/// System Information). powerd computes it from authenticated battery health
/// data and publishes it through the privileged IOPS battery-health paths
/// (`IOPSGetBatteryHealthState` / `IOPSCopyPowerSourcesInfoPrecise` return
/// `kIOReturnNotPrivileged` to a regular app). The same value is available
/// from `system_profiler -json SPPowerDataType`, which is what this reader uses.
enum SystemBatteryHealth {
    /// Parse `sppower_battery_health_maximum_capacity` (a percentage string)
    /// from `system_profiler -json SPPowerDataType` output.
    static func parseJSON(_ data: Data) -> Int? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sections = root["SPPowerDataType"] as? [[String: Any]] else { return nil }
        for section in sections {
            guard let info = section["sppower_battery_health_info"] as? [String: Any] else { continue }
            if let percent = parsePercent(info["sppower_battery_health_maximum_capacity"]) {
                return percent
            }
        }
        return nil
    }

    static func parsePercent(_ raw: Any?) -> Int? {
        if let number = raw as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            let value = number.intValue
            return (0...100).contains(value) ? value : nil
        }
        guard let text = raw as? String else { return nil }
        let compact = text.filter { !$0.isWhitespace }
        guard compact.hasSuffix("%"),
              let value = Int(compact.dropLast()),
              (0...100).contains(value) else { return nil }
        return value
    }

    /// Runs `system_profiler -json SPPowerDataType` and returns the system
    /// Maximum Capacity percentage. Returns nil on any failure so the caller
    /// keeps the existing capacity-ratio fallback.
    static func readFromSystem(timeout: TimeInterval = 5) -> Int? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        task.arguments = ["-json", "SPPowerDataType"]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        task.standardInput = FileHandle.nullDevice
        do {
            try task.run()
        } catch {
            return nil
        }
        let killer = DispatchWorkItem {
            if task.isRunning { task.terminate() }
        }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout, execute: killer)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        killer.cancel()
        guard task.terminationStatus == 0 else { return nil }
        return parseJSON(data)
    }
}

/// Caches the system health value. The system figure changes only when powerd
/// recalibrates battery health (cycles, days or weeks apart), so it is read
/// once at launch and then refreshed every few minutes on a utility queue,
/// never on the 1-second power sampling path.
final class SystemBatteryHealthProvider: @unchecked Sendable {
    static let shared = SystemBatteryHealthProvider()

    private let lock = NSLock()
    private let queue = DispatchQueue(label: "com.byteat.mower.system-battery-health", qos: .utility)
    private let refreshInterval: TimeInterval
    private let retryInterval: TimeInterval
    private let reader: () -> Int?
    private var cachedPercent: Int?
    private var lastAttempt: Date?
    private var inFlight = false

    init(
        refreshInterval: TimeInterval = 300,
        retryInterval: TimeInterval = 60,
        reader: @escaping () -> Int? = { SystemBatteryHealth.readFromSystem() }
    ) {
        self.refreshInterval = refreshInterval
        self.retryInterval = retryInterval
        self.reader = reader
    }

    /// Latest system-reported Maximum Capacity, or nil until the first
    /// successful read (callers fall back to the capacity-ratio formula).
    var currentPercent: Int? {
        lock.lock()
        defer { lock.unlock() }
        return cachedPercent
    }

    /// Must be called with `lock` held.
    private func beginAttemptIfNeeded(force: Bool, now: Date) -> Bool {
        if inFlight { return false }
        let interval = cachedPercent == nil ? retryInterval : refreshInterval
        if !force, let last = lastAttempt, now.timeIntervalSince(last) < interval { return false }
        inFlight = true
        lastAttempt = now
        return true
    }

    /// Asynchronous refresh for the periodic tick path.
    func refreshIfNeeded(force: Bool = false) {
        lock.lock()
        let shouldRead = beginAttemptIfNeeded(force: force, now: Date())
        lock.unlock()
        guard shouldRead else { return }
        queue.async { [weak self] in
            guard let self else { return }
            let percent = self.reader()
            self.lock.lock()
            if let percent { self.cachedPercent = percent }
            self.inFlight = false
            self.lock.unlock()
        }
    }

    /// Synchronous refresh used once at launch so the first rendered frame
    /// already uses the system value instead of briefly showing the old ratio.
    func refreshSynchronouslyIfNeeded(force: Bool = false) {
        lock.lock()
        let shouldRead = beginAttemptIfNeeded(force: force, now: Date())
        lock.unlock()
        guard shouldRead else { return }
        let percent = reader()
        lock.lock()
        if let percent { cachedPercent = percent }
        inFlight = false
        lock.unlock()
    }
}
