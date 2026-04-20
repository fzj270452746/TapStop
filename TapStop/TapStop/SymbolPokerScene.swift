// SymbolPokerScene.swift
// TapStop - Symbol Poker: draw 5 symbols, swap up to 3, score by hand type

import SpriteKit

// MARK: - Poker hand rank

enum PokerHandRank: Int {
    case highCard     = 0
    case onePair      = 1
    case twoPair      = 2
    case threeOfAKind = 3
    case fullHouse    = 4
    case allSameFamily = 5
    case fiveOfAKind  = 6

    var displayName: String {
        switch self {
        case .highCard:      return "High Card"
        case .onePair:       return "One Pair"
        case .twoPair:       return "Two Pair"
        case .threeOfAKind:  return "Three of a Kind"
        case .fullHouse:     return "Full House"
        case .allSameFamily: return "Royal Family!"
        case .fiveOfAKind:   return "JACKPOT!"
        }
    }

    var scoreMultiplier: Double {
        switch self {
        case .highCard:      return 0.5
        case .onePair:       return 1.0
        case .twoPair:       return 1.8
        case .threeOfAKind:  return 2.5
        case .fullHouse:     return 4.0
        case .allSameFamily: return 6.0
        case .fiveOfAKind:   return 10.0
        }
    }

    var labelColor: SKColor {
        switch self {
        case .highCard, .onePair: return .starDim
        case .twoPair:            return .mintGlow
        case .threeOfAKind:       return .nuggetGold
        case .fullHouse:          return .flamePeach
        case .allSameFamily:      return .flameRose
        case .fiveOfAKind:        return .nuggetGold
        }
    }
}

// MARK: - Card slot node

private final class CardSlotNode: SKNode {

    let slotIndex: Int
    private(set) var token: GlyphToken?
    private(set) var isHeld = false

    private var cardBg:    SKSpriteNode!
    private var glyphNode: SKSpriteNode!
    private var valueLbl:  SKLabelNode!
    private var holdBadge: SKSpriteNode!
    private var holdLabel: SKLabelNode!
    private var selectRing: SKShapeNode!

    private let cardSize: CGSize

    init(index: Int, size: CGSize) {
        self.slotIndex = index
        self.cardSize  = size
        super.init()
        isUserInteractionEnabled = false
        brandBuild()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func brandBuild() {
        let bgTex = GleamTextureForge.conjureRoundRect(
            size: cardSize,
            radius: VaultLayout.brandPt(14),
            fillColors: [
                UIColor(white: 1, alpha: 0.12),
                UIColor(white: 1, alpha: 0.06)
            ],
            strokeColor: UIColor(white: 1, alpha: 0.25),
            strokeWidth: 1.5
        )
        cardBg = SKSpriteNode(texture: bgTex, size: cardSize)
        addChild(cardBg)

        let imgSize = CGSize(width: cardSize.width * 0.64, height: cardSize.width * 0.64)
        glyphNode = SKSpriteNode(texture: nil, size: imgSize)
        glyphNode.position = CGPoint(x: 0, y: VaultLayout.brandPt(8))
        addChild(glyphNode)

        valueLbl = SKLabelNode.brandLabel(text: "", fontSize: 12, weight: .bold, color: .nuggetGold)
        valueLbl.position = CGPoint(x: 0, y: -(cardSize.height / 2) + VaultLayout.brandPt(20))
        addChild(valueLbl)

        // HOLD badge
        let badgeSize = CGSize(width: cardSize.width - VaultLayout.brandPt(12), height: VaultLayout.brandPt(24))
        let badgeTex  = GleamTextureForge.conjureRoundRect(
            size: badgeSize, radius: VaultLayout.brandPt(6),
            fillColors: [UIColor(hexString: "#43E97B"), UIColor(hexString: "#1A8C4E")]
        )
        holdBadge = SKSpriteNode(texture: badgeTex, size: badgeSize)
        holdBadge.position = CGPoint(x: 0, y: cardSize.height / 2 - VaultLayout.brandPt(14))
        holdBadge.alpha    = 0
        addChild(holdBadge)

        holdLabel = SKLabelNode.brandLabel(text: "HOLD", fontSize: 11, weight: .bold)
        holdLabel.position  = .zero
        holdLabel.zPosition = 1
        holdBadge.addChild(holdLabel)

        // Select ring
        selectRing = SKShapeNode(rectOf: CGSize(width: cardSize.width - 2, height: cardSize.height - 2),
                                 cornerRadius: VaultLayout.brandPt(13))
        selectRing.fillColor   = .clear
        selectRing.strokeColor = .mintGlow
        selectRing.lineWidth   = 2
        selectRing.glowWidth   = 8
        selectRing.alpha       = 0
        addChild(selectRing)
    }

    func brandLoad(token: GlyphToken, animated: Bool) {
        self.token = token
        if let tex = SKTexture.safeTexture(named: token.assetKey) {
            glyphNode.texture = tex
        } else {
            glyphNode.color = .nuggetGold
            glyphNode.colorBlendFactor = 1
        }
        valueLbl.text = "\(token.shardValue) pts"

        if animated {
            glyphNode.setScale(0)
            glyphNode.run(.scale(to: 1, duration: 0.18))
        }
    }

    func brandToggleHold() {
        guard token != nil else { return }
        isHeld = !isHeld
        VaultHaptic.brandLight()
        holdBadge.alpha  = isHeld ? 1.0 : 0.0
        selectRing.alpha = isHeld ? 1.0 : 0.0
        let scale: CGFloat = isHeld ? 1.06 : 1.0
        run(.scale(to: scale, duration: 0.12))
    }

    func brandResetHold() {
        isHeld = false
        holdBadge.alpha  = 0
        selectRing.alpha = 0
        setScale(1.0)
    }
}

// MARK: - Symbol Poker scene

final class SymbolPokerScene: SKScene {

    // MARK: Config
    private let maxRounds = 5
    private let swapLimit  = 3
    private let cardW = VaultLayout.brandPt(62)
    private let cardH = VaultLayout.brandPt(96)

    // MARK: State
    private var cardSlots:     [CardSlotNode] = []
    private var currentHand:   [GlyphToken]   = []
    private var currentRound   = 1
    private var totalScore     = 0
    private var hasSwapped     = false
    private var swapsLeft      = 3
    private var phase: PokerPhase = .waitingForHold
    private var roundResults:  [(hand: String, score: Int)] = []

    private enum PokerPhase {
        case waitingForHold
        case waitingForConfirm
        case revealed
    }

    // MARK: HUD nodes
    private var roundLbl:   SKLabelNode!
    private var scoreLbl:   SKLabelNode!
    private var handLbl:    SKLabelNode!
    private var swapLbl:    SKLabelNode!
    private var actionBtn:  MarqueeButton!
    private var dealBtn:    MarqueeButton!
    private var swapHint:   SKLabelNode!

    private let coffer = NuggetCoffer.sharedCoffer
    private let store  = ReliquaryStore.sharedVault

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        buildBackground()
        buildHUD()
        buildCards()
        buildButtons()
        dealHand(animated: false)
    }

    // MARK: - Background

    private func buildBackground() {
        let bgTex = GleamTextureForge.conjureGradient(
            colors: [
                UIColor(hexString: "#0B1740"),
                UIColor(hexString: "#120720"),
                UIColor(hexString: "#2E0D5E")
            ],
            size: size
        )
        let bg = SKSpriteNode(texture: bgTex, size: size)
        bg.position  = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -10
        addChild(bg)

        for _ in 0..<30 {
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
        let titleLbl = SKLabelNode.brandLabel(text: "SYMBOL POKER", fontSize: 20, weight: .bold, color: .nuggetGold)
        titleLbl.position  = CGPoint(x: size.width / 2, y: topY)
        titleLbl.zPosition = 5
        addChild(titleLbl)

        // Round indicator
        roundLbl = SKLabelNode.brandLabel(text: "Round 1 / \(maxRounds)", fontSize: 13, color: .starDim)
        roundLbl.position  = CGPoint(x: size.width / 2, y: topY - VaultLayout.brandPt(30))
        roundLbl.zPosition = 5
        addChild(roundLbl)

        // Total score
        scoreLbl = SKLabelNode.brandLabel(text: "Total: 0", fontSize: 16, weight: .bold)
        scoreLbl.horizontalAlignmentMode = .right
        scoreLbl.position  = CGPoint(x: size.width - VaultLayout.brandPt(20), y: topY)
        scoreLbl.zPosition = 5
        addChild(scoreLbl)

        // Hand name
        handLbl = SKLabelNode.brandLabel(text: "", fontSize: 18, weight: .bold, color: .mintGlow)
        handLbl.position  = CGPoint(x: size.width / 2, y: size.height / 2 + VaultLayout.brandPt(80))
        handLbl.zPosition = 5
        addChild(handLbl)

        // Swaps left
        swapLbl = SKLabelNode.brandLabel(text: "Swaps left: \(swapLimit)", fontSize: 13, color: .starFaint)
        swapLbl.position  = CGPoint(x: size.width / 2, y: size.height / 2 - VaultLayout.brandPt(74))
        swapLbl.zPosition = 5
        addChild(swapLbl)

        // Tap hint
        swapHint = SKLabelNode.brandLabel(
            text: "Tap cards to HOLD, then press Draw to replace others",
            fontSize: 11, color: .starFaint
        )
        swapHint.numberOfLines = 2
        swapHint.preferredMaxLayoutWidth = size.width - VaultLayout.brandPt(40)
        swapHint.position  = CGPoint(x: size.width / 2, y: size.height / 2 - VaultLayout.brandPt(94))
        swapHint.zPosition = 5
        addChild(swapHint)
    }

    // MARK: - Cards layout

    private func buildCards() {
        let spacing   = VaultLayout.brandPt(8)
        let totalW    = cardW * 5 + spacing * 4
        let startX    = (size.width - totalW) / 2 + cardW / 2
        let cardY     = size.height / 2 + VaultLayout.brandPt(10)

        for i in 0..<5 {
            let slot = CardSlotNode(
                index: i,
                size: CGSize(width: cardW, height: cardH)
            )
            slot.position  = CGPoint(x: startX + CGFloat(i) * (cardW + spacing), y: cardY)
            slot.zPosition = 3
            addChild(slot)
            cardSlots.append(slot)
        }
    }

    // MARK: - Buttons

    private func buildButtons() {
        let btnW  = (size.width - VaultLayout.brandPt(56)) / 2
        let btnH  = VaultLayout.brandPt(56)
        let btnY  = safeAreaInset.bottom + VaultLayout.brandPt(110)
        let gap   = VaultLayout.brandPt(12)
        let leftX = VaultLayout.brandPt(28) + btnW / 2
        let rightX = leftX + btnW + gap

        dealBtn = MarqueeButton(
            title: "Draw",
            size: CGSize(width: btnW, height: btnH),
            style: .prismPurple
        )
        dealBtn.position  = CGPoint(x: leftX, y: btnY)
        dealBtn.zPosition = 10
        dealBtn.onTap     = { [weak self] in self?.onDrawTapped() }
        addChild(dealBtn)

        actionBtn = MarqueeButton(
            title: "Score Hand",
            size: CGSize(width: btnW, height: btnH),
            style: .flameRed
        )
        actionBtn.position  = CGPoint(x: rightX, y: btnY)
        actionBtn.zPosition = 10
        actionBtn.onTap     = { [weak self] in self?.onScoreTapped() }
        addChild(actionBtn)

        // Payout table button
        let payoutBtn = MarqueeButton(
            title: "Payouts",
            size: CGSize(width: size.width - VaultLayout.brandPt(56), height: VaultLayout.brandPt(36)),
            style: .ghostOutline
        )
        payoutBtn.position  = CGPoint(x: size.width / 2, y: safeAreaInset.bottom + VaultLayout.brandPt(46))
        payoutBtn.zPosition = 10
        payoutBtn.onTap     = { [weak self] in self?.showPayoutTable() }
        addChild(payoutBtn)
    }

    // MARK: - Game logic

    private func dealHand(animated: Bool) {
        currentHand = randomHand(count: 5)
        swapsLeft   = swapLimit
        hasSwapped  = false
        phase       = .waitingForHold

        for (i, slot) in cardSlots.enumerated() {
            slot.brandResetHold()
            slot.brandLoad(token: currentHand[i], animated: animated)
        }
        handLbl.text     = ""
        swapLbl.text     = "Swaps left: \(swapsLeft)"
        swapLbl.fontColor = .starFaint
        dealBtn.brandSetEnabled(true)
        dealBtn.brandUpdateTitle("Draw")
        actionBtn.brandUpdateTitle("Score Hand")
        refreshRoundLabel()
    }

    private func randomHand(count: Int) -> [GlyphToken] {
        var pool: [GlyphToken] = []
        for chamber in DrumChamber.catalogue.prefix(3) {
            pool.append(contentsOf: chamber.glyphRoster)
        }
        var hand: [GlyphToken] = []
        for _ in 0..<count {
            hand.append(pool.randomElement()!)
        }
        return hand
    }

    private func onDrawTapped() {
        guard phase == .waitingForHold && swapsLeft > 0 else { return }

        let heldIndices = Set(cardSlots.filter { $0.isHeld }.map { $0.slotIndex })
        var newHand = currentHand

        for i in 0..<5 where !heldIndices.contains(i) {
            let pool = buildPool()
            newHand[i] = pool.randomElement()!
            cardSlots[i].brandLoad(token: newHand[i], animated: true)
        }

        currentHand = newHand
        swapsLeft  -= 1
        hasSwapped  = true
        VaultHaptic.brandMedium()

        swapLbl.text     = "Swaps left: \(swapsLeft)"
        swapLbl.fontColor = swapsLeft == 0 ? .alertCrimson : .starFaint
        if swapsLeft == 0 { dealBtn.brandSetEnabled(false) }

        // Evaluate hand preview
        let rank = evaluateHand(currentHand)
        handLbl.text      = rank.displayName
        handLbl.fontColor = rank.labelColor
    }

    private func onScoreTapped() {
        guard phase == .waitingForHold else {
            if phase == .revealed { nextRound() }
            return
        }

        phase = .revealed
        let rank  = evaluateHand(currentHand)
        let base  = currentHand.reduce(0) { $0 + $1.shardValue }
        let score = max(0, Int(Double(base) * rank.scoreMultiplier))
        totalScore += score

        store.lifetimeTotalScore += score
        roundResults.append((hand: rank.displayName, score: score))

        handLbl.text      = rank.displayName
        handLbl.fontColor = rank.labelColor
        scoreLbl.text     = "Total: \(totalScore)"

        VaultHaptic.brandSuccess()
        showRoundResult(rank: rank, score: score)

        dealBtn.brandSetEnabled(false)
        actionBtn.brandUpdateTitle(currentRound < maxRounds ? "Next Round" : "Finish")
    }

    private func nextRound() {
        if currentRound >= maxRounds {
            endGame()
        } else {
            currentRound += 1
            dealHand(animated: true)
        }
        phase = .waitingForHold
    }

    private func buildPool() -> [GlyphToken] {
        var pool: [GlyphToken] = []
        for chamber in DrumChamber.catalogue.prefix(3) {
            pool.append(contentsOf: chamber.glyphRoster)
        }
        return pool
    }

    private func evaluateHand(_ hand: [GlyphToken]) -> PokerHandRank {
        let kinds     = hand.map { $0.shardKind }
        let families  = hand.map { familyOf($0) }
        let kindCounts = Dictionary(grouping: kinds, by: { $0 }).mapValues { $0.count }

        let allSameKind   = kindCounts.values.max() == 5
        let allSameFamily = Set(families).count == 1

        if allSameKind   { return .fiveOfAKind }
        if allSameFamily { return .allSameFamily }

        let counts = kindCounts.values.sorted(by: >)
        if counts[0] == 3 && counts.count > 1 && counts[1] == 2 { return .fullHouse }
        if counts[0] == 3 { return .threeOfAKind }
        if counts.filter({ $0 == 2 }).count == 2 { return .twoPair }
        if counts[0] == 2 { return .onePair }
        return .highCard
    }

    private func familyOf(_ token: GlyphToken) -> Int {
        switch token.shardKind {
        case .gemRuby, .gemSapphire, .gemDiamond, .gemAmber: return 0
        case .fruitCherry, .fruitLemon, .fruitOrange, .fruitWatermelon: return 1
        default: return 2
        }
    }

    // MARK: - Round result popup

    private func showRoundResult(rank: PokerHandRank, score: Int) {
        let multStr = String(format: "×%.1f", rank.scoreMultiplier)
        let lbl = SKLabelNode.brandLabel(
            text: "\(rank.displayName)  \(multStr)  +\(score)",
            fontSize: 16, weight: .bold, color: rank.labelColor
        )
        lbl.position  = CGPoint(x: size.width / 2, y: size.height / 2 + VaultLayout.brandPt(116))
        lbl.zPosition = 20
        lbl.alpha     = 0
        addChild(lbl)
        lbl.run(.sequence([
            .fadeIn(withDuration: 0.2),
            .wait(forDuration: 1.8),
            .fadeOut(withDuration: 0.3),
            .removeFromParent()
        ]))
    }

    // MARK: - Payout table

    private func showPayoutTable() {
        let ranks: [PokerHandRank] = [.fiveOfAKind, .allSameFamily, .fullHouse,
                                      .threeOfAKind, .twoPair, .onePair, .highCard]
        let lines = ranks.map { r in
            "\(r.displayName)  ×\(String(format: "%.1f", r.scoreMultiplier))"
        }.joined(separator: "\n")

        let dialog = CrestDialog(sceneSize: size)
        dialog.brandPresent(
            title: "Payout Table",
            message: lines,
            actions: [DialogAction(label: "OK", style: .prismPurple, handler: {})],
            in: self
        )
    }

    // MARK: - End game

    private func endGame() {
        let coinsEarned = max(1, totalScore / 15)
        coffer.depositNuggets(coinsEarned)

        let summary = roundResults.enumerated()
            .map { "R\($0.offset + 1): \($0.element.hand) +\($0.element.score)" }
            .joined(separator: "\n")

        let dialog = CrestDialog(sceneSize: size)
        dialog.brandPresent(
            title: "Game Over!",
            message: "Final Score: \(totalScore)\nCoins Earned: 🪙 \(coinsEarned)\n\n\(summary)",
            actions: [
                DialogAction(label: "Play Again", style: .flameRed, handler: { [weak self] in
                    guard let self else { return }
                    let scene = SymbolPokerScene(size: self.size)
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

    // MARK: - Touch (card hold toggles)

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard phase == .waitingForHold else { return }
        guard let touch = touches.first else { return }
        let loc = touch.location(in: self)

        for slot in cardSlots {
            let dx = abs(slot.position.x - loc.x)
            let dy = abs(slot.position.y - loc.y)
            if dx < cardW / 2 + 6 && dy < cardH / 2 + 6 {
                slot.brandToggleHold()
                let rank = evaluateHand(currentHand)
                handLbl.text      = rank.displayName
                handLbl.fontColor = rank.labelColor
                return
            }
        }
    }

    // MARK: - Helpers

    private func refreshRoundLabel() {
        roundLbl.text = "Round \(currentRound) / \(maxRounds)"
    }

    private var safeAreaInset: UIEdgeInsets {
        view?.safeAreaInsets ?? .zero
    }
}
