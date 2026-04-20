// DrumChamber.swift
// TapStop - Slot machine definitions (6 machines)

import Foundation

// MARK: - Machine identifier

enum ChamberKind: Int, Codable, CaseIterable {
    case classicGem      = 1
    case luckyFruit      = 2
    case goldenGear      = 3
    case moonPhase       = 4
    case dragonTreasure  = 5
    case wheelOfFate     = 6
}

// MARK: - Combo threshold entry

struct ComboThreshold {
    let triggerCount: Int
    let multiplier:   Double
}

// MARK: - Fate wheel bonus (machine 6)

enum FateWheelBoon: String, CaseIterable {
    case extraComboMult   = "Combo ×+0.2"
    case initialCombo     = "+3 Initial Combo"
    case bonusSymbolValue = "+2 All Symbols"
    case perRoundBonus    = "+10% Per Round"
    case difficultyBoost  = "Difficulty Bonus Up"
}

// MARK: - Machine model

struct DrumChamber {
    let chamberKind:     ChamberKind
    let displayName:     String
    let flavorText:      String       // short special rule description
    let glyphRoster:     [GlyphToken]
    let unlockCost:      Int          // 0 = free
    let comboThresholds: [ComboThreshold]
    let assetKey:        String       // image name in Assets

    // MARK: Weighted random glyph selection

    func brandRandomGlyph() -> GlyphToken {
        let totalWeight = glyphRoster.reduce(0) { $0 + $1.spawnWeight }
        var roll = Double.random(in: 0..<totalWeight)
        for token in glyphRoster {
            roll -= token.spawnWeight
            if roll <= 0 { return token }
        }
        return glyphRoster.last!
    }

    // MARK: Static catalogue

    static let catalogue: [DrumChamber] = [
        classicGemChamber(),
        luckyFruitChamber(),
        goldenGearChamber(),
        moonPhaseChamber(),
        dragonTreasureChamber(),
        wheelOfFateChamber()
    ]

    static func chamber(for kind: ChamberKind) -> DrumChamber {
        catalogue.first { $0.chamberKind == kind }!
    }
}

// MARK: - Factory methods

private func standardComboThresholds() -> [ComboThreshold] {
    [
        ComboThreshold(triggerCount: 3,  multiplier: 1.5),
        ComboThreshold(triggerCount: 5,  multiplier: 2.0),
        ComboThreshold(triggerCount: 10, multiplier: 3.0)
    ]
}

private func classicGemChamber() -> DrumChamber {
    DrumChamber(
        chamberKind: .classicGem,
        displayName: "Classic Gem",
        flavorText: "Standard play — pure skill, no tricks.",
        glyphRoster: [
            GlyphToken(shardKind: .gemRuby,     shardValue: 10, spawnWeight: 30),
            GlyphToken(shardKind: .gemSapphire,  shardValue: 8,  spawnWeight: 25),
            GlyphToken(shardKind: .gemDiamond,   shardValue: 20, spawnWeight: 15),
            GlyphToken(shardKind: .gemAmber,     shardValue: 5,  spawnWeight: 30)
        ],
        unlockCost: 0,
        comboThresholds: standardComboThresholds(),
        assetKey: "machine_01_classic_gem"
    )
}

private func luckyFruitChamber() -> DrumChamber {
    DrumChamber(
        chamberKind: .luckyFruit,
        displayName: "Lucky Fruit",
        flavorText: "Lower combo gates — score combos faster!",
        glyphRoster: [
            GlyphToken(shardKind: .fruitCherry,      shardValue: 4,  spawnWeight: 25),
            GlyphToken(shardKind: .fruitLemon,       shardValue: 6,  spawnWeight: 25),
            GlyphToken(shardKind: .fruitOrange,      shardValue: 8,  spawnWeight: 25),
            GlyphToken(shardKind: .fruitWatermelon,  shardValue: 12, spawnWeight: 25)
        ],
        unlockCost: 0,
        comboThresholds: [
            ComboThreshold(triggerCount: 2, multiplier: 1.5),
            ComboThreshold(triggerCount: 4, multiplier: 2.0),
            ComboThreshold(triggerCount: 8, multiplier: 2.5)
        ],
        assetKey: "machine_02_lucky_fruit"
    )
}

private func goldenGearChamber() -> DrumChamber {
    DrumChamber(
        chamberKind: .goldenGear,
        displayName: "Golden Gear",
        flavorText: "High volatility: rare symbols appear more often.",
        glyphRoster: [
            GlyphToken(shardKind: .gearCopper,   shardValue: 3,  spawnWeight: 20), // -20%
            GlyphToken(shardKind: .gearSilver,   shardValue: 7,  spawnWeight: 30),
            GlyphToken(shardKind: .gearGold,     shardValue: 15, spawnWeight: 25), // +10%
            GlyphToken(shardKind: .gearObsidian, shardValue: 25, spawnWeight: 25)  // +10%
        ],
        unlockCost: 0,
        comboThresholds: standardComboThresholds(),
        assetKey: "machine_03_golden_gear"
    )
}

private func moonPhaseChamber() -> DrumChamber {
    DrumChamber(
        chamberKind: .moonPhase,
        displayName: "Moon Phase",
        flavorText: "20% chance of Moonlight Blessing (+10~50 pts) each round.",
        glyphRoster: [
            GlyphToken(shardKind: .gemRuby,    shardValue: 10, spawnWeight: 30),
            GlyphToken(shardKind: .gemSapphire, shardValue: 8,  spawnWeight: 25),
            GlyphToken(shardKind: .gemDiamond,  shardValue: 20, spawnWeight: 15),
            GlyphToken(shardKind: .gemAmber,    shardValue: 5,  spawnWeight: 30)
        ],
        unlockCost: 100,
        comboThresholds: standardComboThresholds(),
        assetKey: "machine_04_moon_phase"
    )
}

private func dragonTreasureChamber() -> DrumChamber {
    DrumChamber(
        chamberKind: .dragonTreasure,
        displayName: "Dragon Treasure",
        flavorText: "Triple match: +50% bonus. 5% chance of a free re-spin!",
        glyphRoster: [
            GlyphToken(shardKind: .gemRuby,    shardValue: 10, spawnWeight: 30),
            GlyphToken(shardKind: .gemSapphire, shardValue: 8,  spawnWeight: 25),
            GlyphToken(shardKind: .gemDiamond,  shardValue: 20, spawnWeight: 15),
            GlyphToken(shardKind: .gemAmber,    shardValue: 5,  spawnWeight: 30)
        ],
        unlockCost: 500,
        comboThresholds: standardComboThresholds(),
        assetKey: "machine_05_dragon_treasure"
    )
}

private func wheelOfFateChamber() -> DrumChamber {
    DrumChamber(
        chamberKind: .wheelOfFate,
        displayName: "Wheel of Fate",
        flavorText: "Spin the fate wheel before each session — always a positive boon!",
        glyphRoster: [
            GlyphToken(shardKind: .gemRuby,    shardValue: 10, spawnWeight: 30),
            GlyphToken(shardKind: .gemSapphire, shardValue: 8,  spawnWeight: 25),
            GlyphToken(shardKind: .gemDiamond,  shardValue: 20, spawnWeight: 15),
            GlyphToken(shardKind: .gemAmber,    shardValue: 5,  spawnWeight: 30)
        ],
        unlockCost: 2000,
        comboThresholds: standardComboThresholds(),
        assetKey: "machine_06_wheel_of_fate"
    )
}
