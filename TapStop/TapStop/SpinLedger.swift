// SpinLedger.swift
// TapStop - Game session record (history entry)

import Foundation

// MARK: - Difficulty level

enum SpinDifficulty: Int, Codable, CaseIterable {
    case gentle  = 0
    case normal  = 1
    case fierce  = 2

    var displayName: String {
        switch self {
        case .gentle: return "Easy"
        case .normal: return "Normal"
        case .fierce: return "Hard"
        }
    }

    /// Reel flip interval in seconds (lower = faster)
    var flipInterval: TimeInterval {
        switch self {
        case .gentle: return 0.07
        case .normal: return 0.045
        case .fierce: return 0.028
        }
    }

    /// Score multiplier
    var brandMultiplier: Double {
        switch self {
        case .gentle: return 1.0
        case .normal: return 1.5
        case .fierce: return 2.0
        }
    }
}

// MARK: - Session configuration

struct SpinConfig {
    var roundCount:       Int           = 10    // 5 or 10
    var difficulty:       SpinDifficulty = .normal
    var comboStakeMode:   Bool          = false  // -50 on zero round
    var chamberKind:      ChamberKind   = .classicGem
    var fateWheelBoon:    FateWheelBoon? = nil   // machine 6 boon
}

// MARK: - Single round result

struct RoundRecord {
    let roundIndex:    Int
    let glyphs:        [GlyphToken]   // 3 stopped symbols
    let baseScore:     Int
    let comboAt:       Int            // combo count when scored
    let comboMult:     Double
    let diffMult:      Double
    let bonusScore:    Int            // machine special bonus
    let penalty:       Int            // combo stake penalty
    let roundTotal:    Int
    let stoppedInSecs: TimeInterval   // time from spin-start to last reel stop
}

// MARK: - Full session ledger

struct SpinLedger: Codable {
    let sessionDate:    Date
    let chamberKind:    ChamberKind
    let difficulty:     SpinDifficulty
    let roundCount:     Int
    let totalScore:     Int
    let maxCombo:       Int
    let earnedCoins:    Int

    static func from(
        date: Date = Date(),
        config: SpinConfig,
        totalScore: Int,
        maxCombo: Int
    ) -> SpinLedger {
        let coins = max(1, totalScore / 50)
        return SpinLedger(
            sessionDate:  date,
            chamberKind:  config.chamberKind,
            difficulty:   config.difficulty,
            roundCount:   config.roundCount,
            totalScore:   totalScore,
            maxCombo:     maxCombo,
            earnedCoins:  coins
        )
    }
}
