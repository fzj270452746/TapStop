// ShardHistoryScene.swift
// TapStop - Session history list (last 10 games)

import SpriteKit

final class ShardHistoryScene: SKScene {

    private let store   = ReliquaryStore.sharedVault
    private var ledgers: [SpinLedger] = []

    // MARK: - Scene lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        ledgers = store.loadSessionHistory()
        buildBackground()
        buildBackButton()
        buildTitle()
        buildHistoryList()
    }

    // MARK: - Background

    private func buildBackground() {
        let bgTex = GleamTextureForge.conjureGradient(
            colors: [
                UIColor(hexString: "#0B1740"),
                UIColor(hexString: "#120720")
            ],
            size: size
        )
        let bg = SKSpriteNode(texture: bgTex, size: size)
        bg.position  = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -10
        addChild(bg)
    }

    // MARK: - Back button

    private func buildBackButton() {
        let safeTop = view?.safeAreaInsets.top ?? 0
        let btn = MarqueeButton(
            title: "← Back",
            size: CGSize(width: VaultLayout.brandPt(90), height: VaultLayout.brandPt(38)),
            style: .ghostOutline
        )
        btn.position = CGPoint(x: VaultLayout.brandPt(60), y: size.height - safeTop - VaultLayout.brandPt(30))
        btn.onTap    = { [weak self] in self?.goBack() }
        addChild(btn)
    }

    private func goBack() {
        let scene = GleamMenuScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.push(with: .down, duration: 0.3))
    }

    // MARK: - Title

    private func buildTitle() {
        let safeTop = view?.safeAreaInsets.top ?? 0
        let lbl = SKLabelNode.brandLabel(
            text: "📋  Recent Sessions",
            fontSize: 20, weight: .bold
        )
        lbl.position = CGPoint(x: size.width / 2, y: size.height - safeTop - VaultLayout.brandPt(70))
        addChild(lbl)
    }

    // MARK: - History list

    private var listContainer: SKNode!
    private var listMinY: CGFloat = 0
    private var lastTouchY: CGFloat = 0

    private func buildHistoryList() {
        listContainer = SKNode()
        addChild(listContainer)

        let safeTop  = view?.safeAreaInsets.top ?? 0
        let rowH     = VaultLayout.brandPt(76)
        let gap      = VaultLayout.brandPt(8)
        let colW     = size.width - VaultLayout.brandPt(24)
        let startY   = size.height - safeTop - VaultLayout.brandPt(106)

        if ledgers.isEmpty {
            let emptyLbl = SKLabelNode.brandLabel(
                text: "No sessions yet. Play your first game!",
                fontSize: 15, color: .starDim
            )
            emptyLbl.position = CGPoint(x: size.width / 2, y: size.height / 2)
            addChild(emptyLbl)
            return
        }

        for (i, ledger) in ledgers.enumerated() {
            let rowY = startY - rowH / 2 - CGFloat(i) * (rowH + gap)
            let row  = buildLedgerRow(ledger: ledger, index: i, width: colW, height: rowH)
            row.position = CGPoint(x: size.width / 2, y: rowY)
            listContainer.addChild(row)
        }

        let totalH  = CGFloat(ledgers.count) * (rowH + gap)
        let safeBot = view?.safeAreaInsets.bottom ?? 0
        listMinY    = -(totalH - (size.height - safeTop - safeBot - VaultLayout.brandPt(110)))
        listMinY    = min(listMinY, 0)
    }

    private func buildLedgerRow(ledger: SpinLedger, index: Int, width: CGFloat, height: CGFloat) -> SKNode {
        let container = SKNode()

        // Background
        let bgTex = GleamTextureForge.conjureRoundRect(
            size: CGSize(width: width, height: height),
            radius: VaultLayout.brandPt(14),
            fillColors: [UIColor(white: 1, alpha: index % 2 == 0 ? 0.09 : 0.05)],
            strokeColor: UIColor(white: 1, alpha: 0.13),
            strokeWidth: 1
        )
        let bg = SKSpriteNode(texture: bgTex, size: CGSize(width: width, height: height))
        container.addChild(bg)

        // Machine name + difficulty badge
        let machineName = DrumChamber.chamber(for: ledger.chamberKind).displayName
        let machineLbl  = SKLabelNode.brandLabel(text: machineName, fontSize: 14, weight: .bold)
        machineLbl.horizontalAlignmentMode = .left
        machineLbl.position = CGPoint(x: -width / 2 + VaultLayout.brandPt(16), y: VaultLayout.brandPt(14))
        container.addChild(machineLbl)

        let diffColor: SKColor = ledger.difficulty == .fierce ? .flameRose
                               : ledger.difficulty == .normal ? .nuggetGold
                               : .mintGlow
        let diffLbl = SKLabelNode.brandLabel(text: ledger.difficulty.displayName, fontSize: 11, color: diffColor)
        diffLbl.horizontalAlignmentMode = .left
        diffLbl.position = CGPoint(x: -width / 2 + VaultLayout.brandPt(16), y: -VaultLayout.brandPt(6))
        container.addChild(diffLbl)

        // Round count
        let roundLbl = SKLabelNode.brandLabel(text: "\(ledger.roundCount) rounds", fontSize: 11, color: .starDim)
        roundLbl.horizontalAlignmentMode = .left
        roundLbl.position = CGPoint(x: -width / 2 + VaultLayout.brandPt(80), y: -VaultLayout.brandPt(6))
        container.addChild(roundLbl)

        // Score
        let scoreLbl = SKLabelNode.brandLabel(text: "\(ledger.totalScore)", fontSize: 22, weight: .bold, color: .white)
        scoreLbl.horizontalAlignmentMode = .right
        scoreLbl.position = CGPoint(x: width / 2 - VaultLayout.brandPt(16), y: VaultLayout.brandPt(8))
        container.addChild(scoreLbl)

        // Coins + combo
        let infoLbl = SKLabelNode.brandLabel(
            text: "🪙 \(ledger.earnedCoins)  🔥 \(ledger.maxCombo)",
            fontSize: 11, color: .starDim
        )
        infoLbl.horizontalAlignmentMode = .right
        infoLbl.position = CGPoint(x: width / 2 - VaultLayout.brandPt(16), y: -VaultLayout.brandPt(10))
        container.addChild(infoLbl)

        // Date
        let dateLbl = SKLabelNode.brandLabel(text: formatDate(ledger.sessionDate), fontSize: 10, color: .starFaint)
        dateLbl.horizontalAlignmentMode = .left
        dateLbl.position = CGPoint(x: -width / 2 + VaultLayout.brandPt(16), y: -(height / 2) + VaultLayout.brandPt(12))
        container.addChild(dateLbl)

        return container
    }

    private func formatDate(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateStyle = .medium
        fmt.timeStyle = .short
        return fmt.string(from: date)
    }

    // MARK: - Drag scrolling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        lastTouchY = touches.first?.location(in: self).y ?? 0
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let currentY = touch.location(in: self).y
        let delta    = currentY - lastTouchY
        lastTouchY   = currentY

        var newY = listContainer.position.y + delta
        newY = max(listMinY, min(0, newY))
        listContainer.position.y = newY
    }
}
