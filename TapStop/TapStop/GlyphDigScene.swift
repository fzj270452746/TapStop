// GlyphDigScene.swift
// TapStop - Symbol Dig: flip tiles to find high-value symbols before time runs out

import SpriteKit

// MARK: - Dig tile node

private final class DigTileNode: SKNode {

    let tileIndex: Int
    private(set) var token: GlyphToken?
    private(set) var isRevealed = false
    private(set) var isWasted   = false   // low-value "rubble"

    private var coverNode:  SKSpriteNode!
    private var glyphNode:  SKSpriteNode!
    private var valueLbl:   SKLabelNode!
    private var rockLabel:  SKLabelNode!

    private let tileSize: CGSize

    // Low-value threshold: copper (3) and cherry (4) are "rubble"
    static let rubbleThreshold = 5

    init(index: Int, token: GlyphToken, size: CGSize) {
        self.tileIndex = index
        self.token     = token
        self.tileSize  = size
        super.init()
        isUserInteractionEnabled = false
        brandBuild()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func brandBuild() {
        // Cover (hidden face)
        let coverTex = GleamTextureForge.conjureRoundRect(
            size: tileSize,
            radius: VaultLayout.brandPt(10),
            fillColors: [
                UIColor(hexString: "#2A1850"),
                UIColor(hexString: "#1A0E30")
            ],
            strokeColor: UIColor(white: 1, alpha: 0.25),
            strokeWidth: 1.2
        )
        coverNode = SKSpriteNode(texture: coverTex, size: tileSize)
        addChild(coverNode)

        // Rock/question mark on cover
        rockLabel = SKLabelNode(text: "?")
        rockLabel.fontName  = "Helvetica-Bold"
        rockLabel.fontSize  = VaultLayout.brandPt(20)
        rockLabel.fontColor = SKColor(white: 1, alpha: 0.35)
        rockLabel.verticalAlignmentMode   = .center
        rockLabel.horizontalAlignmentMode = .center
        coverNode.addChild(rockLabel)

        // Glyph image (hidden until revealed)
        let imgSize = CGSize(width: tileSize.width * 0.60, height: tileSize.width * 0.60)
        let glyphTex = SKTexture.safeTexture(named: token!.assetKey)
        glyphNode = SKSpriteNode(texture: glyphTex, size: imgSize)
        glyphNode.position = CGPoint(x: 0, y: VaultLayout.brandPt(4))
        glyphNode.alpha    = 0
        addChild(glyphNode)

        // Value label (hidden until revealed)
        valueLbl = SKLabelNode.brandLabel(
            text: "\(token!.shardValue)pts",
            fontSize: 10, weight: .bold,
            color: valueColor(for: token!.shardValue)
        )
        valueLbl.position = CGPoint(x: 0, y: -(tileSize.height / 2) + VaultLayout.brandPt(13))
        valueLbl.alpha    = 0
        addChild(valueLbl)
    }

    private func valueColor(for value: Int) -> SKColor {
        if value >= 20 { return .flameRose }
        if value >= 15 { return .nuggetGold }
        if value >= 8  { return .mintGlow }
        return .alertCrimson
    }

    func brandReveal(completion: @escaping (Bool) -> Void) {
        guard !isRevealed else { return }
        isRevealed = true
        isUserInteractionEnabled = false

        let isRubble = (token?.shardValue ?? 0) <= DigTileNode.rubbleThreshold
        isWasted     = isRubble

        let revealTex = GleamTextureForge.conjureRoundRect(
            size: tileSize,
            radius: VaultLayout.brandPt(10),
            fillColors: isRubble
                ? [UIColor(hexString: "#3D1111"), UIColor(hexString: "#200A0A")]
                : [UIColor(hexString: "#1A2E50"), UIColor(hexString: "#0B1730")],
            strokeColor: isRubble ? UIColor(hexString: "#FF416C") : UIColor(hexString: "#43E97B"),
            strokeWidth: 1.5
        )
        let flipFirst  = SKAction.scaleX(to: 0, duration: 0.09)
        let swapAction = SKAction.run { [weak self] in
            self?.coverNode.texture = revealTex
            self?.rockLabel.text    = isRubble ? "✗" : ""
            self?.rockLabel.fontColor = isRubble ? .alertCrimson : .clear
            self?.glyphNode.alpha   = isRubble ? 0.4 : 1.0
            self?.valueLbl.alpha    = 1.0
        }
        let flipBack   = SKAction.scaleX(to: 1, duration: 0.09)
        let bounceUp   = SKAction.sequence([
            .scale(to: 1.15, duration: 0.07),
            .scale(to: 1.0,  duration: 0.05)
        ])

        run(.sequence([flipFirst, swapAction, flipBack, bounceUp])) {
            completion(isRubble)
        }
        VaultHaptic.brandLight()
    }
}

// MARK: - Glyph Dig scene

final class GlyphDigScene: SKScene {

    // MARK: Config
    private let gridCols      = 5
    private let gridRows      = 4
    private let gameDuration: TimeInterval = 28
    private let rubblePenalty: TimeInterval = 0.8

    private var tileSize: CGSize {
        let w  = (size.width - VaultLayout.brandPt(40) - CGFloat(gridCols - 1) * tileGap) / CGFloat(gridCols)
        let h  = w * 1.2
        return CGSize(width: w, height: h)
    }
    private let tileGap = VaultLayout.brandPt(6)

    // MARK: State
    private var allTiles:      [DigTileNode] = []
    private var timeRemaining: TimeInterval = 28
    private var totalScore     = 0
    private var tilesRevealed  = 0
    private var rubbleCount    = 0
    private var isGameOver     = false
    private var isProcessing   = false

    // MARK: HUD
    private var scoreLbl:   SKLabelNode!
    private var timerLbl:   SKLabelNode!
    private var timerFill:  SKSpriteNode!
    private var rubbleLbl:  SKLabelNode!
    private var comboLbl:   SKLabelNode!

    private let coffer = NuggetCoffer.sharedCoffer
    private let store  = ReliquaryStore.sharedVault

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        buildBackground()
        buildHUD()
        buildGrid()
        startTimer()
    }

    // MARK: - Background

    private func buildBackground() {
        let bgTex = GleamTextureForge.conjureGradient(
            colors: [
                UIColor(hexString: "#120720"),
                UIColor(hexString: "#0B1740"),
                UIColor(hexString: "#1A0830")
            ],
            size: size
        )
        let bg = SKSpriteNode(texture: bgTex, size: size)
        bg.position  = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -10
        addChild(bg)

        for _ in 0..<25 {
            let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 0.8...2.0))
            star.fillColor   = SKColor(white: 1, alpha: CGFloat.random(in: 0.2...0.6))
            star.strokeColor = .clear
            star.position    = CGPoint(x: CGFloat.random(in: 0...size.width),
                                       y: CGFloat.random(in: 0...size.height))
            addChild(star)
        }
    }

    // MARK: - HUD

    private func buildHUD() {
        let safeTop = safeAreaInset.top
        let topY    = size.height - safeTop - VaultLayout.brandPt(28)

        // Back button
        let backBtn = MarqueeButton(
            title: "✕",
            size: CGSize(width: VaultLayout.brandPt(36), height: VaultLayout.brandPt(36)),
            style: .ghostOutline
        )
        backBtn.position  = CGPoint(x: VaultLayout.brandPt(28), y: topY)
        backBtn.zPosition = 10
        backBtn.onTap     = { [weak self] in self?.returnToMenu() }
        addChild(backBtn)

        // Title
        let titleLbl = SKLabelNode.brandLabel(text: "SYMBOL DIG", fontSize: 20, weight: .bold, color: .nuggetGold)
        titleLbl.position  = CGPoint(x: size.width / 2, y: topY)
        titleLbl.zPosition = 5
        addChild(titleLbl)

        // Score
        scoreLbl = SKLabelNode.brandLabel(text: "0", fontSize: 20, weight: .bold)
        scoreLbl.horizontalAlignmentMode = .right
        scoreLbl.position  = CGPoint(x: size.width - VaultLayout.brandPt(20), y: topY)
        scoreLbl.zPosition = 5
        addChild(scoreLbl)

        // Timer bar
        let barW = size.width - VaultLayout.brandPt(40)
        let barH = VaultLayout.brandPt(8)
        let barY = topY - VaultLayout.brandPt(44)

        let barBg = SKShapeNode(rectOf: CGSize(width: barW, height: barH), cornerRadius: barH / 2)
        barBg.fillColor   = .glassPane
        barBg.strokeColor = .glassBorder
        barBg.position    = CGPoint(x: size.width / 2, y: barY)
        barBg.zPosition   = 5
        addChild(barBg)

        let fillTex = GleamTextureForge.conjureRoundRect(
            size: CGSize(width: barW, height: barH),
            radius: barH / 2,
            fillColors: [UIColor(hexString: "#43E97B"), UIColor(hexString: "#38F9D7")]
        )
        timerFill = SKSpriteNode(texture: fillTex, size: CGSize(width: barW, height: barH))
        timerFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        timerFill.position    = CGPoint(x: VaultLayout.brandPt(20), y: barY)
        timerFill.zPosition   = 6
        addChild(timerFill)

        timerLbl = SKLabelNode.brandLabel(text: "28", fontSize: 13, weight: .bold, color: .mintGlow)
        timerLbl.position  = CGPoint(x: size.width / 2, y: barY - VaultLayout.brandPt(18))
        timerLbl.zPosition = 5
        addChild(timerLbl)

        // Rubble penalty warning
        rubbleLbl = SKLabelNode.brandLabel(
            text: "⚠️ Rubble = -\(String(format: "%.1f", rubblePenalty))s",
            fontSize: 11, color: .alertCrimson
        )
        rubbleLbl.position  = CGPoint(x: size.width / 2, y: barY - VaultLayout.brandPt(38))
        rubbleLbl.zPosition = 5
        addChild(rubbleLbl)

        // Combo / revealed label
        comboLbl = SKLabelNode.brandLabel(text: "", fontSize: 12, color: .starDim)
        comboLbl.position  = CGPoint(x: size.width / 2, y: safeAreaInset.bottom + VaultLayout.brandPt(40))
        comboLbl.zPosition = 5
        addChild(comboLbl)
    }

    // MARK: - Grid

    private func buildGrid() {
        let ts     = tileSize
        let totalTiles = gridCols * gridRows
        let tokens = buildTokenPool(count: totalTiles)

        let gridW = CGFloat(gridCols) * ts.width  + CGFloat(gridCols - 1) * tileGap
        let gridH = CGFloat(gridRows) * ts.height + CGFloat(gridRows - 1) * tileGap

        let safeTop = safeAreaInset.top
        let topHUDY = size.height - safeTop - VaultLayout.brandPt(110)
        let bottomPad = safeAreaInset.bottom + VaultLayout.brandPt(60)
        let gridCenterY = bottomPad + (topHUDY - bottomPad) / 2

        let startX = (size.width - gridW) / 2 + ts.width / 2
        let startY = gridCenterY + gridH / 2 - ts.height / 2

        for row in 0..<gridRows {
            for col in 0..<gridCols {
                let idx   = row * gridCols + col
                let token = tokens[idx]
                let tile  = DigTileNode(index: idx, token: token, size: ts)
                tile.position  = CGPoint(
                    x: startX + CGFloat(col) * (ts.width + tileGap),
                    y: startY - CGFloat(row) * (ts.height + tileGap)
                )
                tile.zPosition = 2
                tile.alpha     = 0
                addChild(tile)
                allTiles.append(tile)

                tile.run(.sequence([
                    .wait(forDuration: Double(idx) * 0.04),
                    .fadeIn(withDuration: 0.15)
                ]))
            }
        }
    }

    private func buildTokenPool(count: Int) -> [GlyphToken] {
        var pool: [GlyphToken] = []
        for chamber in DrumChamber.catalogue.prefix(3) {
            pool.append(contentsOf: chamber.glyphRoster)
        }
        var result: [GlyphToken] = []
        for _ in 0..<count {
            result.append(pool.randomElement()!)
        }
        return result
    }

    // MARK: - Timer

    private func startTimer() {
        timeRemaining = gameDuration
        run(.repeatForever(.sequence([
            .wait(forDuration: 0.1),
            .run { [weak self] in self?.tickTimer() }
        ])), withKey: "digTimer")
    }

    private func tickTimer() {
        guard !isGameOver else { return }
        timeRemaining -= 0.1
        let fraction   = max(0, CGFloat(timeRemaining / gameDuration))
        let barW       = size.width - VaultLayout.brandPt(40)
        timerFill.size = CGSize(width: barW * fraction, height: timerFill.size.height)
        timerLbl.text  = "\(max(0, Int(ceil(timeRemaining))))"

        if fraction < 0.25 {
            timerLbl.fontColor = .flameRose
        }
        if timeRemaining <= 0 { endGame() }
    }

    private func applyTimePenalty() {
        timeRemaining = max(0, timeRemaining - rubblePenalty)
        VaultHaptic.brandWarning()
        let flash = SKAction.sequence([
            .colorize(with: UIColor(hexString: "#FF2D55"), colorBlendFactor: 0.8, duration: 0.1),
            .colorize(withColorBlendFactor: 0, duration: 0.1)
        ])
        timerFill.run(flash)

        let penLbl = SKLabelNode.brandLabel(
            text: "-\(String(format: "%.1f", rubblePenalty))s",
            fontSize: 14, weight: .bold, color: .alertCrimson
        )
        penLbl.position  = CGPoint(x: size.width / 2, y: size.height * 0.5)
        penLbl.zPosition = 20
        addChild(penLbl)
        penLbl.run(.sequence([
            .group([
                .moveBy(x: 0, y: VaultLayout.brandPt(30), duration: 0.7),
                .sequence([.wait(forDuration: 0.3), .fadeOut(withDuration: 0.4)])
            ]),
            .removeFromParent()
        ]))
    }

    // MARK: - Touch

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isGameOver, !isProcessing else { return }
        guard let touch = touches.first else { return }
        let loc = touch.location(in: self)

        let ts = tileSize
        for tile in allTiles where !tile.isRevealed {
            let dx = abs(tile.position.x - loc.x)
            let dy = abs(tile.position.y - loc.y)
            if dx < ts.width / 2 + 4 && dy < ts.height / 2 + 4 {
                isProcessing = true
                tile.brandReveal { [weak self] isRubble in
                    guard let self else { return }
                    self.isProcessing = false
                    self.tilesRevealed += 1

                    if isRubble {
                        self.rubbleCount += 1
                        self.applyTimePenalty()
                        VaultToast.brandShow(message: "Rubble! -\(String(format: "%.1f", self.rubblePenalty))s", in: self, duration: 1.0)
                    } else {
                        let pts = tile.token?.shardValue ?? 0
                        self.totalScore += pts
                        self.scoreLbl.text = "\(self.totalScore)"
                        self.showPopScore(pts: pts, at: tile.position)
                    }

                    let unrevealed = self.allTiles.filter { !$0.isRevealed }.count
                    self.comboLbl.text = "\(self.tilesRevealed) dug · \(unrevealed) left · \(self.rubbleCount) rubble"

                    if unrevealed == 0 { self.endGame() }
                }
                return
            }
        }
    }

    private func showPopScore(pts: Int, at pos: CGPoint) {
        let ts = tileSize
        let lbl = SKLabelNode.brandLabel(
            text: "+\(pts)",
            fontSize: 15, weight: .bold,
            color: pts >= 20 ? .flameRose : pts >= 10 ? .nuggetGold : .mintGlow
        )
        lbl.position  = CGPoint(x: pos.x, y: pos.y + ts.height / 2 + VaultLayout.brandPt(6))
        lbl.zPosition = 15
        addChild(lbl)
        lbl.run(.sequence([
            .group([
                .moveBy(x: 0, y: VaultLayout.brandPt(26), duration: 0.6),
                .sequence([.wait(forDuration: 0.25), .fadeOut(withDuration: 0.35)])
            ]),
            .removeFromParent()
        ]))
    }

    // MARK: - End game

    private func endGame() {
        guard !isGameOver else { return }
        isGameOver = true
        removeAction(forKey: "digTimer")
        VaultHaptic.brandSuccess()

        let coinsEarned = max(1, totalScore / 12)
        coffer.depositNuggets(coinsEarned)
        store.lifetimeTotalScore += totalScore

        let totalTiles  = gridCols * gridRows
        let revealed    = tilesRevealed
        let hiddenCount = totalTiles - revealed

        let dialog = CrestDialog(sceneSize: size)
        dialog.brandPresent(
            title: "Dig Complete!",
            message: "Score: \(totalScore)\nTiles Dug: \(revealed) / \(totalTiles)\nRubble Hit: \(rubbleCount)\nHidden Left: \(hiddenCount)\nCoins: 🪙 \(coinsEarned)",
            actions: [
                DialogAction(label: "Dig Again", style: .nuggetGold, handler: { [weak self] in
                    guard let self else { return }
                    let scene = GlyphDigScene(size: self.size)
                    scene.scaleMode = self.scaleMode
                    self.view?.presentScene(scene, transition: SKTransition.fade(withDuration: 0.3))
                }),
                DialogAction(label: "Main Menu", style: .ghostOutline, handler: { [weak self] in
                    self?.returnToMenu()
                })
            ],
            in: self
        )
    }

    private func returnToMenu() {
        let scene = GleamMenuScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.push(with: .right, duration: 0.35))
    }

    private var safeAreaInset: UIEdgeInsets {
        view?.safeAreaInsets ?? .zero
    }
}
