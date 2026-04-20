// CrestResultScene.swift
// TapStop - Post-game summary: score, coins, combo, achievements unlocked

import SpriteKit
import UIKit

private let kRoundCellID = "RoundCell"

final class CrestResultScene: SKScene, UITableViewDataSource, UITableViewDelegate {

    // MARK: - Data
    private let totalScore:  Int
    private let maxCombo:    Int
    private let earnedCoins: Int
    private let rounds:      [RoundRecord]
    private let newTrophies: [TrophyBadge]

    private var roundTableView: UITableView?

    // MARK: - Init

    init(size: CGSize, totalScore: Int, maxCombo: Int, coins: Int,
         rounds: [RoundRecord], newTrophies: [TrophyBadge]) {
        self.totalScore  = totalScore
        self.maxCombo    = maxCombo
        self.earnedCoins = coins
        self.rounds      = rounds
        self.newTrophies = newTrophies
        super.init(size: size)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Scene lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        buildBackground()
        buildResultCard()
        buildRoundTable(in: view)
        buildActionButtons()
        scheduleNewTrophyToasts()
    }

    override func willMove(from view: SKView) {
        roundTableView?.removeFromSuperview()
        roundTableView = nil
    }

    // MARK: - Background

    private func buildBackground() {
        let bgTex = GleamTextureForge.conjureGradient(
            colors: [
                UIColor(hexString: "#120720"),
                UIColor(hexString: "#0B1740"),
                UIColor(hexString: "#1A8C4E")
            ],
            size: size
        )
        let bg = SKSpriteNode(texture: bgTex, size: size)
        bg.position  = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -10
        addChild(bg)
    }

    // MARK: - Main result card

    private func buildResultCard() {
        let safeTop = view?.safeAreaInsets.top ?? 0
        let cardW   = size.width - VaultLayout.brandPt(32)
        let cardH   = VaultLayout.brandPt(260)
        let cardY   = size.height - safeTop - cardH / 2 - VaultLayout.brandPt(16)

        let tex = GleamTextureForge.conjureRoundRect(
            size: CGSize(width: cardW, height: cardH),
            radius: VaultLayout.brandPt(24),
            fillColors: [
                UIColor(hexString: "#2E0D5E"),
                UIColor(hexString: "#1A8C4E")
            ],
            strokeColor: UIColor(white: 1, alpha: 0.25),
            strokeWidth: 1.5
        )
        let card = SKSpriteNode(texture: tex, size: CGSize(width: cardW, height: cardH))
        card.position = CGPoint(x: size.width / 2, y: cardY)
        addChild(card)
        card.brandFadeIn()

        // "Session Complete" title
        let titleLbl = SKLabelNode.brandLabel(text: "Session Complete!", fontSize: 22, weight: .bold, color: .nuggetGold)
        titleLbl.position = CGPoint(x: 0, y: cardH / 2 - VaultLayout.brandPt(36))
        titleLbl.zPosition = 1
        card.addChild(titleLbl)

        // Score stat block
        let statY = VaultLayout.brandPt(40)
        addStat(to: card, label: "Total Score", value: "\(totalScore)",
                x: -cardW / 4, y: statY, valueColor: .white)
        addStat(to: card, label: "Best Combo",  value: "🔥 \(maxCombo)",
                x: cardW / 4,  y: statY, valueColor: .flameRose)

        // Coins earned
        let coinLbl = SKLabelNode.brandLabel(text: "Earned  🪙 \(earnedCoins)", fontSize: 18, weight: .bold, color: .nuggetGold)
        coinLbl.position  = CGPoint(x: 0, y: -VaultLayout.brandPt(20))
        coinLbl.zPosition = 1
        card.addChild(coinLbl)

        // Perfect / no-zero bonus indicator
        let allScored = rounds.allSatisfy { $0.roundTotal > 0 }
        if allScored && rounds.count > 0 {
            let perfectLbl = SKLabelNode.brandLabel(text: "✦  PERFECT SESSION  ✦", fontSize: 13, weight: .bold, color: .mintGlow)
            perfectLbl.position  = CGPoint(x: 0, y: -VaultLayout.brandPt(50))
            perfectLbl.zPosition = 1
            card.addChild(perfectLbl)
        }

        // New trophies
        if !newTrophies.isEmpty {
            let trophyText = newTrophies.prefix(2).map { "🏆 \($0.brandTitle)" }.joined(separator: "  ")
            let trophyLbl = SKLabelNode.brandLabel(text: trophyText, fontSize: 12, color: .nuggetGold)
            trophyLbl.position  = CGPoint(x: 0, y: -(cardH / 2) + VaultLayout.brandPt(22))
            trophyLbl.zPosition = 1
            card.addChild(trophyLbl)
        }
    }

    private func addStat(to parent: SKNode, label: String, value: String,
                         x: CGFloat, y: CGFloat, valueColor: SKColor) {
        let valLbl = SKLabelNode.brandLabel(text: value, fontSize: 24, weight: .bold, color: valueColor)
        valLbl.position  = CGPoint(x: x, y: y)
        valLbl.zPosition = 1
        parent.addChild(valLbl)

        let lblLbl = SKLabelNode.brandLabel(text: label, fontSize: 11, color: .starDim)
        lblLbl.position  = CGPoint(x: x, y: y - VaultLayout.brandPt(22))
        lblLbl.zPosition = 1
        parent.addChild(lblLbl)
    }

    // MARK: - Round breakdown UITableView

    private func buildRoundTable(in skView: SKView) {
        let safeTop = skView.safeAreaInsets.top
        let safeBot = skView.safeAreaInsets.bottom
        let scale   = VaultLayout.brandScale

        // Card bottom edge in UIKit coords (origin = top-left)
        let cardH    = 260 * scale
        let tableTop = safeTop + cardH + 16 * scale + 8

        // Button top edge in UIKit coords
        let btnH     = 56 * scale
        let tableBot = skView.bounds.height - (safeBot + btnH + 20 * scale)

        let tableH = max(tableBot - tableTop, 60)
        let hPad   = 16 * scale
        let frame  = CGRect(x: hPad, y: tableTop,
                            width: skView.bounds.width - hPad * 2, height: tableH)

        let tv = UITableView(frame: frame, style: .plain)
        tv.backgroundColor     = UIColor(white: 1, alpha: 0.06)
        tv.layer.cornerRadius  = 16 * scale
        tv.layer.masksToBounds = true
        tv.separatorColor      = UIColor(white: 1, alpha: 0.10)
        tv.separatorInset      = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        tv.showsVerticalScrollIndicator = false
        tv.dataSource = self
        tv.delegate   = self
        tv.register(RoundBreakdownCell.self, forCellReuseIdentifier: kRoundCellID)

        // Header
        let headerH  = 36 * scale
        let headerView = UIView(frame: CGRect(x: 0, y: 0, width: frame.width, height: headerH))
        headerView.backgroundColor = UIColor(white: 1, alpha: 0.04)
        let headerLbl = UILabel(frame: headerView.bounds)
        headerLbl.text          = "Round Breakdown"
        headerLbl.font          = UIFont.systemFont(ofSize: 12 * scale, weight: .semibold)
        headerLbl.textColor     = UIColor(white: 1, alpha: 0.6)
        headerLbl.textAlignment = .center
        headerView.addSubview(headerLbl)
        tv.tableHeaderView = headerView

        skView.addSubview(tv)
        roundTableView = tv
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rounds.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: kRoundCellID,
                                                 for: indexPath) as! RoundBreakdownCell
        cell.configure(with: rounds[indexPath.row], scale: VaultLayout.brandScale)
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        40 * VaultLayout.brandScale
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        false
    }

    // MARK: - Action buttons

    private func buildActionButtons() {
        let safeBot = view?.safeAreaInsets.bottom ?? 0
        let btnW    = (size.width - VaultLayout.brandPt(48)) / 2
        let btnH    = VaultLayout.brandPt(56)
        let btnY    = safeBot + btnH / 2 + VaultLayout.brandPt(20)
        let gap     = VaultLayout.brandPt(16)

        let menuBtn = MarqueeButton(
            title: "Main Menu",
            size: CGSize(width: btnW, height: btnH), style: .ghostOutline)
        menuBtn.position = CGPoint(x: size.width / 2 - btnW / 2 - gap / 2, y: btnY)
        menuBtn.onTap    = { [weak self] in self?.goToMenu() }
        addChild(menuBtn)

        let playBtn = MarqueeButton(
            title: "Play Again",
            size: CGSize(width: btnW, height: btnH), style: .flameRed)
        playBtn.position = CGPoint(x: size.width / 2 + btnW / 2 + gap / 2, y: btnY)
        playBtn.onTap    = { [weak self] in self?.playAgain() }
        addChild(playBtn)
    }

    private func goToMenu() {
        let scene = GleamMenuScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.fade(with: .black, duration: 0.35))
    }

    private func playAgain() {
        goToMenu()
    }

    // MARK: - Trophy toasts

    private func scheduleNewTrophyToasts() {
        for (i, trophy) in newTrophies.enumerated() {
            run(.wait(forDuration: 1.0 + Double(i) * 2.5)) { [weak self] in
                guard let self = self else { return }
                VaultToast.brandShow(
                    message: "🏆 \(trophy.brandTitle) unlocked! +\(trophy.coinReward)🪙",
                    in: self,
                    duration: 2.0
                )
            }
        }
    }
}

// MARK: - Round breakdown cell

final class RoundBreakdownCell: UITableViewCell {

    private let roundLabel  = UILabel()
    private let glyphsLabel = UILabel()
    private let scoreLabel  = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle  = .none

        [roundLabel, glyphsLabel, scoreLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }

        NSLayoutConstraint.activate([
            roundLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            roundLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            roundLabel.widthAnchor.constraint(equalToConstant: 28),

            glyphsLabel.leadingAnchor.constraint(equalTo: roundLabel.trailingAnchor, constant: 6),
            glyphsLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            glyphsLabel.trailingAnchor.constraint(lessThanOrEqualTo: scoreLabel.leadingAnchor, constant: -8),

            scoreLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            scoreLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            scoreLabel.widthAnchor.constraint(equalToConstant: 52)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with record: RoundRecord, scale: CGFloat) {
        let base: CGFloat = 11 * scale

        roundLabel.text      = "R\(record.roundIndex)"
        roundLabel.font      = UIFont.systemFont(ofSize: base, weight: .regular)
        roundLabel.textColor = UIColor(white: 1, alpha: 0.35)

        let glyphsText = record.glyphs.map { String($0.shardKind.displayLabel.prefix(3)) }.joined(separator: " ")
        glyphsLabel.text      = glyphsText
        glyphsLabel.font      = UIFont.systemFont(ofSize: base, weight: .regular)
        glyphsLabel.textColor = UIColor(white: 1, alpha: 0.60)

        let positive = record.roundTotal > 0
        scoreLabel.text          = "\(positive ? "+" : "")\(record.roundTotal)"
        scoreLabel.font          = UIFont.systemFont(ofSize: base + 1, weight: .bold)
        scoreLabel.textColor     = positive
            ? UIColor(red: 0.26, green: 0.91, blue: 0.48, alpha: 1)  // mintGlow
            : UIColor(red: 1.00, green: 0.18, blue: 0.33, alpha: 1)  // alertCrimson
        scoreLabel.textAlignment = .right
    }
}
