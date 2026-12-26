import Foundation
import IOKit
import Darwin

/// Where a hardware power reading came from.
///
/// - `clpc`: AppleCLPC aggregate energy counters, synthesized as IOReport
///   channels. On macOS 27+ the kernel's IOReport "Energy Model" counters are
///   only recomputed for entitled samplers (CPU/ANE/DRAM read a frozen 0),
///   while the CLPC driver publishes the same accumulated energies through
///   ungated reports. Keys come from the macmon project (MIT) and the channel
///   layout from macpow (MIT); the report IDs are verified on this machine by
///   the readings they produce (CPU/GPU/DRAM/DCS/Package all move).
/// - `energyModel`: the public IOReport "Energy Model" group. Live on
///   macOS 14–26; on macOS 27 it freezes without the private entitlement, so a
///   reading that cannot move is rejected rather than shown as 0 W.
enum HardwarePowerSource: Equatable {
    case clpc
    case energyModel
    /// Experimental root mode: `/usr/bin/powermetrics -f plist` (combined,
    /// CPU, GPU, ANE in milliwatts). Never used for the rootless path.
    case powermetricsRoot
}

/// One interval's hardware power breakdown, in watts, measured from the
/// deltas of cumulative energy counters over the actual elapsed time.
struct HardwarePowerReading: Equatable {
    let source: HardwarePowerSource
    let cpuW: Double?
    let gpuW: Double?
    let aneW: Double?
    let dramW: Double?
    let dcsW: Double?
    /// Whole SoC package counter (AppleCLPC only).
    let packageW: Double?
    /// Per-cluster CPU rails, present only when the Energy Model exposes them.
    let efficiencyW: Double?
    let performanceW: Double?
    /// Mixed-source root mode only: the rootless-derived "other package items"
    /// (CLPC Package − its five listed rails, positive remainder only) that is
    /// included in the root-mode hardware total. nil for rootless readings,
    /// where the CLPC packageW already contains it.
    let otherPackageW: Double?
    /// Mixed-source root mode only: powermetrics combined power used when the
    /// root sample carried no CPU/GPU/ANE rails (cannot be split). Included in
    /// the total, never shown as a rail. nil otherwise.
    let combinedFallbackW: Double?
    let sampledAt: Date

    init(
        source: HardwarePowerSource,
        cpuW: Double?,
        gpuW: Double?,
        aneW: Double?,
        dramW: Double?,
        dcsW: Double?,
        packageW: Double?,
        efficiencyW: Double?,
        performanceW: Double?,
        otherPackageW: Double? = nil,
        combinedFallbackW: Double? = nil,
        sampledAt: Date
    ) {
        self.source = source
        self.cpuW = cpuW
        self.gpuW = gpuW
        self.aneW = aneW
        self.dramW = dramW
        self.dcsW = dcsW
        self.packageW = packageW
        self.efficiencyW = efficiencyW
        self.performanceW = performanceW
        self.otherPackageW = otherPackageW
        self.combinedFallbackW = combinedFallbackW
        self.sampledAt = sampledAt
    }

    /// The figure shown as 「硬件遥测合计」: the package counter when the source
    /// has one, otherwise the sum of the measured rails. Root mode builds a
    /// mixed-source reading with no package counter: the sum then covers root
    /// CPU + GPU + ANE, rootless DRAM + DCS and the rootless-derived other
    /// package items (plus the combined fallback if rails were unavailable).
    var totalW: Double? {
        if let packageW, packageW.isFinite { return packageW }
        let rails = [cpuW, gpuW, aneW, dramW, dcsW, otherPackageW, combinedFallbackW]
            .compactMap { $0 }
            .filter { $0.isFinite }
        return rails.isEmpty ? nil : rails.reduce(0, +)
    }

    var hasAnyValue: Bool { totalW != nil }
}

/// Rootless Apple Silicon hardware power reader over the private IOReport
/// library. No subprocess, no root, no extra upstream calls: two IOReport
/// subscriptions (AppleCLPC + Energy Model) are created once and sampled on
/// the monitor's tick; each sample returns the average watts over the time
/// since the previous sample.
final class HardwarePowerSampler {
    // MARK: IOReport C API

    private typealias CopyInGroupFn = @convention(c) (CFString, CFString?, UInt64, UInt64) -> CFDictionary?
    private typealias CreateSubscriptionFn = @convention(c) (UnsafeMutableRawPointer?, CFDictionary, UnsafeMutablePointer<CFDictionary?>?, UInt32, CFTypeRef?) -> CFTypeRef?
    private typealias CreateSamplesFn = @convention(c) (CFTypeRef, CFDictionary, CFTypeRef?) -> CFDictionary?
    private typealias CreateDeltaFn = @convention(c) (CFDictionary, CFDictionary, CFTypeRef?) -> CFDictionary?
    private typealias GetNameFn = @convention(c) (CFDictionary) -> CFString?
    private typealias GetUnitFn = @convention(c) (CFDictionary) -> CFString?
    private typealias GetSimpleFn = @convention(c) (CFDictionary, Int32) -> Int64

    private struct API {
        let copyInGroup: CopyInGroupFn
        let createSubscription: CreateSubscriptionFn
        let createSamples: CreateSamplesFn
        let createDelta: CreateDeltaFn
        let getName: GetNameFn
        let getUnit: GetUnitFn
        let getSimple: GetSimpleFn
    }

    private let api: API?
    private var clpcSubscription: CFTypeRef?
    private var clpcChannels: CFDictionary?
    private var energySubscription: CFTypeRef?
    private var energyChannels: CFDictionary?
    private var previousCLPC: CFDictionary?
    private var previousCLPCNs: UInt64 = 0
    private var previousEnergy: CFDictionary?
    private var previousEnergyNs: UInt64 = 0

    /// True when at least one IOReport subscription could be created.
    private(set) var isAvailable: Bool = false

    // MARK: CLPC report table (macOS 27)

    /// Report-table indices on macOS 27 (identical across SoC drivers in the
    /// macmon / macpow tables; verified on this Mac with macOS 27.3).
    private enum ClpcIndex {
        static let cpu: UInt32 = 16
        static let gpu: UInt32 = 25
        static let ane: UInt32 = 24
        static let ram: UInt32 = 26
        static let dcs: UInt32 = 27
        static let chip: UInt32 = 9
    }

    private struct ClpcKeys {
        let bundle: String
        let cpu: UInt32
        let gpu: UInt32
        let ane: UInt32
        let ram: UInt32
        let dcs: UInt32
        let chip: UInt32
    }

    /// Keys extracted from Apple's kernelcaches by the macmon project (MIT),
    /// mirrored in macpow (MIT). An unknown driver gets no CLPC reports rather
    /// than a wrong counter.
    private static let clpcKeys: [ClpcKeys] = [
        ClpcKeys(bundle: "com.apple.driver.AppleT8103CLPCv3", cpu: 0x2cdd_31f2, gpu: 0x21be_cf42, ane: 0x0667_fb81, ram: 0xc0c2_0839, dcs: 0x31d3_e1e7, chip: 0xd685_8d06),
        ClpcKeys(bundle: "com.apple.driver.AppleT6000CLPCv3", cpu: 0x4747_9059, gpu: 0x4519_bf1e, ane: 0x9aaa_17f8, ram: 0xd6ca_0cfb, dcs: 0x05ca_c729, chip: 0x3c7a_f4b5),
        ClpcKeys(bundle: "com.apple.driver.AppleT6002CLPC", cpu: 0xb501_816b, gpu: 0x9e2c_3e8b, ane: 0x14d5_a574, ram: 0x7670_4b08, dcs: 0x2d7b_7fb2, chip: 0xe16c_1380),
        ClpcKeys(bundle: "com.apple.driver.AppleT8112CLPC", cpu: 0xb543_5137, gpu: 0x638d_9d52, ane: 0xea08_9c36, ram: 0x8b6e_0faa, dcs: 0x9a6e_145a, chip: 0x824b_cad4),
        ClpcKeys(bundle: "com.apple.driver.AppleT6020CLPC", cpu: 0xe301_cd75, gpu: 0x8f34_cc7a, ane: 0x7415_fb0f, ram: 0x2624_4bb6, dcs: 0x5f31_a20f, chip: 0x9877_104c),
        ClpcKeys(bundle: "com.apple.driver.AppleT6022CLPC", cpu: 0x76f5_fd21, gpu: 0x9062_4499, ane: 0x3c09_7307, ram: 0xe8f2_ddf9, dcs: 0xfa86_5a91, chip: 0xef56_ddf3),
        ClpcKeys(bundle: "com.apple.driver.AppleT8122CLPC", cpu: 0x54b5_1c99, gpu: 0xce2d_d9dc, ane: 0x960a_fe2f, ram: 0x0b96_41d3, dcs: 0x0d80_2b66, chip: 0x9709_cb31),
        ClpcKeys(bundle: "com.apple.driver.AppleT6030CLPC", cpu: 0xbe03_a01a, gpu: 0x472d_6c9c, ane: 0xb899_0c38, ram: 0x2380_9c0f, dcs: 0xb594_4c6a, chip: 0xd9ac_8450),
        ClpcKeys(bundle: "com.apple.driver.AppleT6031CLPC", cpu: 0xd81e_0084, gpu: 0x1085_f98b, ane: 0x313a_3be1, ram: 0x65ff_699d, dcs: 0x10cb_1f6a, chip: 0xfc3f_ce99),
        ClpcKeys(bundle: "com.apple.driver.AppleT6032CLPC", cpu: 0xf4a2_1308, gpu: 0x85e8_0513, ane: 0x63dc_8e25, ram: 0x63dc_aae5, dcs: 0x8cc1_3c13, chip: 0xfaa8_ecc3),
        ClpcKeys(bundle: "com.apple.driver.AppleT8132CLPC", cpu: 0x4a85_4d94, gpu: 0x3b3e_3b79, ane: 0x1ff4_a9ec, ram: 0x9a44_d225, dcs: 0xe340_48d2, chip: 0x6ab9_90d0),
        ClpcKeys(bundle: "com.apple.driver.AppleT6041CLPC", cpu: 0x263c_f1f0, gpu: 0x22e4_cf59, ane: 0x7849_fb5c, ram: 0xfe93_2624, dcs: 0x8fc8_575c, chip: 0xf708_48a3),
        ClpcKeys(bundle: "com.apple.driver.AppleT8140CLPC", cpu: 0x9bf5_4436, gpu: 0xef70_589c, ane: 0x569d_941b, ram: 0x035f_5005, dcs: 0x5344_2391, chip: 0x7f14_616c),
        ClpcKeys(bundle: "com.apple.driver.AppleT8142CLPC", cpu: 0x4370_8744, gpu: 0x6a01_0933, ane: 0xbc5e_fdf0, ram: 0xe136_33aa, dcs: 0x2b8d_7fec, chip: 0xa65a_b9a8),
        ClpcKeys(bundle: "com.apple.driver.AppleT6050CLPC", cpu: 0xd3ab_60bb, gpu: 0x27cd_4ce5, ane: 0x8c0f_1c59, ram: 0xf3c8_1737, dcs: 0x3d89_affa, chip: 0x958c_fda5),
        ClpcKeys(bundle: "com.apple.driver.AppleT6050dCLPC", cpu: 0x18b3_010e, gpu: 0xedec_a11a, ane: 0x188b_d883, ram: 0xa331_96f9, dcs: 0x0b3c_717e, chip: 0x9ee7_9a95),
        ClpcKeys(bundle: "com.apple.driver.AppleT8152CLPC", cpu: 0x485d_4bfc, gpu: 0x1178_4654, ane: 0x9380_c6bb, ram: 0xe17c_13bf, dcs: 0x4e80_dc41, chip: 0xf6ed_063b),
    ]

    // MARK: Init

    init() {
        guard let handle = dlopen("/usr/lib/libIOReport.dylib", RTLD_NOW) else {
            api = nil
            return
        }
        func sym<T>(_ name: String) -> T? {
            guard let pointer = dlsym(handle, name) else { return nil }
            return unsafeBitCast(pointer, to: T.self)
        }
        guard let copyInGroup: CopyInGroupFn = sym("IOReportCopyChannelsInGroup"),
              let createSubscription: CreateSubscriptionFn = sym("IOReportCreateSubscription"),
              let createSamples: CreateSamplesFn = sym("IOReportCreateSamples"),
              let createDelta: CreateDeltaFn = sym("IOReportCreateSamplesDelta"),
              let getName: GetNameFn = sym("IOReportChannelGetChannelName"),
              let getUnit: GetUnitFn = sym("IOReportChannelGetUnitLabel"),
              let getSimple: GetSimpleFn = sym("IOReportSimpleGetIntegerValue") else {
            api = nil
            return
        }
        api = API(
            copyInGroup: copyInGroup,
            createSubscription: createSubscription,
            createSamples: createSamples,
            createDelta: createDelta,
            getName: getName,
            getUnit: getUnit,
            getSimple: getSimple
        )
        setupSubscriptions()
    }

    // MARK: Subscriptions

    private func setupSubscriptions() {
        guard let api else { return }
        setupCLPC(api: api)
        setupEnergyModel(api: api)
        isAvailable = clpcSubscription != nil || energySubscription != nil
    }

    private func setupCLPC(api: API) {
        // CLPC report indices are per macOS major version. Only 27 is in the
        // verified table; other releases rely on the Energy Model instead.
        guard ProcessInfo.processInfo.operatingSystemVersion.majorVersion == 27 else { return }
        guard let (driverID, bundle) = Self.findCLPCDriver(),
              let keys = Self.clpcKeys.first(where: { $0.bundle == bundle }) else { return }

        let reports: [(String, UInt32, UInt32)] = [
            ("CPU Energy", ClpcIndex.cpu, keys.cpu),
            ("GPU Energy", ClpcIndex.gpu, keys.gpu),
            ("ANE", ClpcIndex.ane, keys.ane),
            ("DRAM", ClpcIndex.ram, keys.ram),
            ("DCS", ClpcIndex.dcs, keys.dcs),
            ("Package Energy", ClpcIndex.chip, keys.chip),
        ]
        let channels = NSMutableArray()
        for (name, index, key) in reports {
            let id = (UInt64(index) << 32) | UInt64(key)
            channels.add(Self.clpcChannel(driverID: driverID, id: id, name: name))
        }
        let dict = NSMutableDictionary()
        dict["IOReportChannels"] = channels
        var subscribed: CFDictionary?
        guard let subscription = api.createSubscription(nil, dict as CFDictionary, &subscribed, 0, nil),
              let subscribed else { return }
        clpcSubscription = subscription
        clpcChannels = subscribed
    }

    /// A channel description carrying the opaque CLPC report ID, as macmon and
    /// macpow synthesize it: `(table index << 32) | key`, simple integer
    /// format, power category, one element, energy unit in nJ.
    private static func clpcChannel(driverID: UInt64, id: UInt64, name: String) -> NSDictionary {
        let channelType: Int64 = 1 | (2 << 16) | (1 << 32)
        let unit: Int64 = (3 << 56) | (118 << 32) // nJ
        let legend: [Any] = [NSNumber(value: id), NSNumber(value: channelType), name as NSString]
        let info: [String: Any] = ["IOReportChannelUnit": NSNumber(value: unit)]
        return [
            "DriverID": NSNumber(value: driverID),
            "DriverName": "AppleCLPC",
            "IOReportGroupName": "CLPC",
            "IOReportSubGroupName": "Energy Counters",
            "IOReportChannelInfo": info,
            "LegendChannel": legend,
        ]
    }

    /// Locate the AppleCLPC IORegistry service: its registry entry ID is the
    /// DriverID the synthesized channels must carry, and its bundle identifier
    /// selects the report keys for this SoC driver.
    private static func findCLPCDriver() -> (UInt64, String)? {
        guard let matching = IOServiceMatching("AppleCLPC") else { return nil }
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        var found: (UInt64, String)?
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            var entryID: UInt64 = 0
            guard IORegistryEntryGetRegistryEntryID(entry, &entryID) == KERN_SUCCESS else { continue }
            let prop = IORegistryEntryCreateCFProperty(entry, "CFBundleIdentifier" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
            guard let bundle = prop as? String else { continue }
            found = (entryID, bundle)
            break
        }
        return found
    }

    private static let energyChannelNames: Set<String> = [
        "CPU Energy", "EACC_CPU", "PACC0_CPU", "PACC1_CPU",
        "GPU Energy", "GPU0", "ANE0", "DRAM0", "DCS0",
    ]

    private func setupEnergyModel(api: API) {
        guard let base = api.copyInGroup("Energy Model" as CFString, nil, 0, 0) else { return }
        let selected = NSMutableArray()
        for channel in Self.channelArray(base) {
            let name = Self.cfString(api.getName(channel))
            if Self.energyChannelNames.contains(name) { selected.add(channel) }
        }
        guard selected.count > 0 else { return }
        let dict = NSMutableDictionary()
        dict["IOReportChannels"] = selected
        var subscribed: CFDictionary?
        guard let subscription = api.createSubscription(nil, dict as CFDictionary, &subscribed, 0, nil),
              let subscribed else { return }
        energySubscription = subscription
        energyChannels = subscribed
    }

    // MARK: Sampling

    /// Sample both subscriptions and return the best live reading. Returns nil
    /// on the first call (baseline only) and whenever no counter is live.
    func sample() -> HardwarePowerReading? {
        guard let api else { return nil }
        let now = DispatchTime.now().uptimeNanoseconds
        let date = Date()
        let clpc = sampleCLPC(api: api, now: now, at: date)
        let energy = sampleEnergyModel(api: api, now: now, at: date)
        if let clpc, clpc.hasAnyValue { return clpc }
        if let energy, energy.hasAnyValue { return energy }
        return nil
    }

    private func sampleCLPC(api: API, now: UInt64, at date: Date) -> HardwarePowerReading? {
        guard let subscription = clpcSubscription, let channels = clpcChannels,
              let current = api.createSamples(subscription, channels, nil) else { return nil }
        let previous = previousCLPC
        let previousNs = previousCLPCNs
        previousCLPC = current
        previousCLPCNs = now
        guard let previous, previousNs > 0 else { return nil }
        let seconds = Double(now - previousNs) / 1_000_000_000
        guard seconds > 0.001, let delta = api.createDelta(previous, current, nil) else { return nil }
        var watts: [String: Double] = [:]
        for channel in Self.channelArray(delta) {
            let name = Self.cfString(api.getName(channel))
            let value = api.getSimple(channel, 0)
            // A negative delta is a counter reset / invalid sentinel, not power.
            guard value >= 0 else { continue }
            watts[name] = Double(value) / seconds / 1_000_000_000
        }
        guard !watts.isEmpty else { return nil }
        return HardwarePowerReading(
            source: .clpc,
            cpuW: watts["CPU Energy"],
            gpuW: watts["GPU Energy"],
            aneW: watts["ANE"],
            dramW: watts["DRAM"],
            dcsW: watts["DCS"],
            packageW: watts["Package Energy"],
            efficiencyW: nil,
            performanceW: nil,
            sampledAt: date
        )
    }

    private func sampleEnergyModel(api: API, now: UInt64, at date: Date) -> HardwarePowerReading? {
        guard let subscription = energySubscription, let channels = energyChannels,
              let current = api.createSamples(subscription, channels, nil) else { return nil }
        let previous = previousEnergy
        let previousNs = previousEnergyNs
        previousEnergy = current
        previousEnergyNs = now
        guard let previous, previousNs > 0 else { return nil }
        let seconds = Double(now - previousNs) / 1_000_000_000
        guard seconds > 0.001, let delta = api.createDelta(previous, current, nil) else { return nil }
        var watts: [String: Double] = [:]
        for channel in Self.channelArray(delta) {
            let name = Self.cfString(api.getName(channel))
            let unit = Self.cfString(api.getUnit(channel))
            let value = api.getSimple(channel, 0)
            guard value >= 0 else { continue }
            let joules: Double
            switch unit {
            case "mJ": joules = 1e-3
            case "uJ": joules = 1e-6
            case "nJ": joules = 1e-9
            default: continue
            }
            watts[name] = Double(value) * joules / seconds
        }
        // On macOS 27 the Energy Model counters freeze at 0 without the private
        // entitlement. Require a moving CPU counter before trusting the group:
        // a frozen model must read as "unavailable", never as 0 W.
        let clusterE = watts["EACC_CPU"]
        let clusterP0 = watts["PACC0_CPU"]
        let clusterP1 = watts["PACC1_CPU"]
        let clusterSum = [clusterE, clusterP0, clusterP1].compactMap { $0 }.reduce(0, +)
        let cpu = watts["CPU Energy"].flatMap { $0 > 0 ? $0 : nil } ?? (clusterSum > 0 ? clusterSum : nil)
        guard let cpu else { return nil }
        let gpu = watts["GPU Energy"].flatMap { $0 > 0 ? $0 : nil } ?? watts["GPU0"]
        let ane = watts.first { $0.key.hasPrefix("ANE") }?.value
        let dram = watts.first { $0.key.hasPrefix("DRAM") }?.value
        let dcs = watts.first { $0.key.hasPrefix("DCS") }?.value
        let performance = [clusterP0, clusterP1].compactMap { $0 }.reduce(0, +)
        return HardwarePowerReading(
            source: .energyModel,
            cpuW: cpu,
            gpuW: gpu,
            aneW: ane,
            dramW: dram,
            dcsW: dcs,
            packageW: nil,
            efficiencyW: clusterE,
            performanceW: performance > 0 ? performance : nil,
            sampledAt: date
        )
    }

    // MARK: CF helpers

    private static func cfString(_ value: CFString?) -> String {
        (value as String?) ?? ""
    }

    private static func channelArray(_ dict: CFDictionary?) -> [CFDictionary] {
        guard let dict else { return [] }
        let key = "IOReportChannels" as CFString
        guard let raw = CFDictionaryGetValue(dict, Unmanaged.passUnretained(key).toOpaque()) else { return [] }
        let array = Unmanaged<CFArray>.fromOpaque(raw).takeUnretainedValue()
        var out: [CFDictionary] = []
        out.reserveCapacity(CFArrayGetCount(array))
        for index in 0..<CFArrayGetCount(array) {
            if let pointer = CFArrayGetValueAtIndex(array, index) {
                out.append(Unmanaged<CFDictionary>.fromOpaque(pointer).takeUnretainedValue())
            }
        }
        return out
    }
}
