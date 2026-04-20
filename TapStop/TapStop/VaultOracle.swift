// VaultOracle.swift
// TapStop - Core game scoring engine

import Foundation

// MARK: - Round scoring result

struct OracleVerdict {
    let baseScore:      Int
    let comboMult:      Double
    let diffMult:       Double
    let bonusScore:     Int        // machine-specific bonus
    let penalty:        Int        // combo stake penalty (positive = subtracted)
    let roundTotal:     Int
    let newComboCount:  Int
    let isFreeSpin:     Bool       // Dragon Treasure: 5% free respin
    let moonBlessingPts: Int       // Moon Phase bonus pts (0 if none)
    let fateWheelBoon:   FateWheelBoon?  // active boon (machine 6)
    let matchType:       MatchKind
}

enum MatchKind {
    case tripleMatch
    case pairMatch
    case noMatch
}

// MARK: - Vault oracle (stateless calculator)

struct VaultOracle {

    // MARK: Compute combo multiplier from thresholds

    static func brandComboMult(comboCount: Int, chamber: DrumChamber, boon: FateWheelBoon?) -> Double {
        var base = 1.0

        for threshold in chamber.comboThresholds.reversed() {
            if comboCount >= threshold.triggerCount {
                base = threshold.multiplier
                break
            }
        }

        // Machine 6 boon: extra +0.2 multiplier
        if boon == .extraComboMult { base += 0.2 }

        return base
    }

    // MARK: Compute base score from 3 glyphs

    static func brandBaseScore(
        glyphs: [GlyphToken],
        chamber: DrumChamber,
        boon: FateWheelBoon?
    ) -> (score: Int, matchKind: MatchKind) {
        guard glyphs.count == 3 else { return (0, .noMatch) }

        var bonusPerSymbol = 0
        if boon == .bonusSymbolValue { bonusPerSymbol = 2 }

        let g0 = glyphs[0], g1 = glyphs[1], g2 = glyphs[2]

        if g0 == g1 && g1 == g2 {
            // Triple match
            let val = g0.shardValue + bonusPerSymbol
            return (val * 10, .tripleMatch)
        } else if g0 == g1 || g1 == g2 || g0 == g2 {
            // Pair match — use the duplicated symbol's value
            var pairVal = 0
            if g0 == g1 { pairVal = g0.shardValue }
            else if g1 == g2 { pairVal = g1.shardValue }
            else { pairVal = g0.shardValue }
            pairVal += bonusPerSymbol
            return (pairVal * 2, .pairMatch)
        } else {
            return (0, .noMatch)
        }
    }

    // MARK: Full round score calculation

    static func tallyRound(
        glyphs: [GlyphToken],
        comboCount: Int,
        config: SpinConfig,
        chamber: DrumChamber,
        stoppedInSecs: TimeInterval
    ) -> OracleVerdict {

        let boon = config.fateWheelBoon
        let (baseScore, matchKind) = brandBaseScore(glyphs: glyphs, chamber: chamber, boon: boon)

        // Combo multiplier
        let comboMult = brandComboMult(comboCount: comboCount, chamber: chamber, boon: boon)

        // Difficulty multiplier
        var diffMult = config.difficulty.brandMultiplier
        if boon == .difficultyBoost {
            switch config.difficulty {
            case .gentle: diffMult = 1.2
            case .normal: diffMult = 1.5   // already 1.5 but boon keeps it cleaner
            case .fierce: diffMult = 2.0
            }
        }

        // Update combo count
        let newCombo: Int
        if baseScore > 0 {
            newCombo = comboCount + 1
        } else {
            newCombo = 0
        }

        // Machine-specific bonuses
        var bonusScore    = 0
        var isFreeSpin    = false
        var moonPts       = 0

        switch chamber.chamberKind {
        case .moonPhase:
            if Double.random(in: 0..<1) < 0.20 {
                moonPts = Int.random(in: 10...50)
                TrophySanctum.sharedSanctum.recordMoonBlessing()
            }
        case .dragonTreasure:
            if matchKind == .tripleMatch {
                bonusScore = Int(Double(glyphs[0].shardValue) * 0.5)
                TrophySanctum.sharedSanctum.recordDragonBonus(bonusScore)
                if Double.random(in: 0..<1) < 0.05 {
                    isFreeSpin = true
                }
            }
        default:
            break
        }

        // Fate boon: flat per-round bonus
        var perRoundFlat = 0
        if boon == .perRoundBonus && baseScore > 0 {
            perRoundFlat = Int(Double(baseScore) * 0.10)
        }

        // Combo stake penalty
        var penalty = 0
        if config.comboStakeMode && baseScore == 0 {
            penalty = 50
        }

        // Round total
        var roundTotal = Int((Double(baseScore) * comboMult * diffMult).rounded())
        roundTotal += bonusScore + moonPts + perRoundFlat - penalty
        roundTotal = max(0, roundTotal)

        // Fate boon: initial combo (handled externally, but reflected here)
        return OracleVerdict(
            baseScore:       baseScore,
            comboMult:       comboMult,
            diffMult:        diffMult,
            bonusScore:      bonusScore + moonPts + perRoundFlat,
            penalty:         penalty,
            roundTotal:      roundTotal,
            newComboCount:   newCombo,
            isFreeSpin:      isFreeSpin,
            moonBlessingPts: moonPts,
            fateWheelBoon:   boon,
            matchType:       matchKind
        )
    }

    // MARK: Compute session coin reward

    static func sessionCoins(from totalScore: Int) -> Int {
        max(1, totalScore / 50)
    }

    // MARK: Fate wheel spin

    static func brandFateSpin() -> FateWheelBoon {
        FateWheelBoon.allCases.randomElement()!
    }

    // MARK: Initial combo from fate boon

    static func initialComboCount(boon: FateWheelBoon?) -> Int {
        boon == .initialCombo ? 3 : 0
    }
}
