// GlyphToken.swift
// TapStop - Symbol definition for slot reels

import Foundation

// MARK: - Glyph identifier

enum GlyphKind: String, Codable, CaseIterable {
    // Classic Gem machine
    case gemRuby      = "symbol_gem_ruby"
    case gemSapphire  = "symbol_gem_sapphire"
    case gemDiamond   = "symbol_gem_diamond"
    case gemAmber     = "symbol_gem_amber"

    // Lucky Fruit machine
    case fruitCherry      = "symbol_fruit_cherry"
    case fruitLemon       = "symbol_fruit_lemon"
    case fruitOrange      = "symbol_fruit_orange"
    case fruitWatermelon  = "symbol_fruit_watermelon"

    // Golden Gear machine
    case gearCopper   = "symbol_gear_copper"
    case gearSilver   = "symbol_gear_silver"
    case gearGold     = "symbol_gear_gold"
    case gearObsidian = "symbol_gear_obsidian"

    var assetKey: String { rawValue }

    var displayLabel: String {
        switch self {
        case .gemRuby:         return "Ruby"
        case .gemSapphire:     return "Sapphire"
        case .gemDiamond:      return "Diamond"
        case .gemAmber:        return "Amber"
        case .fruitCherry:     return "Cherry"
        case .fruitLemon:      return "Lemon"
        case .fruitOrange:     return "Orange"
        case .fruitWatermelon: return "Watermelon"
        case .gearCopper:      return "Copper"
        case .gearSilver:      return "Silver"
        case .gearGold:        return "Gold"
        case .gearObsidian:    return "Obsidian"
        }
    }
}

// MARK: - Glyph token with value and spawn weight

struct GlyphToken: Equatable {
    let shardKind:   GlyphKind
    let shardValue:  Int       // base point value
    var spawnWeight: Double    // probability weight (relative)

    var assetKey: String { shardKind.assetKey }

    static func ==(lhs: GlyphToken, rhs: GlyphToken) -> Bool {
        lhs.shardKind == rhs.shardKind
    }
}
