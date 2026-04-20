// GleamMenuScene.swift
// TapStop - Main menu: machine selection, game config, nav to achievements/history

import SpriteKit

final class GleamMenuScene: SKScene {

    // MARK: - State
    private let store  = ReliquaryStore.sharedVault
    private let coffer = NuggetCoffer.sharedCoffer

    private var selectedChamber: ChamberKind = .classicGem
    private var roundCount:       Int         = 10
    private var difficulty:       SpinDifficulty = .normal
    private var comboStakeOn:     Bool        = false

    // MARK: - UI nodes
    private var coinLabel:        SKLabelNode!
    private var machineCards:     [MachineCardNode] = []
    private var roundToggle:      MarqueeButton!
    private var diffToggle:       MarqueeButton!
    private var stakeToggle:      MarqueeButton!
    private var startButton:      MarqueeButton!
    private var detailPanel:      SKNode?

    // MARK: - Machine scroll state
    private var scrollContainer:    SKNode!
    private var scrollMinX:         CGFloat = 0
    private var scrollMaxX:         CGFloat = 0
    private var lastScrollTouchX:   CGFloat = 0
    private var scrollTouchStartX:  CGFloat = 0
    private var isScrollDragging:   Bool    = false
    private var machineCardRowY:    CGFloat = 0
    private var machineCardH:       CGFloat = 0
    private var machineCardW:       CGFloat = 0

    // MARK: - Scene lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        buildBackground()
        buildTopBar()
        buildTitle()
        buildMachineScroll()
        buildStartButton()
        buildConfigRow()
        buildBottomNav()
        refreshCoinLabel()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onCoinChanged),
            name: .nuggetBalanceChanged,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Background

    private func buildBackground() {
        let bgTex = GleamTextureForge.conjureGradient(
            colors: [
                UIColor(hexString: "#120720"),
                UIColor(hexString: "#2E0D5E"),
                UIColor(hexString: "#0B1740")
            ],
            size: size
        )
        let bg = SKSpriteNode(texture: bgTex, size: size)
        bg.position = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -10
        addChild(bg)

        // Subtle star particles
        spawnStarParticles()
    }

    private func spawnStarParticles() {
        for _ in 0..<40 {
            let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 1...2.5))
            star.fillColor   = SKColor(white: 1, alpha: CGFloat.random(in: 0.2...0.7))
            star.strokeColor = .clear
            star.position    = CGPoint(
                x: CGFloat.random(in: 0...size.width),
                y: CGFloat.random(in: 0...size.height)
            )
            addChild(star)
            let twinkle = SKAction.repeatForever(.sequence([
                .fadeAlpha(to: CGFloat.random(in: 0.1...0.4), duration: Double.random(in: 1...3)),
                .fadeAlpha(to: CGFloat.random(in: 0.5...0.9), duration: Double.random(in: 1...3))
            ]))
            star.run(twinkle)
        }
    }

    // MARK: - Top bar

    private func buildTopBar() {
        let barH = VaultLayout.brandPt(56)
        let barY = size.height - barH / 2 - safeAreaInset.top - VaultLayout.brandPt(8)

        // Coin icon + label
        let coinIcon = SKLabelNode(text: "🪙")
        coinIcon.fontSize = VaultLayout.brandPt(20)
        coinIcon.verticalAlignmentMode = .center
        coinIcon.position = CGPoint(x: VaultLayout.brandPt(22), y: barY - VaultLayout.brandPt(8))
        addChild(coinIcon)

        coinLabel = SKLabelNode.brandLabel(text: "0", fontSize: 18, weight: .bold, color: .nuggetGold)
        coinLabel.horizontalAlignmentMode = .left
        coinLabel.position = CGPoint(x: VaultLayout.brandPt(44), y: barY - VaultLayout.brandPt(8))
        addChild(coinLabel)
    }

    @objc private func onCoinChanged() {
        refreshCoinLabel()
    }

    private func refreshCoinLabel() {
        coinLabel?.text = "\(coffer.brandBalance)"
    }

    // MARK: - Title

    private func buildTitle() {
        let titleY = size.height - VaultLayout.brandPt(120) - safeAreaInset.top + VaultLayout.brandPt(50)

        let title = SKLabelNode.brandLabel(text: "TapStop Slots", fontSize: 30, weight: .bold)
        title.position = CGPoint(x: size.width / 2, y: titleY)
        addChild(title)

        let sub = SKLabelNode.brandLabel(
            text: "Master the reels • Beat the combo",
            fontSize: 13, color: .starDim
        )
        sub.position = CGPoint(x: size.width / 2, y: titleY - VaultLayout.brandPt(30))
        addChild(sub)

        // Mini-game mode row — subtitle bottom at -30, header at +24, so need -30-24-btnH/2-8 gap
        buildMiniGameRow(belowY: titleY - VaultLayout.brandPt(100))
    }

    // MARK: - Mini-game mode row

    private func buildMiniGameRow(belowY: CGFloat) {
        let btnW  = VaultLayout.brandPt(110)
        let btnH  = VaultLayout.brandPt(46)
        let gap   = VaultLayout.brandPt(8)
        let total = btnW * 3 + gap * 2
        let startX = (size.width - total) / 2 + btnW / 2

        let headerLbl = SKLabelNode.brandLabel(text: "MINI GAMES", fontSize: 10, weight: .bold, color: .starFaint)
        headerLbl.position = CGPoint(x: size.width / 2, y: belowY + VaultLayout.brandPt(24))
        addChild(headerLbl)
        headerLbl.isHidden = true

        let chainBtn = MarqueeButton(
            title: "Chain Tap",
            subtitle: "30s chain",
            size: CGSize(width: btnW, height: btnH),
            style: .mintFresh
        )
        chainBtn.position = CGPoint(x: startX, y: belowY)
        chainBtn.onTap    = { [weak self] in self?.launchChainTap() }
        addChild(chainBtn)

        let pokerBtn = MarqueeButton(
            title: "Sym Poker",
            subtitle: "5 rounds",
            size: CGSize(width: btnW, height: btnH),
            style: .nuggetGold
        )
        pokerBtn.position = CGPoint(x: startX + btnW + gap, y: belowY)
        pokerBtn.onTap    = { [weak self] in self?.launchSymbolPoker() }
        addChild(pokerBtn)

        let digBtn = MarqueeButton(
            title: "Sym Dig",
            subtitle: "28s dig",
            size: CGSize(width: btnW, height: btnH),
            style: .prismPurple
        )
        digBtn.position = CGPoint(x: startX + (btnW + gap) * 2, y: belowY)
        digBtn.onTap    = { [weak self] in self?.launchGlyphDig() }
        addChild(digBtn)
    }

    private func launchChainTap() {
        let scene = ChainTapScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.push(with: .left, duration: 0.35))
    }

    private func launchSymbolPoker() {
        let scene = SymbolPokerScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.push(with: .left, duration: 0.35))
    }

    private func launchGlyphDig() {
        let scene = GlyphDigScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.push(with: .left, duration: 0.35))
    }

    // MARK: - Machine scroll cards

    private func buildMachineScroll() {
        let chambers  = DrumChamber.catalogue
        let cardW     = VaultLayout.brandPt(100)
        let cardH     = VaultLayout.brandPt(140)
        let spacing   = VaultLayout.brandPt(12)
        let hPad      = VaultLayout.brandPt(14)
        let rowY      = size.height / 2 + VaultLayout.brandPt(30)

        machineCardRowY = rowY
        machineCardH    = cardH
        machineCardW    = cardW

        scrollContainer = SKNode()
        addChild(scrollContainer)

        machineCards.removeAll()

        for (i, chamber) in chambers.enumerated() {
            let x    = hPad + cardW / 2 + CGFloat(i) * (cardW + spacing)
            let card = MachineCardNode(chamber: chamber, size: CGSize(width: cardW, height: cardH))
            card.position = CGPoint(x: x, y: rowY)
            card.isUserInteractionEnabled = false   // scene handles scroll + tap
            card.onSelect = { [weak self] selected in self?.selectChamber(selected) }
            card.onUnlock = { [weak self] kind in self?.attemptUnlock(kind) }
            card.isUnlocked = store.isChamberUnlocked(chamber.chamberKind)
            scrollContainer.addChild(card)
            machineCards.append(card)
        }

        // Scroll bounds
        let totalW      = CGFloat(chambers.count) * cardW + CGFloat(chambers.count - 1) * spacing + hPad * 2
        scrollMaxX      = 0
        scrollMinX      = min(0, size.width - totalW)

        selectChamber(.classicGem)
    }

    private func selectChamber(_ kind: ChamberKind) {
        guard store.isChamberUnlocked(kind) else {
            attemptUnlock(kind)
            return
        }
        selectedChamber = kind
        for card in machineCards {
            card.brandSetSelected(card.chamberKind == kind)
        }
        updateDetailPanel()
    }

    private func attemptUnlock(_ kind: ChamberKind) {
        let chamber = DrumChamber.chamber(for: kind)
        guard chamber.unlockCost > 0 else { return }

        if coffer.canAfford(chamber.unlockCost) {
            let dialog = CrestDialog(sceneSize: size)
            dialog.brandPresent(
                title: "Unlock \(chamber.displayName)?",
                message: "Cost: 🪙 \(chamber.unlockCost)\n\(chamber.flavorText)",
                actions: [
                    DialogAction(label: "Unlock Now", style: .nuggetGold, handler: {
                        [weak self] in
                        if NuggetCoffer.sharedCoffer.purchaseChamber(kind) {
                            self?.refreshMachineCards()
                            self?.selectChamber(kind)
                        }
                    }),
                    DialogAction(label: "Cancel", style: .ghostOutline, handler: {})
                ],
                in: self
            )
        } else {
            let dialog = CrestDialog(sceneSize: size)
            dialog.brandPresent(
                title: "Not Enough Coins",
                message: "You need 🪙 \(chamber.unlockCost) to unlock \(chamber.displayName).\nKeep playing to earn more!",
                actions: [
                    DialogAction(label: "OK", style: .prismPurple, handler: {})
                ],
                in: self
            )
        }
    }

    private func refreshMachineCards() {
        for card in machineCards {
            card.isUnlocked = store.isChamberUnlocked(card.chamberKind)
            card.brandRefreshLock()
        }
    }

    // MARK: - Machine scroll touch handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let loc = touch.location(in: self)
        guard abs(loc.y - machineCardRowY) < machineCardH / 2 + VaultLayout.brandPt(8) else { return }
        lastScrollTouchX  = loc.x
        scrollTouchStartX = loc.x
        isScrollDragging  = false
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let loc = touch.location(in: self)
        guard abs(loc.y - machineCardRowY) < machineCardH / 2 + VaultLayout.brandPt(8) else { return }

        let dx = loc.x - lastScrollTouchX
        if abs(loc.x - scrollTouchStartX) > 6 { isScrollDragging = true }
        if isScrollDragging {
            var newX = scrollContainer.position.x + dx
            newX = max(scrollMinX, min(scrollMaxX, newX))
            scrollContainer.position.x = newX
            lastScrollTouchX = loc.x
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        if !isScrollDragging {
            // Treat as tap — find which card was hit
            let locInContainer = touch.location(in: scrollContainer)
            let halfW = machineCardW / 2
            let halfH = machineCardH / 2
            for card in machineCards {
                let cx = card.position.x
                let cy = card.position.y
                if abs(locInContainer.x - cx) < halfW && abs(locInContainer.y - cy) < halfH {
                    card.brandPulse()
                    if card.isUnlocked {
                        selectChamber(card.chamberKind)
                    } else {
                        attemptUnlock(card.chamberKind)
                    }
                    break
                }
            }
        }
        isScrollDragging = false
    }

    // MARK: - Detail panel under selected machine

    private func updateDetailPanel() {
        detailPanel?.removeFromParent()
        let chamber = DrumChamber.chamber(for: selectedChamber)
        let panelY  = size.height / 2 - VaultLayout.brandPt(82)
        let panelW  = size.width - VaultLayout.brandPt(32)
        let panelH  = VaultLayout.brandPt(52)

        let tex = GleamTextureForge.conjureRoundRect(
            size: CGSize(width: panelW, height: panelH),
            radius: VaultLayout.brandPt(14),
            fillColors: [UIColor(white: 1, alpha: 0.07)],
            strokeColor: UIColor(white: 1, alpha: 0.18),
            strokeWidth: 1
        )
        let panel = SKSpriteNode(texture: tex, size: CGSize(width: panelW, height: panelH))
        panel.position = CGPoint(x: size.width / 2, y: panelY)

        let lbl = SKLabelNode.brandLabel(text: chamber.flavorText, fontSize: 12, color: .starDim)
        lbl.numberOfLines = 2
        lbl.preferredMaxLayoutWidth = panelW - VaultLayout.brandPt(24)
        panel.addChild(lbl)

        addChild(panel)
        detailPanel = panel
        panel.brandFadeIn(duration: 0.2)
    }

    // MARK: - Config row (rounds / difficulty / combo stake)

    private func buildConfigRow() {
        let btnH  = VaultLayout.brandPt(44)
        // Anchor config row above the start button so it never overlaps
        // on short/compat windows (iPad compatibility mode).
        let startBtnTop = (startButton?.position.y ?? (size.height / 2)) + VaultLayout.brandPt(30)
        let rowY  = startBtnTop + VaultLayout.brandPt(15) + btnH / 2
        let btnW  = VaultLayout.brandPt(96)
        let gap   = VaultLayout.brandPt(8)
        let total = btnW * 3 + gap * 2
        let startX = (size.width - total) / 2 + btnW / 2

        roundToggle = MarqueeButton(
            title: "10 Rounds", size: CGSize(width: btnW, height: btnH), style: .prismPurple)
        roundToggle.position = CGPoint(x: startX, y: rowY)
        roundToggle.onTap = { [weak self] in self?.toggleRounds() }
        addChild(roundToggle)

        diffToggle = MarqueeButton(
            title: "Normal", size: CGSize(width: btnW, height: btnH), style: .prismPurple)
        diffToggle.position = CGPoint(x: startX + btnW + gap, y: rowY)
        diffToggle.onTap = { [weak self] in self?.cycleDifficulty() }
        addChild(diffToggle)

        stakeToggle = MarqueeButton(
            title: "Stake: OFF", size: CGSize(width: btnW, height: btnH), style: .ghostOutline)
        stakeToggle.position = CGPoint(x: startX + (btnW + gap) * 2, y: rowY)
        stakeToggle.onTap = { [weak self] in self?.toggleStake() }
        addChild(stakeToggle)
    }

    private func toggleRounds() {
        roundCount = roundCount == 10 ? 5 : 10
        roundToggle.brandUpdateTitle("\(roundCount) Rounds")
    }

    private func cycleDifficulty() {
        switch difficulty {
        case .gentle: difficulty = .normal;  diffToggle.brandUpdateTitle("Normal")
        case .normal: difficulty = .fierce;  diffToggle.brandUpdateTitle("Hard")
        case .fierce: difficulty = .gentle;  diffToggle.brandUpdateTitle("Easy")
        }
    }

    private func toggleStake() {
        comboStakeOn = !comboStakeOn
        stakeToggle.brandUpdateTitle(comboStakeOn ? "Stake: ON" : "Stake: OFF")
        stakeToggle.brandRestyle(comboStakeOn ? .flameRed : .ghostOutline)
    }

    // MARK: - Start button

    private func buildStartButton() {
        let btnW  = size.width - VaultLayout.brandPt(56)
        let btnH  = VaultLayout.brandPt(60)
        let btnY  = VaultLayout.brandPt(100) + safeAreaInset.bottom + VaultLayout.brandPt(60) - VaultLayout.brandPt(50)

        startButton = MarqueeButton(
            title: "SPIN IT!",
            size: CGSize(width: btnW, height: btnH),
            style: .flameRed
        )
        startButton.position = CGPoint(x: size.width / 2, y: btnY)
        startButton.onTap    = { [weak self] in self?.launchGame() }
        addChild(startButton)
    }

    private func launchGame() {
        var config        = SpinConfig()
        config.roundCount = roundCount
        config.difficulty = difficulty
        config.comboStakeMode = comboStakeOn
        config.chamberKind    = selectedChamber

        let transition = SKTransition.push(with: .left, duration: 0.35)
        let scene = VaultGameScene(size: size, config: config)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: transition)
    }

    // MARK: - Bottom nav

    private func buildBottomNav() {
        let navY  = VaultLayout.brandPt(40) + safeAreaInset.bottom
        let btnW  = VaultLayout.brandPt(108)
        let btnH  = VaultLayout.brandPt(40)
        let gap   = VaultLayout.brandPt(8)
        let total = btnW * 3 + gap * 2
        let startX = (size.width - total) / 2 + btnW / 2

        let trophyBtn = MarqueeButton(
            title: "🏆 Awards",
            size: CGSize(width: btnW, height: btnH), style: .ghostOutline)
        trophyBtn.position = CGPoint(x: startX, y: navY)
        trophyBtn.onTap    = { [weak self] in self?.openTrophyCabinet() }
        addChild(trophyBtn)

        let historyBtn = MarqueeButton(
            title: "📋 History",
            size: CGSize(width: btnW, height: btnH), style: .ghostOutline)
        historyBtn.position = CGPoint(x: startX + btnW + gap, y: navY)
        historyBtn.onTap    = { [weak self] in self?.openHistory() }
        addChild(historyBtn)

        let guideBtn = MarqueeButton(
            title: "📖 Guide",
            size: CGSize(width: btnW, height: btnH), style: .ghostOutline)
        guideBtn.position = CGPoint(x: startX + (btnW + gap) * 2, y: navY)
        guideBtn.onTap    = { [weak self] in self?.openGuide() }
        addChild(guideBtn)
    }

    private func openTrophyCabinet() {
        let scene = TrophyCabinetScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.push(with: .up, duration: 0.3))
    }

    private func openHistory() {
        let scene = ShardHistoryScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.push(with: .up, duration: 0.3))
    }

    private func openGuide() {
        let scene = GuideScene(size: size)
        scene.scaleMode = scaleMode
        view?.presentScene(scene, transition: SKTransition.push(with: .up, duration: 0.3))
    }

    // MARK: - Safe area helper

    private var safeAreaInset: UIEdgeInsets {
        view?.safeAreaInsets ?? .zero
    }
}

// MARK: - MachineCardNode

final class MachineCardNode: SKNode {

    var chamberKind: ChamberKind { chamber.chamberKind }
    var isUnlocked: Bool = true {
        didSet { brandRefreshLock() }
    }
    var onSelect: ((ChamberKind) -> Void)?
    var onUnlock: ((ChamberKind) -> Void)?

    private let chamber: DrumChamber
    private let cardSize: CGSize
    private var background:   SKSpriteNode!
    private var machineImage: SKSpriteNode!
    private var nameLabel:    SKLabelNode!
    private var lockOverlay:  SKNode!
    private var selectedRing: SKShapeNode!
    private var isSelected = false

    init(chamber: DrumChamber, size: CGSize) {
        self.chamber  = chamber
        self.cardSize = size
        super.init()
        isUserInteractionEnabled = true
        brandBuild()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func brandBuild() {
        let bgTex = GleamTextureForge.conjureRoundRect(
            size: cardSize,
            radius: VaultLayout.brandPt(16),
            fillColors: [UIColor(white: 1, alpha: 0.10), UIColor(white: 1, alpha: 0.05)],
            strokeColor: UIColor(white: 1, alpha: 0.20),
            strokeWidth: 1.2
        )
        background = SKSpriteNode(texture: bgTex, size: cardSize)
        addChild(background)

        // Machine image
        let imgSize = CGSize(width: cardSize.width - VaultLayout.brandPt(16),
                             height: cardSize.height - VaultLayout.brandPt(50))
        if let tex = SKTexture.safeTexture(named: chamber.assetKey) {
            machineImage = SKSpriteNode(texture: tex, size: imgSize)
        } else {
            machineImage = SKSpriteNode(color: .glassPane, size: imgSize)
        }
        machineImage.position = CGPoint(x: 0, y: VaultLayout.brandPt(12))
        addChild(machineImage)

        // Name
        nameLabel = SKLabelNode.brandLabel(
            text: chamber.displayName, fontSize: 11, weight: .bold)
        nameLabel.position = CGPoint(x: 0, y: -(cardSize.height / 2) + VaultLayout.brandPt(16))
        nameLabel.numberOfLines = 2
        nameLabel.preferredMaxLayoutWidth = cardSize.width - VaultLayout.brandPt(8)
        addChild(nameLabel)

        // Selected ring
        selectedRing = SKShapeNode(rectOf: CGSize(width: cardSize.width - 3,
                                                   height: cardSize.height - 3),
                                   cornerRadius: VaultLayout.brandPt(15))
        selectedRing.fillColor   = .clear
        selectedRing.strokeColor = .flameRose
        selectedRing.lineWidth   = 2.5
        selectedRing.glowWidth   = 6
        selectedRing.alpha       = 0
        addChild(selectedRing)

        // Lock overlay
        buildLockOverlay()
    }

    private func buildLockOverlay() {
        let overlay = SKNode()
        overlay.zPosition = 2   // above background(0), machineImage(0), nameLabel(0)

        let dim = SKSpriteNode(color: SKColor(white: 0, alpha: 0.72), size: cardSize)
        dim.position  = .zero
        dim.zPosition = 0
        overlay.addChild(dim)

        let cost = chamber.unlockCost

        // Lock icon — large, always above dim
        let lockIcon = SKLabelNode(text: "🔒")
        lockIcon.fontSize = VaultLayout.brandPt(26)
        lockIcon.verticalAlignmentMode   = .center
        lockIcon.horizontalAlignmentMode = .center
        lockIcon.position  = CGPoint(x: 0, y: VaultLayout.brandPt(10))
        lockIcon.zPosition = 1
        overlay.addChild(lockIcon)

        // Cost label — coin + number, always above dim
        let coinLbl = SKLabelNode.brandLabel(
            text: "🪙 \(cost)", fontSize: 14, weight: .bold, color: .nuggetGold)
        coinLbl.position  = CGPoint(x: 0, y: -VaultLayout.brandPt(16))
        coinLbl.zPosition = 1
        overlay.addChild(coinLbl)

        lockOverlay = overlay
        addChild(lockOverlay)
        lockOverlay.isHidden = isUnlocked
    }

    func brandRefreshLock() {
        lockOverlay.isHidden = isUnlocked
    }

    func brandSetSelected(_ selected: Bool) {
        isSelected = selected
        selectedRing.alpha = selected ? 1.0 : 0.0
        background.setScale(selected ? 1.04 : 1.0)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        brandPulse()
        if isUnlocked {
            onSelect?(chamber.chamberKind)
        } else {
            onUnlock?(chamber.chamberKind)
        }
    }
}
