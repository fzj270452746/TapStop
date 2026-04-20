// ReliquaryStore.swift
// TapStop - UserDefaults persistence layer

import Foundation

// MARK: - Storage keys (namespaced to avoid collision)

private enum ReliquaryKey {
    static let nuggetBalance   = "ts_nugget_balance"
    static let totalScore      = "ts_total_score"
    static let totalSessions   = "ts_total_sessions"
    static let unlockedMachines = "ts_unlocked_machines"
    static let trophyProgress  = "ts_trophy_progress"    // [String: Double]
    static let trophyUnlocked  = "ts_trophy_unlocked"    // [String: Bool]
    static let sessionHistory  = "ts_session_history"    // [Data] (encoded SpinLedger)
    static let moonBlessCount  = "ts_moon_bless_count"
    static let dragonBonusTotal = "ts_dragon_bonus_total"
    static let fateWheelUseCount = "ts_fate_wheel_uses"
    static let isFirstLaunch   = "ts_is_first_launch"
}

// MARK: - Reliquary store (singleton)

final class ReliquaryStore {

    static let sharedVault = ReliquaryStore()
    private let defaults = UserDefaults.standard

    private init() {}

    // MARK: First launch

    var isFirstLaunch: Bool {
        get { !defaults.bool(forKey: ReliquaryKey.isFirstLaunch) }
        set { defaults.set(!newValue, forKey: ReliquaryKey.isFirstLaunch) }
    }

    // MARK: Nugget balance (gold coins)

    var nuggetBalance: Int {
        get { defaults.integer(forKey: ReliquaryKey.nuggetBalance) }
        set { defaults.set(max(0, newValue), forKey: ReliquaryKey.nuggetBalance) }
    }

    // MARK: Cumulative stats

    var lifetimeTotalScore: Int {
        get { defaults.integer(forKey: ReliquaryKey.totalScore) }
        set { defaults.set(newValue, forKey: ReliquaryKey.totalScore) }
    }

    var lifetimeTotalSessions: Int {
        get { defaults.integer(forKey: ReliquaryKey.totalSessions) }
        set { defaults.set(newValue, forKey: ReliquaryKey.totalSessions) }
    }

    // MARK: Machine unlock state

    var unlockedMachineInts: [Int] {
        get { defaults.array(forKey: ReliquaryKey.unlockedMachines) as? [Int] ?? [1, 2, 3] }
        set { defaults.set(newValue, forKey: ReliquaryKey.unlockedMachines) }
    }

    func isChamberUnlocked(_ kind: ChamberKind) -> Bool {
        unlockedMachineInts.contains(kind.rawValue)
    }

    func unlatchChamber(_ kind: ChamberKind) {
        var list = unlockedMachineInts
        if !list.contains(kind.rawValue) {
            list.append(kind.rawValue)
            unlockedMachineInts = list
        }
    }

    // MARK: Trophy progress & unlock

    private func trophyProgressDict() -> [String: Double] {
        defaults.dictionary(forKey: ReliquaryKey.trophyProgress) as? [String: Double] ?? [:]
    }

    private func trophyUnlockedDict() -> [String: Bool] {
        defaults.dictionary(forKey: ReliquaryKey.trophyUnlocked) as? [String: Bool] ?? [:]
    }

    func trophyProgress(for kind: TrophyKind) -> Double {
        trophyProgressDict()[String(kind.rawValue)] ?? 0
    }

    func setTrophyProgress(_ value: Double, for kind: TrophyKind) {
        var dict = trophyProgressDict()
        dict[String(kind.rawValue)] = value
        defaults.set(dict, forKey: ReliquaryKey.trophyProgress)
    }

    func isTrophyUnlocked(_ kind: TrophyKind) -> Bool {
        trophyUnlockedDict()[String(kind.rawValue)] ?? false
    }

    func unlatchTrophy(_ kind: TrophyKind) {
        var dict = trophyUnlockedDict()
        dict[String(kind.rawValue)] = true
        defaults.set(dict, forKey: ReliquaryKey.trophyUnlocked)
    }

    // MARK: Machine-specific counters

    var moonBlessingCount: Int {
        get { defaults.integer(forKey: ReliquaryKey.moonBlessCount) }
        set { defaults.set(newValue, forKey: ReliquaryKey.moonBlessCount) }
    }

    var dragonBonusTotalScore: Int {
        get { defaults.integer(forKey: ReliquaryKey.dragonBonusTotal) }
        set { defaults.set(newValue, forKey: ReliquaryKey.dragonBonusTotal) }
    }

    var fateWheelUseCount: Int {
        get { defaults.integer(forKey: ReliquaryKey.fateWheelUseCount) }
        set { defaults.set(newValue, forKey: ReliquaryKey.fateWheelUseCount) }
    }

    // MARK: Session history (last 10)

    func loadSessionHistory() -> [SpinLedger] {
        guard let dataArray = defaults.array(forKey: ReliquaryKey.sessionHistory) as? [Data] else {
            return []
        }
        return dataArray.compactMap { try? JSONDecoder().decode(SpinLedger.self, from: $0) }
    }

    func appendSessionLedger(_ ledger: SpinLedger) {
        var history = loadSessionHistory()
        history.insert(ledger, at: 0)
        if history.count > 10 { history = Array(history.prefix(10)) }
        let dataArray = history.compactMap { try? JSONEncoder().encode($0) }
        defaults.set(dataArray, forKey: ReliquaryKey.sessionHistory)
    }

    // MARK: Full reset (debug / settings)

    func brandReset() {
        let domain = Bundle.main.bundleIdentifier ?? "TapStop"
        defaults.removePersistentDomain(forName: domain)
        defaults.synchronize()
    }
}
