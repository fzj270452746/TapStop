// NuggetCoffer.swift
// TapStop - Gold coin economy

import Foundation

final class NuggetCoffer {

    static let sharedCoffer = NuggetCoffer()
    private let store = ReliquaryStore.sharedVault

    private init() {
        // Seed starter coins for new players
        if store.isFirstLaunch {
            store.nuggetBalance = 50
            store.isFirstLaunch = false
        }
    }

    var brandBalance: Int {
        store.nuggetBalance
    }

    /// Add coins (from rewards, achievements, etc.)
    func depositNuggets(_ amount: Int) {
        guard amount > 0 else { return }
        store.nuggetBalance += amount
        NotificationCenter.default.post(name: .nuggetBalanceChanged, object: nil)
    }

    /// Attempt to spend coins. Returns true if successful.
    @discardableResult
    func withdrawNuggets(_ amount: Int) -> Bool {
        guard store.nuggetBalance >= amount else { return false }
        store.nuggetBalance -= amount
        NotificationCenter.default.post(name: .nuggetBalanceChanged, object: nil)
        return true
    }

    /// Attempt to purchase a machine unlock.
    @discardableResult
    func purchaseChamber(_ kind: ChamberKind) -> Bool {
        let chamber = DrumChamber.chamber(for: kind)
        guard chamber.unlockCost > 0,
              !store.isChamberUnlocked(kind) else { return false }
        guard withdrawNuggets(chamber.unlockCost) else { return false }
        store.unlatchChamber(kind)
        NotificationCenter.default.post(name: .chamberUnlocked, object: kind)
        return true
    }

    func canAfford(_ amount: Int) -> Bool {
        store.nuggetBalance >= amount
    }
}

extension Notification.Name {
    static let nuggetBalanceChanged = Notification.Name("ts_nugget_changed")
    static let chamberUnlocked      = Notification.Name("ts_chamber_unlocked")
    static let trophyUnlocked       = Notification.Name("ts_trophy_unlocked")
}
