// TrophySanctum.swift
// TapStop - Achievement evaluation and unlock management

import Foundation

final class TrophySanctum {

    static let sharedSanctum = TrophySanctum()
    private let store = ReliquaryStore.sharedVault
    private let coffer = NuggetCoffer.sharedCoffer

    private init() {}

    // MARK: - Load full badge list (with persisted state)

    func loadBadges() -> [TrophyBadge] {
        return TrophyBadge.defaultCatalogue().map { badge in
            var b = badge
            b.isUnlatched = store.isTrophyUnlocked(b.trophyKind)
            b.progressNow = store.trophyProgress(for: b.trophyKind)
            return b
        }
    }

    // MARK: - Evaluate achievements after each session

    /// Call after a session ends. Returns newly-unlocked trophies (for toasts).
    @discardableResult
    func evaluateAfterSession(
        config: SpinConfig,
        rounds: [RoundRecord],
        sessionScore: Int,
        maxCombo: Int
    ) -> [TrophyBadge] {
        var newlyUnlocked: [TrophyBadge] = []

        // Update lifetime stats
        store.lifetimeTotalScore    += sessionScore
        store.lifetimeTotalSessions += 1

        let allBadges = loadBadges()

        for badge in allBadges {
            guard !badge.isUnlatched else { continue }
            if let unlocked = evaluate(badge: badge, config: config, rounds: rounds,
                                       sessionScore: sessionScore, maxCombo: maxCombo) {
                newlyUnlocked.append(unlocked)
            }
        }

        return newlyUnlocked
    }

    // MARK: - Single badge evaluation

    private func evaluate(
        badge: TrophyBadge,
        config: SpinConfig,
        rounds: [RoundRecord],
        sessionScore: Int,
        maxCombo: Int
    ) -> TrophyBadge? {

        let kind = badge.trophyKind
        var newProgress = store.trophyProgress(for: kind)
        var shouldUnlock = false

        switch kind {

        case .firstBlood:
            newProgress = 1; shouldUnlock = true

        case .warmUp:
            newProgress = Double(store.lifetimeTotalScore)
            shouldUnlock = store.lifetimeTotalScore >= 1000

        case .comboNovice:
            newProgress = max(newProgress, Double(maxCombo))
            shouldUnlock = maxCombo >= 5

        case .comboAdept:
            newProgress = max(newProgress, Double(maxCombo))
            shouldUnlock = maxCombo >= 15

        case .comboMaestro:
            newProgress = max(newProgress, Double(maxCombo))
            shouldUnlock = maxCombo >= 30

        case .gemEnthusiast:
            if config.chamberKind == .classicGem {
                newProgress = max(newProgress, Double(sessionScore))
                shouldUnlock = sessionScore >= 200
            }

        case .fruitFiesta:
            if config.chamberKind == .luckyFruit {
                newProgress = max(newProgress, Double(sessionScore))
                shouldUnlock = sessionScore >= 250
            }

        case .gearSoul:
            if config.chamberKind == .goldenGear {
                newProgress = max(newProgress, Double(sessionScore))
                shouldUnlock = sessionScore >= 300
            }

        case .moonHarbinger:
            newProgress = Double(store.moonBlessingCount)
            shouldUnlock = store.moonBlessingCount >= 10

        case .dragonCompanion:
            newProgress = Double(store.dragonBonusTotalScore)
            shouldUnlock = store.dragonBonusTotalScore >= 500

        case .fateSeeker:
            newProgress = Double(store.fateWheelUseCount)
            shouldUnlock = store.fateWheelUseCount >= 5

        case .collector:
            let unlocked = ChamberKind.allCases.filter { store.isChamberUnlocked($0) }.count
            newProgress = Double(unlocked - 3) // free 3 don't count
            shouldUnlock = unlocked >= 6

        case .boldChallenger:
            let isHard10 = config.difficulty == .fierce && config.roundCount == 10
            let noZero   = rounds.allSatisfy { $0.roundTotal > 0 }
            shouldUnlock = isHard10 && noZero && rounds.count == 10
            if shouldUnlock { newProgress = 1 }

        case .pristineTen:
            let noZero   = rounds.allSatisfy { $0.roundTotal > 0 }
            shouldUnlock = config.roundCount == 10 && noZero && rounds.count == 10
            if shouldUnlock { newProgress = 1 }

        case .millionaire:
            newProgress = Double(store.lifetimeTotalScore)
            shouldUnlock = store.lifetimeTotalScore >= 100_000

        case .diligentPlayer:
            newProgress = Double(store.lifetimeTotalSessions)
            shouldUnlock = store.lifetimeTotalSessions >= 50

        case .swiftHand:
            let hasSwift = rounds.contains { $0.stoppedInSecs < 0.5 }
            shouldUnlock = hasSwift
            if hasSwift { newProgress = 1 }

        case .precisionMaestro:
            // check if any 5 consecutive rounds all had triple match
            shouldUnlock = checkConsecutiveTriples(rounds: rounds, required: 5)
            if shouldUnlock { newProgress = 5 }
        }

        // Persist progress
        store.setTrophyProgress(newProgress, for: kind)

        if shouldUnlock {
            store.unlatchTrophy(kind)
            coffer.depositNuggets(badge.coinReward)
            var unlocked = badge
            unlocked.isUnlatched = true
            unlocked.progressNow = newProgress
            NotificationCenter.default.post(
                name: .trophyUnlocked,
                object: unlocked.trophyKind.rawValue
            )
            return unlocked
        }
        return nil
    }

    private func checkConsecutiveTriples(rounds: [RoundRecord], required: Int) -> Bool {
        var streak = 0
        for round in rounds {
            let glyphs = round.glyphs
            if glyphs.count == 3 && glyphs[0] == glyphs[1] && glyphs[1] == glyphs[2] {
                streak += 1
                if streak >= required { return true }
            } else {
                streak = 0
            }
        }
        return false
    }

    // MARK: - Mid-session per-round evaluation (for in-game toasts)

    /// Evaluates achievements that can unlock mid-game (combo, swift hand, store counters).
    /// Safe to call every round — won't double-deposit because `isUnlatched` guards the path.
    @discardableResult
    func evaluateRoundAchievements(
        config: SpinConfig,
        round: RoundRecord,
        maxComboSoFar: Int
    ) -> [TrophyBadge] {
        var newlyUnlocked: [TrophyBadge] = []
        let allBadges = loadBadges()

        for badge in allBadges {
            guard !badge.isUnlatched else { continue }

            let kind = badge.trophyKind
            var newProgress = store.trophyProgress(for: kind)
            var shouldUnlock = false

            switch kind {
            case .comboNovice:
                newProgress = max(newProgress, Double(maxComboSoFar))
                shouldUnlock = maxComboSoFar >= 5

            case .comboAdept:
                newProgress = max(newProgress, Double(maxComboSoFar))
                shouldUnlock = maxComboSoFar >= 15

            case .comboMaestro:
                newProgress = max(newProgress, Double(maxComboSoFar))
                shouldUnlock = maxComboSoFar >= 30

            case .swiftHand:
                let isSwift = round.stoppedInSecs < 0.5
                shouldUnlock = isSwift
                if isSwift { newProgress = 1 }

            case .moonHarbinger:
                newProgress = Double(store.moonBlessingCount)
                shouldUnlock = store.moonBlessingCount >= 10

            case .dragonCompanion:
                newProgress = Double(store.dragonBonusTotalScore)
                shouldUnlock = store.dragonBonusTotalScore >= 500

            case .fateSeeker:
                newProgress = Double(store.fateWheelUseCount)
                shouldUnlock = store.fateWheelUseCount >= 5

            default:
                continue   // session-end achievements, skip here
            }

            store.setTrophyProgress(newProgress, for: kind)

            if shouldUnlock {
                store.unlatchTrophy(kind)
                coffer.depositNuggets(badge.coinReward)
                var unlocked = badge
                unlocked.isUnlatched = true
                unlocked.progressNow = newProgress
                newlyUnlocked.append(unlocked)
            }
        }

        return newlyUnlocked
    }

    // MARK: - Notify moon blessing increment

    func recordMoonBlessing() {
        store.moonBlessingCount += 1
    }

    func recordDragonBonus(_ pts: Int) {
        store.dragonBonusTotalScore += pts
    }

    func recordFateWheelUse() {
        store.fateWheelUseCount += 1
    }
}
