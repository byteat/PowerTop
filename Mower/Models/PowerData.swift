import Foundation

enum PowerDataSource {
    case telemetry
    case legacy
}

/// How macOS exposes per-cell battery telemetry on this machine.
enum BatteryCellTelemetryLayout: Equatable {
    /// Pack-level `CellVoltage` / `Qmax` arrays — one entry per physical cell.
    case perCellArrays
    /// Bank/cell nodes — voltage and Qmax per series group, currents per parallel cell.
    /// `parallelCountKnown` is false when no cell nodes were found (topology shows series groups only).
    case seriesParallel(seriesCount: Int, parallelCount: Int, parallelCountKnown: Bool)
}

struct BatteryParallelCellCurrent: Equatable {
    let bankID: Int
    let cellID: Int
    let currentMA: Int
}

struct PowerData {
    // Core power metrics
    let systemPowerW: Double          // SystemLoad / 1000 — total system load (consumption)
    let batteryPowerW: Double         // −BatteryPower / 1000 — positive=discharge, negative=charge (app sign)
    let acInputW: Double              // SystemPowerIn / 1000 on AC — AC adapter input (≤ 15 W on this Mac)
    let acAdapterWattage: Int
    let batteryPercent: Int
    let isOnAC: Bool
    let isCharging: Bool
    let fullyCharged: Bool
    let wallPowerW: Double?
    let adapterEfficiencyLossW: Double?
    let systemVoltageMV: Int?
    let systemCurrentMA: Int?
    let batteryVoltageMV: Int?
    let batteryAmperageMA: Int?
    let batteryTemperatureC: Double?
    let cycleCount: Int?
    let adapterDescription: String?
    let dataSource: PowerDataSource
    let timestamp: Date
    let connectionPhase: PowerConnectionPhase

    // Battery health
    let batteryHealthPercent: Int?
    let designCapacityMAH: Int?
    let rawMaxCapacityMAH: Int?
    let nominalChargeCapacityMAH: Int?
    let designCycleCount: Int?

    // Charging details
    let chargingVoltageMV: Int?
    let chargingCurrentMA: Int?
    let notChargingReason: Int?
    let vacVoltageLimit: Int?

    // Cell-level data
    let cellVoltagesMV: [Int]?
    let stateOfCharge: Int?
    let qmaxMAH: [Int]?
    let batteryCellLayout: BatteryCellTelemetryLayout?
    let batteryParallelCellCurrents: [BatteryParallelCellCurrent]?
    let dailyMinSoc: Int?
    let dailyMaxSoc: Int?
    /// Effective charge target (1–100). 100 means physical full charge.
    let chargeLimitPercent: Int
    let chargeLimitSource: BatteryChargeLimitSource

    // Lifetime statistics
    let totalOperatingTimeMin: Int?
    let lifetimeMaxTempC: Int?
    let lifetimeMinTempC: Int?
    let lifetimeAvgTempC: Int?
    let lifetimeMaxPackVoltageMV: Int?
    let lifetimeMinPackVoltageMV: Int?
    let lifetimeMaxChargeCurrentMA: Int?
    let lifetimeMaxDischargeCurrentMA: Int?

    // Device info
    let batterySerial: String?
    let deviceName: String?
    let instantAmperageMA: Int?
    let atCriticalLevel: Bool?
    let permanentFailureStatus: Int?
    let batteryCellDisconnectCount: Int?

    // Battery timing and capacity (from IOKit; display via computed helpers below)
    let avgTimeToEmptyMinutes: Int?
    let avgTimeToFullMinutes: Int?
    let remainingCapacityMAH: Int?
    let fullChargeCapacityMAH: Int?
    let averageSystemPowerW: Double?
    let batteryManufactureDate: String?
    /// EMA-smoothed discharge/charge power for time estimates (set by PowerMonitor).
    let smoothedDischargePowerW: Double?
    let smoothedChargePowerW: Double?

    // Full memberwise init (package-internal; centralizes all assignments to avoid drift across call sites)
    init(
        systemPowerW: Double, batteryPowerW: Double, acInputW: Double,
        acAdapterWattage: Int, batteryPercent: Int,
        isOnAC: Bool, isCharging: Bool, fullyCharged: Bool,
        wallPowerW: Double?, adapterEfficiencyLossW: Double?,
        systemVoltageMV: Int?, systemCurrentMA: Int?,
        batteryVoltageMV: Int?, batteryAmperageMA: Int?,
        batteryTemperatureC: Double?, cycleCount: Int?,
        adapterDescription: String?, dataSource: PowerDataSource, timestamp: Date,
        connectionPhase: PowerConnectionPhase,
        batteryHealthPercent: Int?, designCapacityMAH: Int?, rawMaxCapacityMAH: Int?,
        nominalChargeCapacityMAH: Int?, designCycleCount: Int?,
        chargingVoltageMV: Int?, chargingCurrentMA: Int?, notChargingReason: Int?, vacVoltageLimit: Int?,
        cellVoltagesMV: [Int]?, stateOfCharge: Int?, qmaxMAH: [Int]?,
        batteryCellLayout: BatteryCellTelemetryLayout?, batteryParallelCellCurrents: [BatteryParallelCellCurrent]?,
        dailyMinSoc: Int?, dailyMaxSoc: Int?,
        chargeLimitPercent: Int, chargeLimitSource: BatteryChargeLimitSource,
        totalOperatingTimeMin: Int?,
        lifetimeMaxTempC: Int?, lifetimeMinTempC: Int?, lifetimeAvgTempC: Int?,
        lifetimeMaxPackVoltageMV: Int?, lifetimeMinPackVoltageMV: Int?,
        lifetimeMaxChargeCurrentMA: Int?, lifetimeMaxDischargeCurrentMA: Int?,
        batterySerial: String?, deviceName: String?,
        instantAmperageMA: Int?, atCriticalLevel: Bool?,
        permanentFailureStatus: Int?, batteryCellDisconnectCount: Int?,
        avgTimeToEmptyMinutes: Int?, avgTimeToFullMinutes: Int?,
        remainingCapacityMAH: Int?, fullChargeCapacityMAH: Int?,
        averageSystemPowerW: Double?, batteryManufactureDate: String?,
        smoothedDischargePowerW: Double?, smoothedChargePowerW: Double?
    ) {
        self.systemPowerW = systemPowerW
        self.batteryPowerW = batteryPowerW
        self.acInputW = acInputW
        self.acAdapterWattage = acAdapterWattage
        self.batteryPercent = batteryPercent
        self.isOnAC = isOnAC
        self.isCharging = isCharging
        self.fullyCharged = fullyCharged
        self.wallPowerW = wallPowerW
        self.adapterEfficiencyLossW = adapterEfficiencyLossW
        self.systemVoltageMV = systemVoltageMV
        self.systemCurrentMA = systemCurrentMA
        self.batteryVoltageMV = batteryVoltageMV
        self.batteryAmperageMA = batteryAmperageMA
        self.batteryTemperatureC = batteryTemperatureC
        self.cycleCount = cycleCount
        self.adapterDescription = adapterDescription
        self.dataSource = dataSource
        self.timestamp = timestamp
        self.connectionPhase = connectionPhase
        self.batteryHealthPercent = batteryHealthPercent
        self.designCapacityMAH = designCapacityMAH
        self.rawMaxCapacityMAH = rawMaxCapacityMAH
        self.nominalChargeCapacityMAH = nominalChargeCapacityMAH
        self.designCycleCount = designCycleCount
        self.chargingVoltageMV = chargingVoltageMV
        self.chargingCurrentMA = chargingCurrentMA
        self.notChargingReason = notChargingReason
        self.vacVoltageLimit = vacVoltageLimit
        self.cellVoltagesMV = cellVoltagesMV
        self.stateOfCharge = stateOfCharge
        self.qmaxMAH = qmaxMAH
        self.batteryCellLayout = batteryCellLayout
        self.batteryParallelCellCurrents = batteryParallelCellCurrents
        self.dailyMinSoc = dailyMinSoc
        self.dailyMaxSoc = dailyMaxSoc
        self.chargeLimitPercent = min(max(chargeLimitPercent, 1), 100)
        self.chargeLimitSource = chargeLimitSource
        self.totalOperatingTimeMin = totalOperatingTimeMin
        self.lifetimeMaxTempC = lifetimeMaxTempC
        self.lifetimeMinTempC = lifetimeMinTempC
        self.lifetimeAvgTempC = lifetimeAvgTempC
        self.lifetimeMaxPackVoltageMV = lifetimeMaxPackVoltageMV
        self.lifetimeMinPackVoltageMV = lifetimeMinPackVoltageMV
        self.lifetimeMaxChargeCurrentMA = lifetimeMaxChargeCurrentMA
        self.lifetimeMaxDischargeCurrentMA = lifetimeMaxDischargeCurrentMA
        self.batterySerial = batterySerial
        self.deviceName = deviceName
        self.instantAmperageMA = instantAmperageMA
        self.atCriticalLevel = atCriticalLevel
        self.permanentFailureStatus = permanentFailureStatus
        self.batteryCellDisconnectCount = batteryCellDisconnectCount
        self.avgTimeToEmptyMinutes = avgTimeToEmptyMinutes
        self.avgTimeToFullMinutes = avgTimeToFullMinutes
        self.remainingCapacityMAH = remainingCapacityMAH
        self.fullChargeCapacityMAH = fullChargeCapacityMAH
        self.averageSystemPowerW = averageSystemPowerW
        self.batteryManufactureDate = batteryManufactureDate
        self.smoothedDischargePowerW = smoothedDischargePowerW
        self.smoothedChargePowerW = smoothedChargePowerW
    }

    // MARK: - Computed properties

    var isConnectingAC: Bool {
        connectionPhase == .connectingAC
    }

    /// State machine or ExternalConnected=false — stale telemetry is ignored.
    private var clearlyOnBattery: Bool {
        connectionPhase == .onBattery || !isOnAC
    }

    /// AC adapter input used for state logic — zero when unplugged or still connecting.
    /// `SystemPowerIn` on AC (≈ 11.8 W with a 15 W adapter), corroborated by
    /// `SystemVoltageIn × SystemCurrentIn`.
    var effectiveACInputW: Double {
        if clearlyOnBattery || isConnectingAC { return 0 }
        return isOnAC ? acInputW : 0
    }

    /// Effective AC status — driven by connection phase, then telemetry.
    var effectiveIsOnAC: Bool {
        if clearlyOnBattery { return false }
        if isConnectingAC { return true }
        if effectiveACInputW > 0 { return true }
        if isCharging { return true }
        return connectionPhase == .onAC
    }

    /// Effective AC adapter input in watts (`SystemPowerIn` on AC).
    /// On charging AC: AC input = System load + battery charge.
    /// On supplemental discharge: AC input + battery discharge = System load.
    var effectiveACOutputW: Double {
        if !effectiveIsOnAC || isConnectingAC { return 0 }
        if effectiveACInputW > 0 { return effectiveACInputW }
        if isBatteryCharging {
            return systemPowerW + batteryChargeRateW
        }
        return systemPowerW
    }

    private var isBatteryDischarging: Bool {
        batteryPowerW > 0.3
    }

    /// Whether the battery is actively charging (app sign: `batteryPowerW < -0.3`).
    /// `IsCharging` / `pmset charging` never override the measured current direction:
    /// they stay 1 while the battery supplements a weak adapter.
    var isBatteryCharging: Bool {
        if clearlyOnBattery || isConnectingAC { return false }
        if isBatteryDischarging { return false }
        if batteryPowerW < -0.3 { return true }

        let hasSurplusAC = effectiveACInputW > systemPowerW + 0.5
        if hasSurplusAC {
            if fullyCharged { return false }
            if let reason = notChargingReason, reason != 0 { return false }
            return true
        }

        return false
    }

    /// Battery charge rate in watts (positive value).
    var batteryChargeRateW: Double {
        if !isBatteryCharging { return 0 }
        if batteryPowerW < 0 { return abs(batteryPowerW) }
        if effectiveACInputW > systemPowerW { return effectiveACInputW - systemPowerW }
        return 0
    }

    /// How much power the AC adapter provides
    var acProvidesW: Double {
        effectiveACOutputW
    }

    /// How much power the battery provides to the system (discharge only)
    var batteryProvidesW: Double {
        if !effectiveIsOnAC { return systemPowerW }
        if isSupplementalDischarge { return batterySupplementalW }
        return 0
    }

    /// How much power the battery is receiving (charging)
    var batteryChargingW: Double {
        batteryChargeRateW
    }

    var powerSourceDescription: String {
        if isConnectingAC { return String(localized: "AC Connecting") }
        if isBatteryCharging { return String(localized: "AC Charging") }
        if isSupplementalDischarge { return String(localized: "AC + Battery Supplement") }
        if !effectiveIsOnAC { return String(localized: "Battery Discharging") }
        return String(localized: "AC Powered")
    }

    /// Battery is supplementing AC (AC can't provide enough power alone)
    var isSupplementalDischarge: Bool {
        guard !isConnectingAC, effectiveIsOnAC, effectiveACInputW > 0, !isBatteryCharging else { return false }
        if isBatteryDischarging { return true }
        return effectiveACInputW + 0.5 < systemPowerW
    }

    /// How much power the battery contributes during supplemental discharge.
    var batterySupplementalW: Double {
        guard isSupplementalDischarge else { return 0 }
        if batteryPowerW > 0.3 { return batteryPowerW }
        return max(0, systemPowerW - effectiveACInputW)
    }

    /// Primary wattage shown in the popover header.
    var headerPowerW: Double {
        if isConnectingAC || !effectiveIsOnAC || isSupplementalDischarge { return systemPowerW }
        return effectiveACOutputW
    }

    /// Raw wattage for the menu bar — AC charging shows AC input; all other scenarios show total system load.
    var menuBarPowerW: Double {
        if isBatteryCharging { return effectiveACOutputW }
        return systemPowerW
    }

    /// Rounded menu bar power, capped at 99 W.
    var menuBarPowerRoundedW: Int {
        min(99, max(0, Int(menuBarPowerW.rounded())))
    }

    /// Whether actual menu bar power exceeds the display cap.
    var menuBarPowerExceedsCap: Bool {
        menuBarPowerW > 99
    }

    /// Supplemental discharge while on AC — battery still discharging despite charger connected.
    var menuBarPowerShowsBatteryWarning: Bool {
        isSupplementalDischarge
    }

    /// Whether the menu bar should prefix a warning symbol (colors are ignored in the menu bar).
    var menuBarPowerShowsWarning: Bool {
        menuBarPowerShowsBatteryWarning || menuBarPowerExceedsCap
    }

    /// Compact menu bar label text, e.g. "19W" or "⚠ 33W".
    var menuBarPowerText: String {
        let power = "\(menuBarPowerRoundedW)W"
        if menuBarPowerShowsWarning { return "⚠ \(power)" }
        return power
    }

    var validAvgTimeToEmptyMinutes: Int? {
        isValidBatteryTimeMinutes(avgTimeToEmptyMinutes)
    }

    var validAvgTimeToFullMinutes: Int? {
        isValidBatteryTimeMinutes(avgTimeToFullMinutes)
    }

    /// Remaining stored energy (Wh) from coulomb count × pack voltage.
    var remainingEnergyWh: Double? {
        if let remaining = remainingCapacityMAH, let voltage = batteryVoltageMV, remaining > 0, voltage > 0 {
            return Double(remaining) * Double(voltage) / 1_000_000.0
        }
        guard let capacity = fullChargeCapacityMAH ?? rawMaxCapacityMAH ?? nominalChargeCapacityMAH,
              capacity > 0, let voltage = batteryVoltageMV, voltage > 0 else { return nil }
        let soc = stateOfCharge ?? batteryPercent
        guard soc > 0 else { return nil }
        return Double(capacity) * Double(soc) / 100.0 * Double(voltage) / 1_000_000.0
    }

    /// mAh × mV / 1e6 = Wh. Pack voltage is the only voltage we read live; using it for
    /// all three figures keeps them comparable (a fixed nominal voltage would drift as
    /// the pack voltage sags).
    private func energyWh(from capacityMAH: Int?) -> Double? {
        guard let capacity = capacityMAH, capacity > 0,
              let voltage = batteryVoltageMV, voltage > 0 else { return nil }
        return Double(capacity) * Double(voltage) / 1_000_000.0
    }

    /// Design (as-shipped) total capacity in Wh.
    var designEnergyWh: Double? { energyWh(from: designCapacityMAH) }

    /// Full-charge total capacity in Wh (current maximum the pack can hold).
    var fullChargeEnergyWh: Double? {
        energyWh(from: fullChargeCapacityMAH ?? rawMaxCapacityMAH ?? nominalChargeCapacityMAH)
    }

    /// System-calibrated full-charge capacity in Wh (nominal / calibrated mAh).
    var nominalChargeEnergyWh: Double? { energyWh(from: nominalChargeCapacityMAH) }

    /// Charge currently stored in Wh.
    var currentEnergyWh: Double? { remainingEnergyWh }

    var isAtChargeLimit: Bool {
        guard isBatteryCharging else { return false }
        let currentSoc = stateOfCharge ?? batteryPercent
        guard currentSoc >= chargeLimitPercent else { return false }
        // SOC can read above the hold point while the pack is still accepting charge.
        return batteryChargeRateW < 1.0
    }

    /// Energy still needed to reach the effective charge target (Wh).
    var energyToFullWh: Double? {
        guard isBatteryCharging, !isAtChargeLimit else { return nil }
        guard let full = fullChargeCapacityMAH ?? rawMaxCapacityMAH ?? nominalChargeCapacityMAH,
              full > 0,
              let voltage = batteryVoltageMV, voltage > 0 else { return nil }

        let currentSoc = stateOfCharge ?? batteryPercent
        guard currentSoc < chargeLimitPercent else { return nil }

        let targetCapacityMAH = full * chargeLimitPercent / 100
        if let remaining = remainingCapacityMAH, remaining > 0 {
            let deltaMAH = targetCapacityMAH - remaining
            if deltaMAH > 0 {
                return Double(deltaMAH) * Double(voltage) / 1_000_000.0
            }
        }

        let socDelta = chargeLimitPercent - currentSoc
        if socDelta > 0 {
            return Double(full) * Double(socDelta) / 100.0 * Double(voltage) / 1_000_000.0
        }
        return nil
    }

    private var dischargePowerForEstimateW: Double? {
        if let smoothed = smoothedDischargePowerW, smoothed >= 0.2 { return smoothed }
        if isSupplementalDischarge {
            // Only battery outflow drains the pack; system load includes AC contribution.
            return batterySupplementalW >= 0.2 ? batterySupplementalW : nil
        }
        if !effectiveIsOnAC {
            return systemPowerW >= 0.2 ? systemPowerW : nil
        }
        return nil
    }

    private var chargePowerForEstimateW: Double? {
        if let smoothed = smoothedChargePowerW, smoothed >= 0.2 { return smoothed }
        let rate = batteryChargeRateW
        return rate >= 0.2 ? rate : nil
    }

    private var computedTimeToEmptyMinutes: Int? {
        guard !isConnectingAC, !isBatteryCharging else { return nil }
        guard let energyWh = remainingEnergyWh, let powerW = dischargePowerForEstimateW else { return nil }
        return Self.minutesFromEnergy(energyWh: energyWh, powerW: powerW)
    }

    private var computedTimeToFullMinutes: Int? {
        guard let energyWh = energyToFullWh, let powerW = chargePowerForEstimateW else { return nil }
        return Self.minutesFromEnergy(energyWh: energyWh, powerW: powerW)
    }

    /// Scale macOS time-to-full (100%) down when a lower charge target applies.
    private var scaledAvgTimeToFullForLimit: Int? {
        guard let avg = validAvgTimeToFullMinutes else { return nil }
        guard chargeLimitPercent < 100 else { return avg }
        let currentSoc = stateOfCharge ?? batteryPercent
        guard currentSoc < chargeLimitPercent else { return nil }
        let socToFull = 100 - currentSoc
        let socToTarget = chargeLimitPercent - currentSoc
        guard socToFull > 0, socToTarget > 0 else { return nil }
        return Self.cappedMinutes(avg * socToTarget / socToFull)
    }

    var estimatedTimeRemainingMinutes: Int? {
        if isBatteryCharging {
            if isAtChargeLimit { return nil }
            if chargeLimitPercent < 100 {
                return computedTimeToFullMinutes
                    ?? scaledAvgTimeToFullForLimit
                    ?? validAvgTimeToFullMinutes
            }
            return validAvgTimeToFullMinutes ?? computedTimeToFullMinutes
        }
        guard !isConnectingAC else { return nil }
        return validAvgTimeToEmptyMinutes ?? computedTimeToEmptyMinutes
    }

    /// True when macOS did not supply a valid AvgTimeTo* value and we used our own model.
    var estimatedTimeIsComputed: Bool {
        guard estimatedTimeRemainingMinutes != nil else { return false }
        if isBatteryCharging {
            if computedTimeToFullMinutes != nil { return true }
            if chargeLimitPercent < 100, scaledAvgTimeToFullForLimit != nil { return true }
            return validAvgTimeToFullMinutes == nil
        }
        return validAvgTimeToEmptyMinutes == nil
    }

    var estimatedTimeRemainingText: String? {
        guard let minutes = estimatedTimeRemainingMinutes else { return nil }
        return Self.formatDuration(minutes: minutes)
    }

    var estimatedTimeRemainingLabel: String {
        if isBatteryCharging {
            if chargeLimitPercent < 100 {
                return String(format: String(localized: "Est. Time to %d%%"), chargeLimitPercent)
            }
            return String(localized: "Est. Time to Full")
        }
        return String(localized: "Time Until Empty")
    }

    private static func formatDuration(minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 { return "\(hours)h \(mins)m" }
        return "\(mins)m"
    }

    private static func minutesFromEnergy(energyWh: Double, powerW: Double) -> Int? {
        guard powerW >= 0.2, energyWh > 0 else { return nil }
        return cappedMinutes(Int((energyWh / powerW) * 60.0))
    }

    private static func cappedMinutes(_ minutes: Int) -> Int {
        min(max(0, minutes), 99 * 60 + 59)
    }

    var notChargingReasonDescription: String? {
        guard let reason = notChargingReason, reason != 0 else { return nil }
        // Check individual bits/flags
        if reason & 0x01000000 != 0 { return String(localized: "Optimized Battery Charging") }
        if reason & 0x00000002 != 0 { return String(localized: "Temperature Too High") }
        if reason & 0x00000001 != 0 { return String(localized: "Battery Fully Charged") }
        if reason & 0x00000004 != 0 { return String(localized: "Battery Abnormal") }
        if reason & 0x00000080 != 0 { return String(localized: "Charger Power Insufficient") }
        // Fallback for unknown codes
        return String(format: String(localized: "Reason Code %1$@ (0x%2$@)"), "\(reason)", String(format: "%X", reason))
    }

    static let empty = PowerData(
        systemPowerW: 0, batteryPowerW: 0, acInputW: 0,
        acAdapterWattage: 0, batteryPercent: 0,
        isOnAC: false, isCharging: false, fullyCharged: false,
        wallPowerW: nil, adapterEfficiencyLossW: nil,
        systemVoltageMV: nil, systemCurrentMA: nil,
        batteryVoltageMV: nil, batteryAmperageMA: nil,
        batteryTemperatureC: nil, cycleCount: nil,
        adapterDescription: nil, dataSource: .telemetry, timestamp: Date(),
        connectionPhase: .onBattery,
        batteryHealthPercent: nil, designCapacityMAH: nil, rawMaxCapacityMAH: nil,
        nominalChargeCapacityMAH: nil, designCycleCount: nil,
        chargingVoltageMV: nil, chargingCurrentMA: nil,
        notChargingReason: nil, vacVoltageLimit: nil,
        cellVoltagesMV: nil, stateOfCharge: nil, qmaxMAH: nil,
        batteryCellLayout: nil, batteryParallelCellCurrents: nil,
        dailyMinSoc: nil, dailyMaxSoc: nil,
        chargeLimitPercent: 100, chargeLimitSource: .none,
        totalOperatingTimeMin: nil,
        lifetimeMaxTempC: nil, lifetimeMinTempC: nil, lifetimeAvgTempC: nil,
        lifetimeMaxPackVoltageMV: nil, lifetimeMinPackVoltageMV: nil,
        lifetimeMaxChargeCurrentMA: nil, lifetimeMaxDischargeCurrentMA: nil,
        batterySerial: nil, deviceName: nil,
        instantAmperageMA: nil, atCriticalLevel: nil,
        permanentFailureStatus: nil, batteryCellDisconnectCount: nil,
        avgTimeToEmptyMinutes: nil, avgTimeToFullMinutes: nil,
        remainingCapacityMAH: nil, fullChargeCapacityMAH: nil,
        averageSystemPowerW: nil, batteryManufactureDate: nil,
        smoothedDischargePowerW: nil, smoothedChargePowerW: nil
    ) // delegates to private init below (centralized)

    func withConnectionPhase(_ phase: PowerConnectionPhase) -> PowerData {
        withConnectionPhase(phase, smoothedDischargePowerW: smoothedDischargePowerW, smoothedChargePowerW: smoothedChargePowerW)
    }

    func withSmoothedPower(dischargeW: Double?, chargeW: Double?) -> PowerData {
        withConnectionPhase(connectionPhase, smoothedDischargePowerW: dischargeW, smoothedChargePowerW: chargeW)
    }

    private func withConnectionPhase(
        _ phase: PowerConnectionPhase,
        smoothedDischargePowerW: Double?,
        smoothedChargePowerW: Double?
    ) -> PowerData {
        PowerData(
            systemPowerW: systemPowerW, batteryPowerW: batteryPowerW, acInputW: acInputW,
            acAdapterWattage: acAdapterWattage, batteryPercent: batteryPercent,
            isOnAC: isOnAC, isCharging: isCharging, fullyCharged: fullyCharged,
            wallPowerW: wallPowerW, adapterEfficiencyLossW: adapterEfficiencyLossW,
            systemVoltageMV: systemVoltageMV, systemCurrentMA: systemCurrentMA,
            batteryVoltageMV: batteryVoltageMV, batteryAmperageMA: batteryAmperageMA,
            batteryTemperatureC: batteryTemperatureC, cycleCount: cycleCount,
            adapterDescription: adapterDescription, dataSource: dataSource, timestamp: timestamp,
            connectionPhase: phase,
            batteryHealthPercent: batteryHealthPercent, designCapacityMAH: designCapacityMAH,
            rawMaxCapacityMAH: rawMaxCapacityMAH, nominalChargeCapacityMAH: nominalChargeCapacityMAH,
            designCycleCount: designCycleCount, chargingVoltageMV: chargingVoltageMV,
            chargingCurrentMA: chargingCurrentMA, notChargingReason: notChargingReason,
            vacVoltageLimit: vacVoltageLimit, cellVoltagesMV: cellVoltagesMV,
            stateOfCharge: stateOfCharge, qmaxMAH: qmaxMAH,
            batteryCellLayout: batteryCellLayout, batteryParallelCellCurrents: batteryParallelCellCurrents,
            dailyMinSoc: dailyMinSoc,
            dailyMaxSoc: dailyMaxSoc,
            chargeLimitPercent: chargeLimitPercent, chargeLimitSource: chargeLimitSource,
            totalOperatingTimeMin: totalOperatingTimeMin,
            lifetimeMaxTempC: lifetimeMaxTempC, lifetimeMinTempC: lifetimeMinTempC,
            lifetimeAvgTempC: lifetimeAvgTempC, lifetimeMaxPackVoltageMV: lifetimeMaxPackVoltageMV,
            lifetimeMinPackVoltageMV: lifetimeMinPackVoltageMV,
            lifetimeMaxChargeCurrentMA: lifetimeMaxChargeCurrentMA,
            lifetimeMaxDischargeCurrentMA: lifetimeMaxDischargeCurrentMA,
            batterySerial: batterySerial, deviceName: deviceName,
            instantAmperageMA: instantAmperageMA, atCriticalLevel: atCriticalLevel,
            permanentFailureStatus: permanentFailureStatus,
            batteryCellDisconnectCount: batteryCellDisconnectCount,
            avgTimeToEmptyMinutes: avgTimeToEmptyMinutes, avgTimeToFullMinutes: avgTimeToFullMinutes,
            remainingCapacityMAH: remainingCapacityMAH, fullChargeCapacityMAH: fullChargeCapacityMAH,
            averageSystemPowerW: averageSystemPowerW, batteryManufactureDate: batteryManufactureDate,
            smoothedDischargePowerW: smoothedDischargePowerW, smoothedChargePowerW: smoothedChargePowerW
        )
    }
}


/// Power attribution helpers shared by the popover, hover panel and detail view.
enum PowerAttribution {
    /// Maps raw `AppleSmartBattery.PowerTelemetryData` (milliwatts / milliamps / millivolts)
    /// to the displayed watts, preserving energy conservation in every state.
    ///
    /// Verified on this Mac (Apple M1 Pro, macOS 27.3, 15 W adapter):
    ///   - `SystemPowerIn` ≈ 11.79–11.93 W, constant under load and confirmed by
    ///     `SystemVoltageIn × SystemCurrentIn` → **AC adapter input** (≤ 15 W spec).
    ///   - `SystemLoad` = 22.0 → 29.4 → 41.7 W under load → **total system load**.
    ///   - `SystemLoad = SystemPowerIn + |BatteryPower|` holds exactly on every sample.
    ///   - `BatteryPower < 0` and `Amperage < 0` mean **battery discharge** (positive current
    ///     is charging). Confirmed by a 45 s 6-core `yes` load: capacity dropped 76% → 74%
    ///     while `Amperage = −1498 mA`, `BatteryPower = −17.58 W`. `IsCharging` / `pmset charging`
    ///     remain 1 during supplemental discharge, so they only mean "charger attached",
    ///     never the current direction.
    ///
    /// Conservation:
    ///   - AC + battery supplement = System load (11.934 + 29.719 = 41.653 W)
    ///   - AC input = System load + battery charge (when the adapter covers the load)
    ///   - Unplugged: battery discharge = System load
    ///
    /// The returned `batteryPowerW` follows the app's sign convention:
    /// positive = discharge, negative = charge (i.e. the negation of raw IOKit `BatteryPower`).
    /// `BatteryPower` is preferred over `Amperage × Voltage` because it is the exact term
    /// in the `SystemLoad` identity.
    ///
    /// Pure so the harness can test fixed real samples and synthetic samples for every state.
    static func resolveTelemetry(
        isOnAC: Bool,
        systemLoadMW: Int,
        systemPowerInMW: Int,
        batteryPowerMW: Int,
        amperageMA: Int?,
        voltageMV: Int?,
        systemVoltageInMV: Int?,
        systemCurrentInMA: Int?
    ) -> (systemPowerW: Double, batteryPowerW: Double, acInputW: Double) {
        let threshold = 0.3
        let systemLoadW = max(0, Double(systemLoadMW) / 1000.0)
        let acInputW = isOnAC ? max(0, Double(systemPowerInMW) / 1000.0) : 0
        // Raw IOKit sign: BatteryPower < 0 / Amperage < 0 = discharge.
        // App sign: positive = discharge, negative = charge.
        let batteryDischargeW = -Double(batteryPowerMW) / 1000.0
        let amperageDischargeW: Double? = {
            guard let a = amperageMA, let v = voltageMV, v > 0 else { return nil }
            return -Double(a) * Double(v) / 1_000_000.0
        }()
        let evidence: Double? = {
            if abs(batteryDischargeW) > threshold { return batteryDischargeW }
            if let a = amperageDischargeW, abs(a) > threshold { return a }
            return nil
        }()

        var systemPowerW = 0.0
        var batteryPowerW = 0.0
        if let e = evidence, e > threshold {
            // Battery discharge: AC input + battery discharge = system load.
            batteryPowerW = e
            systemPowerW = systemLoadW > 0 ? systemLoadW : (isOnAC ? acInputW + e : e)
        } else if let e = evidence, e < -threshold {
            // Battery charging: AC input = system load + battery charge.
            let rate = -e
            batteryPowerW = -rate
            systemPowerW = systemLoadW > 0 ? systemLoadW : max(0, acInputW - rate)
        } else if isOnAC, acInputW > systemLoadW + threshold {
            // AC surplus with no explicit battery sign → charging.
            let rate = acInputW - systemLoadW
            batteryPowerW = -rate
            systemPowerW = systemLoadW
        } else if isOnAC, systemLoadW > acInputW + threshold {
            // System load above AC input with no explicit battery sign → supplement.
            let rate = systemLoadW - acInputW
            batteryPowerW = rate
            systemPowerW = systemLoadW
        } else {
            batteryPowerW = evidence ?? 0
            systemPowerW = systemLoadW > 0 ? systemLoadW : (isOnAC ? acInputW : max(0, batteryPowerW))
        }

        if systemPowerW == 0, isOnAC, acInputW > 0 {
            systemPowerW = acInputW
        }
        if systemPowerW == 0, !isOnAC, batteryPowerW > 0 {
            systemPowerW = batteryPowerW
        }
        if systemPowerW == 0, let sv = systemVoltageInMV, let sc = systemCurrentInMA, sv > 0, sc > 0 {
            systemPowerW = Double(sv) * Double(sc) / 1_000_000.0
        }
        return (systemPowerW, batteryPowerW, acInputW)
    }

    /// Mixed-source hardware reading for root mode.
    ///
    /// Root mode's Hardware Power total includes DRAM/DCS: powermetrics does
    /// not report them, so they come from rootless telemetry (IOReport
    /// AppleCLPC or Energy Model) and are added to the root-measured
    /// CPU + GPU + ANE rails, together with the rootless-derived "Other package
    /// items" (CLPC Package − its five listed rails, positive remainder only).
    /// Example: 2.2 + 2.3 + 0.0 + 1.6 + 1.7 + 1.3 ≈ 9.1 W.
    ///
    /// Only available items are summed; nil when nothing is available. The
    /// result has no package counter (packageW = nil) so `totalW` sums the
    /// rails. When the root sample carried no CPU/GPU/ANE rails but did carry
    /// combined power, that combined figure is kept as `combinedFallbackW` so
    /// the total still includes it. The two sources are sampled in slightly
    /// different windows, so the total is a mixed-source summary.
    static func rootMergedHardware(root: HardwarePowerReading, rootless: HardwarePowerReading?) -> HardwarePowerReading {
        let rootlessReading: HardwarePowerReading? = {
            guard let rootless, rootless.source != .powermetricsRoot else { return nil }
            return rootless
        }()
        func finite(_ value: Double?) -> Double? {
            guard let value, value.isFinite else { return nil }
            return value
        }
        let hasRootRails = finite(root.cpuW) != nil || finite(root.gpuW) != nil || finite(root.aneW) != nil
        let fallback = hasRootRails ? nil : finite(root.packageW)
        let residual = packageResidualW(rootlessReading)
        return HardwarePowerReading(
            source: .powermetricsRoot,
            cpuW: finite(root.cpuW),
            gpuW: finite(root.gpuW),
            aneW: finite(root.aneW),
            dramW: finite(rootlessReading?.dramW),
            dcsW: finite(rootlessReading?.dcsW),
            packageW: nil,
            efficiencyW: nil,
            performanceW: nil,
            otherPackageW: residual,
            combinedFallbackW: fallback,
            sampledAt: root.sampledAt
        )
    }

    /// Difference Power = Hardware Power − Software Power, clamped at 0.
    ///
    /// Both sides are the figures shown in the panel: Hardware Power is the
    /// displayed total (root mode: mixed-source total = root CPU + GPU + ANE +
    /// rootless DRAM + DCS + other package items; root off: CLPC package or
    /// Energy Model sum) and Software Power is the displayed value (root mode:
    /// the root all-process estimate apportioned over CPU + GPU + ANE; root
    /// off: the kernel-measured current-user CPU energy). So the visible
    /// identity always holds: Hardware Power = Software Power + Difference
    /// Power. Nothing is deducted a second time — DRAM/DCS and the other
    /// package items (root) or the listed GPU/ANE/DRAM/DCS rails and the
    /// unattributed CPU share (root off) stay in the difference and remain
    /// visible rail by rail in Hardware Power above.
    ///
    /// Only real figures count: nil when hardware telemetry is missing or not
    /// finite, or when software power is absent / estimated / not finite, so no
    /// fake 0 W is ever shown. A real 0.0 is kept; negative gaps clamp to 0.
    static func differenceW(hardware: HardwarePowerReading?, software: SoftwarePowerReading?) -> Double? {
        guard let hardware, let total = hardware.totalW, total.isFinite else { return nil }
        guard let software, let softwareW = software.watts, softwareW.isFinite else { return nil }
        guard software.source != .estimated else { return nil }
        let difference = total - softwareW
        guard difference.isFinite else { return nil }
        return max(0, difference)
    }

    /// Rounding/sampling tolerance for comparing battery-side system telemetry
    /// with the independently measured hardware total. A negative gap within
    /// this tolerance is shown as 0.0 W; a larger negative gap means the
    /// battery-side telemetry is lagging and the remainder is unknown.
    static let outsidePackageToleranceW: Double = 0.05

    /// State of Outside the Package & Other = Whole-Machine Load − Hardware Power.
    enum OutsidePackageState: Equatable {
        /// No usable whole-machine or hardware figure: the row is hidden.
        case unavailable
        /// A non-negative Outside figure (including 0.0 within tolerance).
        case measured(Double)
        /// Battery-side telemetry is below the hardware measurement by more
        /// than the rounding tolerance (it has not refreshed yet). The row
        /// stays visible with "—" instead of a fake 0.0 W.
        case telemetryLag
    }

    /// Whole-machine load shown in the UI. Battery-side `SystemLoad` can stay
    /// stale for tens of seconds while IOReport hardware counters refresh
    /// every second. When the measured hardware total is above the battery-side
    /// value, use the hardware measurement as a lower bound:
    /// `max(systemPowerW, hardware.totalW)`. Normal readings
    /// (system >= hardware) are returned unchanged; missing or non-finite
    /// hardware falls back to the battery-side value.
    static func wholeMachineLoadW(systemPowerW: Double, hardware: HardwarePowerReading?) -> Double {
        if let total = hardware?.totalW, total.isFinite {
            guard systemPowerW.isFinite else { return total }
            return max(systemPowerW, total)
        }
        return systemPowerW
    }

    /// True when `wholeMachineLoadW` had to use the hardware measurement as
    /// its lower bound (battery-side telemetry is below hardware power).
    static func isUsingHardwareFloor(systemPowerW: Double, hardware: HardwarePowerReading?) -> Bool {
        guard systemPowerW.isFinite, let total = hardware?.totalW, total.isFinite else { return false }
        return total > systemPowerW
    }

    /// Classifies Outside the Package & Other = Whole-Machine Load − Hardware
    /// Power using the battery-side telemetry before the hardware floor is
    /// applied. Root on: hardware total is the mixed-source total (root
    /// CPU + GPU + ANE + rootless DRAM + DCS + rootless-derived other package
    /// items). Root off: the CLPC package or Energy Model sum.
    ///
    /// A gap below `-outsidePackageToleranceW` means the two sources disagree
    /// beyond rounding and the battery-side telemetry is lagging: the row must
    /// show "—" instead of clamping the unknown remainder to a fake 0.0 W.
    /// Missing or non-finite inputs are `.unavailable` so the row stays hidden.
    static func outsidePackageState(systemPowerW: Double, hardware: HardwarePowerReading?) -> OutsidePackageState {
        guard systemPowerW.isFinite, let hardware, let total = hardware.totalW, total.isFinite else { return .unavailable }
        let gap = systemPowerW - total
        guard gap.isFinite else { return .unavailable }
        // Tiny epsilon so an exact -0.05 W boundary (which can land at
        // -0.05000000000000071 in binary floating point) stays within tolerance.
        if gap < -outsidePackageToleranceW - 1e-9 { return .telemetryLag }
        return .measured(max(0, gap))
    }

    /// Numeric accessor for callers that only need a measured figure. Returns
    /// nil for unavailable and lagging telemetry; the UI must use
    /// `outsidePackageState` so a lagging row can stay visible with "—".
    static func outsidePackageW(systemPowerW: Double, hardware: HardwarePowerReading?) -> Double? {
        if case .measured(let value) = outsidePackageState(systemPowerW: systemPowerW, hardware: hardware) {
            return value
        }
        return nil
    }

    /// AppleCLPC only: the package counter minus the five listed rails
    /// (CPU, GPU, ANE, DRAM, DCS). Shown as a derived "other package items"
    /// row when all five rails are present and the remainder is positive
    /// (> 0.05 W); nil otherwise, so no fake value is ever shown. Energy Model
    /// (no package counter) returns nil. A mixed-source root reading carries
    /// its already-derived remainder in `otherPackageW`, which is returned
    /// as-is (it is part of the root-mode hardware total).
    static func packageResidualW(_ hardware: HardwarePowerReading?) -> Double? {
        guard let hardware else { return nil }
        if let other = hardware.otherPackageW {
            return other.isFinite ? other : nil
        }
        guard hardware.source == .clpc,
              let package = hardware.packageW, package.isFinite else { return nil }
        var sum = 0.0
        for rail in [hardware.cpuW, hardware.gpuW, hardware.aneW, hardware.dramW, hardware.dcsW] {
            guard let rail, rail.isFinite else { return nil }
            sum += rail
        }
        let residual = package - sum
        guard residual.isFinite, residual > 0.05 else { return nil }
        return residual
    }
}
