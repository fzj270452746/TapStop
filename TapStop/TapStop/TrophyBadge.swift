// TrophyBadge.swift
// TapStop - Achievement definitions (18 total)

import Foundation

// MARK: - Achievement identifier

enum TrophyKind: Int, Codable, CaseIterable {
    case firstBlood        = 1
    case warmUp            = 2
    case comboNovice       = 3
    case comboAdept        = 4
    case comboMaestro      = 5
    case gemEnthusiast     = 6
    case fruitFiesta       = 7
    case gearSoul          = 8
    case moonHarbinger     = 9
    case dragonCompanion   = 10
    case fateSeeker        = 11
    case collector         = 12
    case boldChallenger    = 13
    case pristineTen       = 14
    case millionaire       = 15
    case diligentPlayer    = 16
    case swiftHand         = 17
    case precisionMaestro  = 18
}

// MARK: - Trophy badge model

struct TrophyBadge {
    let trophyKind:    TrophyKind
    let brandTitle:    String
    let brandDesc:     String
    let coinReward:    Int
    var isUnlatched:   Bool      // true when unlocked
    var progressNow:   Double    // current progress value (for cumulative goals)
    let progressGoal:  Double    // target value

    var progressFraction: Double {
        guard progressGoal > 0 else { return isUnlatched ? 1.0 : 0.0 }
        return min(1.0, progressNow / progressGoal)
    }

    var progressText: String {
        if isUnlatched { return "Completed!" }
        if progressGoal > 1 {
            return "\(Int(progressNow)) / \(Int(progressGoal))"
        }
        return ""
    }
}

// MARK: - Badge catalogue

extension TrophyBadge {

    static func defaultCatalogue() -> [TrophyBadge] {
        return TrophyKind.allCases.map { kind in
            switch kind {
            case .firstBlood:
                return TrophyBadge(trophyKind: kind, brandTitle: "First Strike",
                    brandDesc: "Complete your first game session.",
                    coinReward: 10, isUnlatched: false, progressNow: 0, progressGoal: 1)
            case .warmUp:
                return TrophyBadge(trophyKind: kind, brandTitle: "Warm Up",
                    brandDesc: "Reach a cumulative total score of 1,000.",
                    coinReward: 20, isUnlatched: false, progressNow: 0, progressGoal: 1000)
            case .comboNovice:
                return TrophyBadge(trophyKind: kind, brandTitle: "Combo Novice",
                    brandDesc: "Achieve a 5-combo in a single session.",
                    coinReward: 15, isUnlatched: false, progressNow: 0, progressGoal: 5)
            case .comboAdept:
                return TrophyBadge(trophyKind: kind, brandTitle: "Combo Adept",
                    brandDesc: "Achieve a 15-combo in a single session.",
                    coinReward: 30, isUnlatched: false, progressNow: 0, progressGoal: 15)
            case .comboMaestro:
                return TrophyBadge(trophyKind: kind, brandTitle: "Combo Maestro",
                    brandDesc: "Achieve a 30-combo in a single session.",
                    coinReward: 50, isUnlatched: false, progressNow: 0, progressGoal: 30)
            case .gemEnthusiast:
                return TrophyBadge(trophyKind: kind, brandTitle: "Gem Enthusiast",
                    brandDesc: "Score ≥ 200 pts on Classic Gem machine.",
                    coinReward: 25, isUnlatched: false, progressNow: 0, progressGoal: 200)
            case .fruitFiesta:
                return TrophyBadge(trophyKind: kind, brandTitle: "Fruit Fiesta",
                    brandDesc: "Score ≥ 250 pts on Lucky Fruit machine.",
                    coinReward: 25, isUnlatched: false, progressNow: 0, progressGoal: 250)
            case .gearSoul:
                return TrophyBadge(trophyKind: kind, brandTitle: "Gear Soul",
                    brandDesc: "Score ≥ 300 pts on Golden Gear machine.",
                    coinReward: 25, isUnlatched: false, progressNow: 0, progressGoal: 300)
            case .moonHarbinger:
                return TrophyBadge(trophyKind: kind, brandTitle: "Moon Harbinger",
                    brandDesc: "Trigger Moonlight Blessing 10 times on Moon Phase.",
                    coinReward: 40, isUnlatched: false, progressNow: 0, progressGoal: 10)
            case .dragonCompanion:
                return TrophyBadge(trophyKind: kind, brandTitle: "Dragon Companion",
                    brandDesc: "Earn 500 pts from Dragon bonus on Dragon Treasure.",
                    coinReward: 60, isUnlatched: false, progressNow: 0, progressGoal: 500)
            case .fateSeeker:
                return TrophyBadge(trophyKind: kind, brandTitle: "Fate Seeker",
                    brandDesc: "Use the Fate Wheel 5 times on Wheel of Fate.",
                    coinReward: 80, isUnlatched: false, progressNow: 0, progressGoal: 5)
            case .collector:
                return TrophyBadge(trophyKind: kind, brandTitle: "Collector",
                    brandDesc: "Unlock all 6 machines.",
                    coinReward: 100, isUnlatched: false, progressNow: 0, progressGoal: 3)
            case .boldChallenger:
                return TrophyBadge(trophyKind: kind, brandTitle: "Bold Challenger",
                    brandDesc: "Complete a 10-round Hard session without a zero round.",
                    coinReward: 50, isUnlatched: false, progressNow: 0, progressGoal: 1)
            case .pristineTen:
                return TrophyBadge(trophyKind: kind, brandTitle: "Pristine Ten",
                    brandDesc: "Complete any 10-round session scoring every round.",
                    coinReward: 50, isUnlatched: false, progressNow: 0, progressGoal: 1)
            case .millionaire:
                return TrophyBadge(trophyKind: kind, brandTitle: "Millionaire",
                    brandDesc: "Reach a cumulative total score of 100,000.",
                    coinReward: 200, isUnlatched: false, progressNow: 0, progressGoal: 100000)
            case .diligentPlayer:
                return TrophyBadge(trophyKind: kind, brandTitle: "Diligent Player",
                    brandDesc: "Complete 50 full game sessions.",
                    coinReward: 100, isUnlatched: false, progressNow: 0, progressGoal: 50)
            case .swiftHand:
                return TrophyBadge(trophyKind: kind, brandTitle: "Swift Hand",
                    brandDesc: "Stop all 3 reels within 0.5 seconds in any round.",
                    coinReward: 30, isUnlatched: false, progressNow: 0, progressGoal: 1)
            case .precisionMaestro:
                return TrophyBadge(trophyKind: kind, brandTitle: "Precision Maestro",
                    brandDesc: "Land triple-match 5 rounds in a row in a session.",
                    coinReward: 75, isUnlatched: false, progressNow: 0, progressGoal: 5)
            }
        }
    }
}
