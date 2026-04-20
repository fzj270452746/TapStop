// ChainTapScene.swift
// TapStop - Chain Tap mini-game: tap same-family symbols to build chains

import SpriteKit

// MARK: - Chain Tap bubble node

private final class GlyphBubble: SKNode {

    let token:     GlyphToken
    let bubbleId:  Int
    private(set) var isBurst = false

    private var circleNode: SKShapeNode!
    private var glyphSprite: SKSpriteNode!
    private var valueLabel:  SKLabelNode!

    init(token: GlyphToken, id: Int, radius: CGFloat) {
        self.token    = token
        self.bubbleId = id
        super.init()
        isUserInteractionEnabled = false
        brandBuild(radius: radius)
    }

    required init?(coder: NSCoder) { fatalError() }

    private func brandBuild(radius: CGFloat) {
        let r = radius
        circleNode = SKShapeNode(circleOfRadius: r)
        circleNode.fillColor   = brandFillColor()
        circleNode.strokeColor = brandBorderColor()
        circleNode.lineWidth   = 2
        circleNode.glowWidth   = 4
        addChild(circleNode)

        let imgSize = CGSize(width: r * 1.1, height: r * 1.1)
        let glyphTex = SKTexture.safeTexture(named: token.assetKey)
        glyphSprite = SKSpriteNode(texture: glyphTex, size: imgSize)
        if glyphTex == nil {
            glyphSprite.color = .nuggetGold
            glyphSprite.colorBlendFactor = 1
        }
        glyphSprite.position = CGPoint(x: 0, y: VaultLayout.brandPt(4))
        addChild(glyphSprite)

        valueLabel = SKLabelNode.brandLabel(
            text: "+\(token.shardValue)",
            fontSize: 9,
            weight: .bold,
            color: brandBorderColor()
        )
        valueLabel.position = CGPoint(x: 0, y: -(r * 0.7))
        addChild(valueLabel)
    }

    private func brandFillColor() -> SKColor {
        switch token.shardKind {
        case .gemRuby, .gemSapphire, .gemDiamond, .gemAmber:
            return SKColor(hexString: "#2E0D5E").withAlphaComponent(0.85)
        case .fruitCherry, .fruitLemon, .fruitOrange, .fruitWatermelon:
            return SKColor(hexString: "#0D3B1A").withAlphaComponent(0.85)
        default:
            return SKColor(hexString: "#1A1A0D").withAlphaComponent(0.85)
        }
    }

    private func brandBorderColor() -> SKColor {
        switch token.shardKind {
        case .gemRuby, .gemSapphire, .gemDiamond, .gemAmber:
            return .prismaPurple
        case .fruitCherry, .fruitLemon, .fruitOrange, .fruitWatermelon:
            return .mintGlow
        default:
            return .nuggetGold
        }
    }

    var familyTag: Int {
        switch token.shardKind {
        case .gemRuby, .gemSapphire, .gemDiamond, .gemAmber:      return 0
        case .fruitCherry, .fruitLemon, .fruitOrange, .fruitWatermelon: return 1
        default: return 2
        }
    }

    func brandHighlight(_ on: Bool) {
        circleNode.strokeColor = on ? .flameRose : brandBorderColor()
        circleNode.lineWidth   = on ? 3.5 : 2
        circleNode.glowWidth   = on ? 12  : 4
    }

    func brandBurst(completion: @escaping () -> Void) {
        isBurst = true
        isUserInteractionEnabled = false
        run(.sequence([
            .scale(to: 1.35, duration: 0.08),
            .scale(to: 0.0,  duration: 0.12),
            .run(completion),
            .removeFromParent()
        ]))
    }
}

// MARK: - Chain Tap scene

final class ChainTapScene: SKScene {

    // MARK: Config
    private let gameDuration: TimeInterval = 30
    private let bubbleCount   = 12
    private let bubbleRadius: CGFloat = VaultLayout.brandPt(28)
    private let spawnInterval: TimeInterval = 2.5

    // MARK: State
    private var allBubbles:    [GlyphBubble] = []
    private var nextBubbleId   = 0
    private var chainFamily:   Int? = nil        // active family (0 gem, 1 fruit, 2 gear)
    private var chainLength    = 0
    private var chainScore     = 0
    private var totalScore     = 0
    private var bestChain      = 0
    private var timeRemaining: TimeInterval = 30
    private var isGameOver     = false
    private var timerNode:     SKShapeNode!

    // MARK: HUD
    private var scoreLbl:  SKLabelNode!
    private var chainLbl:  SKLabelNode!
    private var multLbl:   SKLabelNode!
    private var timerLbl:  SKLabelNode!
    private var timerBar:  SKShapeNode!
    private var timerFill: SKSpriteNode!

    private let store  = ReliquaryStore.sharedVault
    private let coffer = NuggetCoffer.sharedCoffer

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        buildBackground()
        buildHUD()
        spawnBubbles()
        startTimer()
    }

    // MARK: - Background

    private func buildBackground() {
        let bgTex = GleamTextureForge.conjureGradient(
            colors: [
                UIColor(hexString: "#0B1740"),
                UIColor(hexString: "#120720"),
                UIColor(hexString: "#1A0830")
            ],
            size: size
        )
        let bg = SKSpriteNode(texture: bgTex, size: size)
        bg.position  = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -10
        addChild(bg)

        for _ in 0..<30 {
            let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 0.8...2.2))
            star.fillColor   = SKColor(white: 1, alpha: CGFloat.random(in: 0.2...0.7))
            star.strokeColor = .clear
            star.position = CGPoint(
                x: CGFloat.random(in: 0...size.width),
                y: CGFloat.random(in: 0...size.height)
            )
            addChild(star)
        }
    }

    // MARK: - HUD

    private func buildHUD() {
        let safeTop = safeAreaInset.top
        let topY    = size.height - safeTop - VaultLayout.brandPt(28)

        // Title
        let titleLbl = SKLabelNode.brandLabel(text: "CHAIN TAP", fontSize: 20, weight: .bold, color: .flameRose)
        titleLbl.position  = CGPoint(x: size.width / 2, y: topY)
        titleLbl.zPosition = 5
        addChild(titleLbl)

        // Score
        scoreLbl = SKLabelNode.brandLabel(text: "Score: 0", fontSize: 16, weight: .bold)
        scoreLbl.horizontalAlignmentMode = .left
        scoreLbl.position  = CGPoint(x: VaultLayout.brandPt(20), y: topY - VaultLayout.brandPt(36))
        scoreLbl.zPosition = 5
        addChild(scoreLbl)

        // Chain counter
        chainLbl = SKLabelNode.brandLabel(text: "Chain: 0", fontSize: 14, color: .mintGlow)
        chainLbl.horizontalAlignmentMode = .right
        chainLbl.position  = CGPoint(x: size.width - VaultLayout.brandPt(20), y: topY - VaultLayout.brandPt(36))
        chainLbl.zPosition = 5
        addChild(chainLbl)

        // Multiplier hint
        multLbl = SKLabelNode.brandLabel(text: "×1.0", fontSize: 13, color: .nuggetGold)
        multLbl.horizontalAlignmentMode = .right
        multLbl.position  = CGPoint(x: size.width - VaultLayout.brandPt(20), y: topY - VaultLayout.brandPt(56))
        multLbl.zPosition = 5
        addChild(multLbl)

        let barW = size.width - VaultLayout.brandPt(40)
        let barH = VaultLayout.brandPt(8)
        let barY = topY - VaultLayout.brandPt(78)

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

        timerLbl = SKLabelNode.brandLabel(text: "30", fontSize: 13, weight: .bold, color: .mintGlow)
        timerLbl.position  = CGPoint(x: size.width / 2, y: barY - VaultLayout.brandPt(18))
        timerLbl.zPosition = 5
        addChild(timerLbl)

        // Family hint panel
        buildFamilyHint()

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
    }

    private func buildFamilyHint() {
        let hintY = safeAreaInset.bottom + VaultLayout.brandPt(52)
        let labels = ["💎 Gems = purple", "🍇 Fruits = green", "⚙️ Gears = gold"]
        let lbl = SKLabelNode.brandLabel(
            text: labels.joined(separator: "  ·  "),
            fontSize: 10,
            color: .starDim
        )
        lbl.numberOfLines = 1
        lbl.position  = CGPoint(x: size.width / 2, y: hintY)
        lbl.zPosition = 5
        addChild(lbl)

        let ruleLbl = SKLabelNode.brandLabel(
            text: "Tap same-family symbols to build chains. Switch = chain reset!",
            fontSize: 11,
            color: .starFaint
        )
        ruleLbl.numberOfLines = 2
        ruleLbl.preferredMaxLayoutWidth = size.width - VaultLayout.brandPt(40)
        ruleLbl.position  = CGPoint(x: size.width / 2, y: hintY + VaultLayout.brandPt(22))
        ruleLbl.zPosition = 5
        addChild(ruleLbl)
    }

    // MARK: - Bubble Spawning

    private func spawnBubbles() {
        let allTokens = buildFullRoster()
        let topHUDY   = size.height - safeAreaInset.top - VaultLayout.brandPt(110)
        let bottomY   = safeAreaInset.bottom + VaultLayout.brandPt(100)
        let leftX     = bubbleRadius + VaultLayout.brandPt(16)
        let rightX    = size.width - bubbleRadius - VaultLayout.brandPt(16)

        for i in 0..<bubbleCount {
            let token = allTokens[i % allTokens.count]
            placeBubble(token: token, topY: topHUDY, bottomY: bottomY, leftX: leftX, rightX: rightX, animated: false)
        }
    }

    private func placeBubble(token: GlyphToken, topY: CGFloat, bottomY: CGFloat, leftX: CGFloat, rightX: CGFloat, animated: Bool) {
        let bubble = GlyphBubble(token: token, id: nextBubbleId, radius: bubbleRadius)
        nextBubbleId += 1
        bubble.position = findNonOverlappingPosition(
            topY: topY, bottomY: bottomY, leftX: leftX, rightX: rightX
        )
        bubble.zPosition = 2
        if animated {
            bubble.setScale(0.1)
            bubble.run(.scale(to: 1.0, duration: 0.25))
        }
        addChild(bubble)
        allBubbles.append(bubble)

        // Gentle float animation
        let floatAmt = CGFloat.random(in: 4...10)
        let dur      = Double.random(in: 1.6...2.8)
        bubble.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: floatAmt, duration: dur),
            .moveBy(x: 0, y: -floatAmt, duration: dur)
        ])))
    }

    private func findNonOverlappingPosition(topY: CGFloat, bottomY: CGFloat, leftX: CGFloat, rightX: CGFloat) -> CGPoint {
        let minDist = bubbleRadius * 2.2
        for _ in 0..<50 {
            let candidate = CGPoint(
                x: CGFloat.random(in: leftX...rightX),
                y: CGFloat.random(in: bottomY...topY)
            )
            let overlaps = allBubbles.contains { b in
                let dx = b.position.x - candidate.x
                let dy = b.position.y - candidate.y
                return (dx*dx + dy*dy) < minDist * minDist
            }
            if !overlaps { return candidate }
        }
        return CGPoint(
            x: CGFloat.random(in: leftX...rightX),
            y: CGFloat.random(in: bottomY...topY)
        )
    }

    private func buildFullRoster() -> [GlyphToken] {
        var tokens: [GlyphToken] = []
        for chamber in DrumChamber.catalogue.prefix(3) {
            tokens.append(contentsOf: chamber.glyphRoster)
        }
        return tokens.shuffled()
    }

    // MARK: - Timer

    private func startTimer() {
        timeRemaining = gameDuration
        run(.repeatForever(.sequence([
            .wait(forDuration: 0.1),
            .run { [weak self] in self?.tickTimer() }
        ])), withKey: "gameTimer")
    }

    private func tickTimer() {
        guard !isGameOver else { return }
        timeRemaining -= 0.1
        let fraction   = max(0, CGFloat(timeRemaining / gameDuration))
        timerFill.xScale = fraction
        timerLbl.text    = "\(max(0, Int(ceil(timeRemaining))))"

        if fraction < 0.3 {
            timerFill.color     = UIColor(hexString: "#FF416C")
            timerFill.colorBlendFactor = 1.0
        }

        if timeRemaining <= 0 { endGame() }
    }

    // MARK: - Touch

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isGameOver else { return }
        guard let touch = touches.first else { return }
        let loc = touch.location(in: self)

        for bubble in allBubbles where !bubble.isBurst {
            let dist = hypot(bubble.position.x - loc.x, bubble.position.y - loc.y)
            if dist <= bubbleRadius + VaultLayout.brandPt(8) {
                handleBubbleTap(bubble)
                return
            }
        }
        // Tapped empty space — break chain
        breakChain(showPenalty: false)
    }

    private func handleBubbleTap(_ bubble: GlyphBubble) {
        let family = bubble.familyTag

        if chainFamily == nil {
            // Start a new chain
            chainFamily = family
            chainLength = 0
            chainScore  = 0
        } else if chainFamily != family {
            // Different family — break and start new chain
            breakChain(showPenalty: true)
            chainFamily = family
        }

        chainLength += 1
        let mult   = chainMultiplier(chainLength)
        let earned = Int(Double(bubble.token.shardValue) * mult)
        chainScore  += earned
        totalScore  += earned

        if chainLength > bestChain { bestChain = chainLength }

        VaultHaptic.brandLight()
        showPopScore(earned: earned, mult: mult, at: bubble.position)
        bubble.brandHighlight(false)

        bubble.brandBurst { [weak self] in
            self?.removeBubble(bubble)
            self?.spawnReplacementBubble()
        }

        refreshHUD()
    }

    private func chainMultiplier(_ length: Int) -> Double {
        switch length {
        case 1...2:   return 1.0
        case 3...5:   return 1.5
        case 6...9:   return 2.0
        case 10...14: return 3.0
        default:      return 4.0
        }
    }

    private func breakChain(showPenalty: Bool) {
        if showPenalty && chainLength > 0 {
            VaultHaptic.brandWarning()
            VaultToast.brandShow(message: "Chain broken! ×\(String(format: "%.1f", chainMultiplier(chainLength))) lost", in: self, duration: 1.2)
        }
        chainFamily = nil
        chainLength = 0
        chainScore  = 0
        refreshHUD()
    }

    private func removeBubble(_ bubble: GlyphBubble) {
        allBubbles.removeAll { $0.bubbleId == bubble.bubbleId }
    }

    private func spawnReplacementBubble() {
        guard !isGameOver else { return }
        let allTokens = buildFullRoster()
        let token     = allTokens.randomElement()!
        let topHUDY   = size.height - safeAreaInset.top - VaultLayout.brandPt(110)
        let bottomY   = safeAreaInset.bottom + VaultLayout.brandPt(100)
        let leftX     = bubbleRadius + VaultLayout.brandPt(16)
        let rightX    = size.width - bubbleRadius - VaultLayout.brandPt(16)
        placeBubble(token: token, topY: topHUDY, bottomY: bottomY, leftX: leftX, rightX: rightX, animated: true)
    }

    // MARK: - HUD refresh

    private func refreshHUD() {
        scoreLbl.text = "Score: \(totalScore)"
        chainLbl.text = "Chain: \(chainLength)"
        let mult = chainMultiplier(max(1, chainLength))
        multLbl.text  = "×\(String(format: "%.1f", mult))"
        if chainLength >= 3 {
            multLbl.fontColor = .flameRose
        } else {
            multLbl.fontColor = .nuggetGold
        }
    }

    // MARK: - Pop score label

    private func showPopScore(earned: Int, mult: Double, at pos: CGPoint) {
        let multStr = mult > 1.0 ? " ×\(String(format: "%.1f", mult))" : ""
        let lbl = SKLabelNode.brandLabel(
            text: "+\(earned)\(multStr)",
            fontSize: 15,
            weight: .bold,
            color: mult >= 2.0 ? .flameRose : .mintGlow
        )
        lbl.position  = pos + CGVector(dx: 0, dy: bubbleRadius + VaultLayout.brandPt(10))
        lbl.zPosition = 10
        addChild(lbl)
        lbl.run(.sequence([
            .group([
                .moveBy(x: 0, y: VaultLayout.brandPt(28), duration: 0.6),
                .sequence([.wait(forDuration: 0.3), .fadeOut(withDuration: 0.3)])
            ]),
            .removeFromParent()
        ]))
    }

    // MARK: - End game

    private func endGame() {
        guard !isGameOver else { return }
        isGameOver = true
        removeAction(forKey: "gameTimer")

        let coinsEarned = max(1, totalScore / 20)
        coffer.depositNuggets(coinsEarned)
        store.lifetimeTotalScore += totalScore

        VaultHaptic.brandSuccess()

        let dialog = CrestDialog(sceneSize: size)
        dialog.brandPresent(
            title: "Time's Up!",
            message: "Score: \(totalScore)\nBest Chain: \(bestChain)\nCoins Earned: 🪙 \(coinsEarned)",
            actions: [
                DialogAction(label: "Play Again", style: .flameRed, handler: { [weak self] in
                    guard let self else { return }
                    let scene = ChainTapScene(size: self.size)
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

    // MARK: - Helpers

    private var safeAreaInset: UIEdgeInsets {
        view?.safeAreaInsets ?? .zero
    }
}

private extension CGPoint {
    static func +(lhs: CGPoint, rhs: CGVector) -> CGPoint {
        CGPoint(x: lhs.x + rhs.dx, y: lhs.y + rhs.dy)
    }
}
