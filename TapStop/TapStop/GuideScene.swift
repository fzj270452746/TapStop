// GuideScene.swift
// TapStop - Gameplay guide: how to play, machines, difficulty, scoring

import SpriteKit
import UIKit

// MARK: - Data model

private struct GuideRow {
    let icon:  String
    let title: String
    let desc:  String
}

private struct GuideSection {
    let title: String
    let rows:  [GuideRow]

    static func allSections() -> [GuideSection] {
        [
            GuideSection(title: "How to Play", rows: [
                GuideRow(icon: "🎰",
                         title: "Main Slot — Spin & Stop",
                         desc: "Tap SPIN to start all 3 reels. Then tap each reel (or the stop button) one at a time to stop them in order and lock in the result."),
                GuideRow(icon: "🎯",
                         title: "Main Slot — Match Symbols",
                         desc: "Land 3 identical symbols for a Triple Match, or any 2 matching for a Pair Match. All different = no score."),
                GuideRow(icon: "🔥",
                         title: "Main Slot — Build Combos",
                         desc: "Each scoring round adds 1 to your combo counter. Hit combo thresholds to unlock multipliers that stack on top of your base score."),
                GuideRow(icon: "⚔️",
                         title: "Main Slot — Combo Stake (optional)",
                         desc: "Enable Stake mode before starting. If you score 0 in a round, −50 pts are deducted. High risk, high pressure!"),
                GuideRow(icon: "🔗",
                         title: "Mini — Chain Tap (30s)",
                         desc: "Tap bubbles of the same family (💎 Gems / 🍇 Fruits / ⚙️ Gears) in a row to build a chain. Longer chains unlock ×1.5 → ×4.0 multipliers. Switching families or tapping empty space resets the chain!"),
                GuideRow(icon: "🃏",
                         title: "Mini — Symbol Poker (5 rounds)",
                         desc: "Draw 5 symbol cards, tap any to HOLD, then DRAW to swap the rest (up to 3 swaps). Score by poker hand: Five of a Kind, Four of a Kind, Full House, Flush, Three of a Kind, Two Pair, Pair. Check the Payouts button for values."),
                GuideRow(icon: "⛏️",
                         title: "Mini — Symbol Dig (28s)",
                         desc: "A 5×4 grid of covered tiles. Tap to reveal — high-value symbols earn points, but low-value rubble (≤5 pts) costs you −0.8s on the timer. Reveal everything or survive until time runs out.")
            ]),

            GuideSection(title: "Scoring", rows: [
                GuideRow(icon: "🌟",
                         title: "Triple Match",
                         desc: "All 3 reels show the same symbol. Score = symbol value × 10 pts, then multiplied by your combo and difficulty bonuses."),
                GuideRow(icon: "⚡",
                         title: "Pair Match",
                         desc: "Any 2 reels match. Score = matched symbol value × 2 pts, then multiplied by combo and difficulty."),
                GuideRow(icon: "❌",
                         title: "No Match",
                         desc: "All symbols different. Earns 0 pts and resets your combo streak to 0. Avoid in Stake mode!")
            ]),

            GuideSection(title: "Difficulty", rows: [
                GuideRow(icon: "🟢",
                         title: "Easy",
                         desc: "Reels flip slowly (0.07s per step) — easy to time your taps. Score multiplier: ×1.0."),
                GuideRow(icon: "🟡",
                         title: "Normal",
                         desc: "Medium reel speed (0.045s per step). Balanced challenge. Score multiplier: ×1.5."),
                GuideRow(icon: "🔴",
                         title: "Hard",
                         desc: "Reels spin fast (0.028s per step) — sharp reflexes required. Score multiplier: ×2.0. Best for high scores!")
            ]),

            GuideSection(title: "Combo System", rows: [
                GuideRow(icon: "📈",
                         title: "How Combos Work",
                         desc: "Score any round → combo +1. Miss (no match) → combo resets to 0. Combos unlock score multipliers at certain thresholds."),
                GuideRow(icon: "✨",
                         title: "Standard Gates (most machines)",
                         desc: "Combo 3+: ×1.5  •  Combo 5+: ×2.0  •  Combo 10+: ×3.0"),
                GuideRow(icon: "🍒",
                         title: "Lucky Fruit Gates (lower!)",
                         desc: "Combo 2+: ×1.5  •  Combo 4+: ×2.0  •  Combo 8+: ×2.5. Reach multipliers much faster on this machine.")
            ]),

            GuideSection(title: "The 6 Machines", rows: [
                GuideRow(icon: "💎",
                         title: "Classic Gem  (Free)",
                         desc: "Gem symbols: Ruby (10), Sapphire (8), Diamond (20), Amber (5). Standard play — pure skill, no special rules. Combo gates: ×1.5 / ×2.0 / ×3.0 at combo 3/5/10."),
                GuideRow(icon: "🍒",
                         title: "Lucky Fruit  (Free)",
                         desc: "Fruit symbols: Cherry (4), Lemon (6), Orange (8), Watermelon (12). Combo gates are lowered — ×1.5 / ×2.0 / ×2.5 at combo 2/4/8. Reach multipliers faster!"),
                GuideRow(icon: "⚙️",
                         title: "Golden Gear  (Free)",
                         desc: "Gear symbols: Copper (3), Silver (7), Gold (15), Obsidian (25). High volatility: high-value symbols appear more often (Gold & Obsidian each at 25% weight). Big swings!"),
                GuideRow(icon: "🌙",
                         title: "Moon Phase  (🪙 100)",
                         desc: "Each round has a 20% chance to trigger a Moonlight Blessing, awarding +10 to +50 bonus pts on top of your normal score. Great for consistent bonus income."),
                GuideRow(icon: "🐉",
                         title: "Dragon Treasure  (🪙 500)",
                         desc: "On a Triple Match, earn an extra +50% of the symbol value as bonus. Plus a 5% chance to get a free re-spin after any Triple — keep the streak alive!"),
                GuideRow(icon: "✦",
                         title: "Wheel of Fate  (🪙 2000)",
                         desc: "Before each session, spin the Fate Wheel to receive one of 5 positive boons that buff your entire run. See 'Fate Wheel Boons' below for details.")
            ]),

            GuideSection(title: "Fate Wheel Boons  (Machine 6)", rows: [
                GuideRow(icon: "🎲",
                         title: "Combo ×+0.2",
                         desc: "All combo multiplier tiers are increased by +0.2. e.g. ×1.5 becomes ×1.7, ×3.0 becomes ×3.2."),
                GuideRow(icon: "⚡",
                         title: "+3 Initial Combo",
                         desc: "Start the session already at combo count 3 — immediately near the first multiplier threshold!"),
                GuideRow(icon: "💰",
                         title: "+2 All Symbols",
                         desc: "Every symbol on the reels is worth 2 extra base points. Boosts both Triple and Pair match scores."),
                GuideRow(icon: "📊",
                         title: "+10% Per Round",
                         desc: "Each round where you score > 0 adds an extra 10% flat bonus on top of your base score (before multipliers)."),
                GuideRow(icon: "🚀",
                         title: "Difficulty Bonus Up",
                         desc: "Score multipliers are boosted by difficulty: Easy ×1.2, Normal ×1.5 → ×1.5 (standard kept), Hard ×2.0 → ×2.0. Best value on Hard mode.")
            ])
        ]
    }
}

// MARK: - GuideScene

private let kGuideCellID = "GuideCell"

final class GuideScene: SKScene, UITableViewDataSource, UITableViewDelegate {

    private let sections = GuideSection.allSections()
    private var tableView: UITableView?

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        buildBackground()
        buildHeader(in: view)
        buildTable(in: view)
    }

    override func willMove(from view: SKView) {
        tableView?.removeFromSuperview()
        tableView = nil
    }

    // MARK: - Background

    private func buildBackground() {
        let bgTex = GleamTextureForge.conjureGradient(
            colors: [
                UIColor(hexString: "#0B1740"),
                UIColor(hexString: "#2E0D5E"),
                UIColor(hexString: "#120720")
            ],
            size: size
        )
        let bg = SKSpriteNode(texture: bgTex, size: size)
        bg.position  = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -10
        addChild(bg)
    }

    // MARK: - Header (SpriteKit — title + back button)

    private func buildHeader(in skView: SKView) {
        let safeTop = skView.safeAreaInsets.top

        // Back button
        let btn = MarqueeButton(
            title: "← Back",
            size: CGSize(width: VaultLayout.brandPt(90), height: VaultLayout.brandPt(38)),
            style: .ghostOutline
        )
        btn.position = CGPoint(x: VaultLayout.brandPt(60),
                               y: size.height - safeTop - VaultLayout.brandPt(30))
        btn.onTap = { [weak self] in self?.goBack() }
        addChild(btn)

        // Title
        let lbl = SKLabelNode.brandLabel(text: "📖  How to Play", fontSize: 20, weight: .bold)
        lbl.position = CGPoint(x: size.width / 2,
                               y: size.height - safeTop - VaultLayout.brandPt(70))
        addChild(lbl)
    }

    private func goBack() {
        view?.presentScene(GleamMenuScene(size: size),
                           transition: SKTransition.push(with: .down, duration: 0.3))
    }

    // MARK: - UITableView

    private func buildTable(in skView: SKView) {
        let safeTop = skView.safeAreaInsets.top
        let safeBot = skView.safeAreaInsets.bottom
        let scale   = VaultLayout.brandScale

        let tableTop = safeTop + 90 * scale
        let tableBot = skView.bounds.height - safeBot - 8
        let tableH   = max(tableBot - tableTop, 100)
        let hPad     = 12 * scale

        let frame = CGRect(x: hPad, y: tableTop,
                           width: skView.bounds.width - hPad * 2, height: tableH)

        let tv = UITableView(frame: frame, style: .grouped)
        tv.backgroundColor    = .clear
        tv.separatorStyle     = .singleLine
        tv.separatorColor     = UIColor(white: 1, alpha: 0.09)
        tv.separatorInset     = UIEdgeInsets(top: 0, left: 52 * scale, bottom: 0, right: 12 * scale)
        tv.showsVerticalScrollIndicator = false
        tv.dataSource = self
        tv.delegate   = self
        tv.register(GuideCell.self, forCellReuseIdentifier: kGuideCellID)
        tv.estimatedRowHeight = 72 * scale
        tv.rowHeight = UITableView.automaticDimension

        skView.addSubview(tv)
        tableView = tv
    }

    // MARK: - UITableViewDataSource

    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: kGuideCellID,
                                                 for: indexPath) as! GuideCell
        cell.configure(with: sections[indexPath.section].rows[indexPath.row],
                       scale: VaultLayout.brandScale)
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let scale = VaultLayout.brandScale
        let headerView = UIView()
        headerView.backgroundColor = UIColor(white: 0, alpha: 0)

        let lbl = UILabel()
        lbl.text      = sections[section].title.uppercased()
        lbl.font      = UIFont.systemFont(ofSize: 11 * scale, weight: .semibold)
        lbl.textColor = UIColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 0.85) // nuggetGold
        lbl.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(lbl)

        NSLayoutConstraint.activate([
            lbl.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 14 * scale),
            lbl.centerYAnchor.constraint(equalTo: headerView.centerYAnchor)
        ])
        return headerView
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        34 * VaultLayout.brandScale
    }

    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        UIView()
    }

    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        4 * VaultLayout.brandScale
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        false
    }
}

// MARK: - GuideCell

final class GuideCell: UITableViewCell {

    private let iconLabel  = UILabel()
    private let titleLabel = UILabel()
    private let descLabel  = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = UIColor(white: 1, alpha: 0.05)
        selectionStyle  = .none

        [iconLabel, titleLabel, descLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }

        descLabel.numberOfLines = 0

        NSLayoutConstraint.activate([
            // Icon — left side, vertically centered with title
            iconLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            iconLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            iconLabel.widthAnchor.constraint(equalToConstant: 26),

            // Title — next to icon
            titleLabel.leadingAnchor.constraint(equalTo: iconLabel.trailingAnchor, constant: 8),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),

            // Desc — below title
            descLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            descLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 3),
            descLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),
            descLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    fileprivate func configure(with row: GuideRow, scale: CGFloat) {
        iconLabel.text      = row.icon
        iconLabel.font      = UIFont.systemFont(ofSize: 18 * scale)
        iconLabel.textAlignment = .center

        titleLabel.text      = row.title
        titleLabel.font      = UIFont.systemFont(ofSize: 13 * scale, weight: .bold)
        titleLabel.textColor = .white

        descLabel.text      = row.desc
        descLabel.font      = UIFont.systemFont(ofSize: 11 * scale, weight: .regular)
        descLabel.textColor = UIColor(white: 1, alpha: 0.55)
    }
}
