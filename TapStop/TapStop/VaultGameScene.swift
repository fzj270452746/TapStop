// VaultGameScene.swift
// TapStop - Core gameplay: 3 reels, spin/stop, scoring

import SpriteKit

final class VaultGameScene: SKScene, SpinDrumDelegate {

    // MARK: - Config & state
    private var config:  SpinConfig
    private let chamber: DrumChamber

    private var currentRound:    Int = 1
    private var totalScore:      Int = 0
    private var comboCount:      Int = 0
    private var maxCombo:        Int = 0
    private var roundRecords:    [RoundRecord] = []
    private var nextStopIndex:   Int = 0          // which reel to stop next (0,1,2)
    private var spinStartTime:   Date?
    private var isFreeSpin:      Bool = false

    // MARK: - UI nodes
    private var drums:         [SpinDrum] = []
    private var spinButton:    MarqueeButton!
    private var scoreLabel:    SKLabelNode!
    private var comboLabel:    SKLabelNode!
    private var roundLabel:    SKLabelNode!
    private var comboBar:      SKShapeNode!
    private var comboBarFill:  SKShapeNode!
    private var scorePanel:    SKSpriteNode!
    private var stopOrderIndicators: [SKShapeNode] = []

    // MARK: - Init

    init(size: CGSize, config: SpinConfig) {
        self.config  = config
        self.chamber = DrumChamber.chamber(for: config.chamberKind)
        self.comboCount = VaultOracle.initialComboCount(boon: config.fateWheelBoon)
        super.init(size: size)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Scene lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        buildBackground()
        buildHUD()
        buildReels()
        buildSpinButton()
        buildStopOrderIndicators()
        updateHUD()

        if config.chamberKind == .wheelOfFate && config.fateWheelBoon == nil {
            showFateWheel()
        }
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

    // MARK: - HUD

    private func buildHUD() {
        let panelH  = VaultLayout.brandPt(80)
        let safeTop = (view?.safeAreaInsets.top ?? 0)
        let panelY  = size.height - safeTop - panelH / 2 - VaultLayout.brandPt(8)

        let panelTex = GleamTextureForge.conjureRoundRect(
            size: CGSize(width: size.width - VaultLayout.brandPt(24), height: panelH),
            radius: VaultLayout.brandPt(16),
            fillColors: [UIColor(white: 1, alpha: 0.09)],
            strokeColor: UIColor(white: 1, alpha: 0.18),
            strokeWidth: 1
        )
        scorePanel = SKSpriteNode(texture: panelTex,
                                  size: CGSize(width: size.width - VaultLayout.brandPt(24), height: panelH))
        scorePanel.position = CGPoint(x: size.width / 2, y: panelY)
        addChild(scorePanel)

        let panelW = size.width - VaultLayout.brandPt(24)

        // Back button — top-left of panel
        let backBtn = MarqueeButton(title: "← Menu",
                                    size: CGSize(width: VaultLayout.brandPt(80), height: VaultLayout.brandPt(30)),
                                    style: .ghostOutline)
        backBtn.position = CGPoint(x: -panelW / 2 + VaultLayout.brandPt(48),
                                   y: VaultLayout.brandPt(20))
        backBtn.onTap    = { [weak self] in self?.confirmQuit() }
        scorePanel.addChild(backBtn)

        // Round counter — top row, right of back button
        roundLabel = SKLabelNode.brandLabel(text: "Round 1/\(config.roundCount)", fontSize: 13, color: .starDim)
        roundLabel.position = CGPoint(x: VaultLayout.brandPt(30), y: VaultLayout.brandPt(20))
        scorePanel.addChild(roundLabel)

        // Score — bottom row, left-center
        scoreLabel = SKLabelNode.brandLabel(text: "Score: 0", fontSize: 17, weight: .bold, color: .white)
        scoreLabel.position = CGPoint(x: -VaultLayout.brandPt(20), y: -VaultLayout.brandPt(12))
        scorePanel.addChild(scoreLabel)

        // Combo — bottom row, right side
        comboLabel = SKLabelNode.brandLabel(text: "×1.0", fontSize: 15, weight: .bold, color: .nuggetGold)
        comboLabel.position = CGPoint(x: VaultLayout.brandPt(72), y: -VaultLayout.brandPt(12))
        scorePanel.addChild(comboLabel)
    }

    // MARK: - Reels

    private func buildReels() {
        let drumW   = VaultLayout.brandPt(105)
        let drumH   = VaultLayout.brandPt(130)
        let spacing = VaultLayout.brandPt(12)
        let total   = drumW * 3 + spacing * 2
        let startX  = (size.width - total) / 2 + drumW / 2
        let drumY   = size.height / 2 + VaultLayout.brandPt(30)

        for i in 0..<3 {
            let drum = SpinDrum(index: i, size: CGSize(width: drumW, height: drumH))
            drum.position     = CGPoint(x: startX + CGFloat(i) * (drumW + spacing), y: drumY)
            drum.haltDelegate = self
            drum.brandConfigure(glyphs: chamber.glyphRoster, interval: config.difficulty.flipInterval)
            addChild(drum)
            drums.append(drum)
        }

        // Reel numbers — placed well below the drum bottom (drumH/2 = 65pt below center)
        for i in 0..<3 {
            let numLbl = SKLabelNode.brandLabel(text: "#\(i+1)", fontSize: 11, color: .starFaint)
            numLbl.position = CGPoint(x: drums[i].position.x,
                                      y: drums[i].position.y - VaultLayout.brandPt(88))
            addChild(numLbl)
        }
    }

    // MARK: - Stop order indicators (dots below reels)

    private func buildStopOrderIndicators() {
        stopOrderIndicators.removeAll()
        let dotR: CGFloat = VaultLayout.brandPt(5)
        let drumY = drums.first?.position.y ?? (size.height / 2)

        for i in 0..<3 {
            let dot = SKShapeNode(circleOfRadius: dotR)
            dot.fillColor   = .starFaint
            dot.strokeColor = .clear
            // Place dots 78pt below reel center (drum half-height=65pt, 13pt clearance)
            dot.position    = CGPoint(x: drums[i].position.x, y: drumY - VaultLayout.brandPt(78))
            addChild(dot)
            stopOrderIndicators.append(dot)
        }
    }

    private func refreshStopIndicators() {
        for (i, dot) in stopOrderIndicators.enumerated() {
            if i < nextStopIndex {
                dot.fillColor = .mintGlow
            } else if i == nextStopIndex {
                dot.fillColor = .flameRose
                dot.run(.repeatForever(.sequence([
                    .scale(to: 1.4, duration: 0.3),
                    .scale(to: 1.0, duration: 0.3)
                ])), withKey: "activeDot")
            } else {
                dot.removeAction(forKey: "activeDot")
                dot.setScale(1.0)
                dot.fillColor = .starFaint
            }
        }
    }

    // MARK: - Spin button

    private func buildSpinButton() {
        let safeBot = view?.safeAreaInsets.bottom ?? 0
        let btnW    = size.width - VaultLayout.brandPt(56)
        let btnH    = VaultLayout.brandPt(64)
        let btnY    = safeBot + btnH / 2 + VaultLayout.brandPt(24)

        spinButton = MarqueeButton(
            title: "TAP TO SPIN",
            size: CGSize(width: btnW, height: btnH),
            style: .flameRed
        )
        spinButton.position = CGPoint(x: size.width / 2, y: btnY)
        spinButton.onTap    = { [weak self] in self?.onSpinButtonTap() }
        addChild(spinButton)
    }

    // MARK: - Spin button tap handler

    private func onSpinButtonTap() {
        let allIdle   = drums.allSatisfy { $0.drumState == .idle }
        let allHalted = drums.allSatisfy { $0.drumState == .halted }

        if allIdle || allHalted {
            beginSpin()
        } else if drums[nextStopIndex].drumState == .spinning {
            stopNextReel()
        }
    }

    // MARK: - Touch on reels

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let loc = touch.location(in: self)

        for (i, drum) in drums.enumerated() {
            if drum.contains(loc) && drum.drumState == .spinning && i == nextStopIndex {
                stopNextReel()
                return
            }
        }
    }

    // MARK: - Spin logic

    private func beginSpin() {
        nextStopIndex = 0
        spinStartTime = Date()

        drums.forEach { $0.brandReset() }
        drums.forEach { $0.beginSpinning() }
        drums[0].brandActivate()

        spinButton.brandUpdateTitle("TAP REEL #1")
        spinButton.brandRestyle(.prismPurple)
        refreshStopIndicators()
    }

    private func stopNextReel() {
        guard nextStopIndex < 3 else { return }
        drums[nextStopIndex].brandDeactivate()
        drums[nextStopIndex].requestHalt()
    }

    // MARK: - SpinDrumDelegate

    func drumDidHalt(_ drum: SpinDrum, glyph: GlyphToken) {
        let stoppedIndex = drum.drumIndex
        nextStopIndex = stoppedIndex + 1

        if nextStopIndex < 3 {
            drums[nextStopIndex].brandActivate()
            spinButton.brandUpdateTitle("TAP REEL #\(nextStopIndex + 1)")
            refreshStopIndicators()
        } else {
            // All 3 reels halted
            let elapsed = spinStartTime.map { Date().timeIntervalSince($0) } ?? 99
            spinButton.brandSetEnabled(false)
            stopOrderIndicators.forEach { $0.removeAction(forKey: "activeDot") }

            run(.wait(forDuration: 0.35)) { [weak self] in
                self?.resolveRound(stoppedInSecs: elapsed)
            }
        }
    }

    // MARK: - Round resolution

    private func resolveRound(stoppedInSecs: TimeInterval) {
        let glyphs = drums.compactMap { $0.lockedGlyph }
        guard glyphs.count == 3 else { return }

        let verdict = VaultOracle.tallyRound(
            glyphs:       glyphs,
            comboCount:   comboCount,
            config:       config,
            chamber:      chamber,
            stoppedInSecs: stoppedInSecs
        )

        comboCount   = verdict.newComboCount
        maxCombo     = max(maxCombo, comboCount)
        totalScore  += verdict.roundTotal

        let record = RoundRecord(
            roundIndex:    currentRound,
            glyphs:        glyphs,
            baseScore:     verdict.baseScore,
            comboAt:       comboCount,
            comboMult:     verdict.comboMult,
            diffMult:      verdict.diffMult,
            bonusScore:    verdict.bonusScore,
            penalty:       verdict.penalty,
            roundTotal:    verdict.roundTotal,
            stoppedInSecs: stoppedInSecs
        )
        roundRecords.append(record)

        animateScoreChange(verdict: verdict)

        // Moon blessing popup
        if verdict.moonBlessingPts > 0 {
            let dialog = CrestDialog(sceneSize: size)
            dialog.brandPresentMoonBlessing(pts: verdict.moonBlessingPts, in: self) { [weak self] in
                self?.afterRoundResolve(verdict: verdict)
            }
        } else {
            run(.wait(forDuration: 0.6)) { [weak self] in
                self?.afterRoundResolve(verdict: verdict)
            }
        }
    }

    private func afterRoundResolve(verdict: OracleVerdict) {
        updateHUD()

        // Mid-session achievement check
        if let lastRound = roundRecords.last {
            let midTrophies = TrophySanctum.sharedSanctum.evaluateRoundAchievements(
                config: config,
                round:  lastRound,
                maxComboSoFar: maxCombo
            )
            for (i, trophy) in midTrophies.enumerated() {
                let delay = Double(i) * 2.2
                run(.wait(forDuration: delay)) { [weak self] in
                    guard let self = self else { return }
                    VaultToast.brandShow(
                        message: "🏆 \(trophy.brandTitle) 解锁！+\(trophy.coinReward)🪙",
                        in: self,
                        duration: 2.5
                    )
                }
            }
        }

        // Free spin check
        if verdict.isFreeSpin {
            VaultToast.brandShow(message: "🐉 Free Re-Spin!", in: self)
            run(.wait(forDuration: 1.0)) { [weak self] in
                self?.beginFreeSpin()
            }
            return
        }

        // Check if session ends
        let isLastRound = currentRound >= config.roundCount
        if isLastRound {
            run(.wait(forDuration: 0.8)) { [weak self] in
                self?.endSession()
            }
        } else {
            currentRound += 1
            run(.wait(forDuration: 0.3)) { [weak self] in
                self?.resetForNextRound()
            }
        }
    }

    private func beginFreeSpin() {
        // Free spin doesn't increment round
        drums.forEach { $0.brandReset() }
        drums.forEach { $0.beginSpinning() }
        nextStopIndex = 0
        drums[0].brandActivate()
        spinStartTime = Date()
        spinButton.brandUpdateTitle("TAP REEL #1")
        spinButton.brandRestyle(.prismPurple)
        spinButton.brandSetEnabled(true)
        refreshStopIndicators()
    }

    private func resetForNextRound() {
        drums.forEach { $0.brandReset() }
        nextStopIndex = 0
        spinButton.brandUpdateTitle("TAP TO SPIN")
        spinButton.brandRestyle(.flameRed)
        spinButton.brandSetEnabled(true)
        for dot in stopOrderIndicators {
            dot.removeAction(forKey: "activeDot")
            dot.setScale(1.0)
            dot.fillColor = .starFaint
        }
        updateHUD()
    }

    // MARK: - Score animation

    private func animateScoreChange(verdict: OracleVerdict) {
        // Flash reel backgrounds based on match
        let flashColor: SKColor
        switch verdict.matchType {
        case .tripleMatch: flashColor = .nuggetGold
        case .pairMatch:   flashColor = .mintGlow
        case .noMatch:     flashColor = .alertCrimson
        }

        // Score popup
        let popupText: String
        if verdict.roundTotal > 0 {
            popupText = "+\(verdict.roundTotal)"
        } else if verdict.penalty > 0 {
            popupText = "-\(verdict.penalty)"
        } else {
            popupText = "Miss!"
        }

        let popup = SKLabelNode.brandLabel(
            text: popupText,
            fontSize: 28,
            weight: .bold,
            color: verdict.roundTotal > 0 ? .nuggetGold : .alertCrimson
        )
        popup.position = CGPoint(x: size.width / 2, y: size.height / 2 + VaultLayout.brandPt(140))
        popup.zPosition = 50
        addChild(popup)

        popup.run(.sequence([
            .group([
                .moveBy(x: 0, y: VaultLayout.brandPt(60), duration: 0.7),
                .sequence([.wait(forDuration: 0.3), .fadeOut(withDuration: 0.4)])
            ]),
            .removeFromParent()
        ]))

        // Combo streak flash
        if verdict.matchType == .tripleMatch {
            VaultHaptic.brandSuccess()
            showMatchFlash(color: flashColor)
        } else if verdict.matchType == .noMatch && comboCount == 0 {
            VaultHaptic.brandWarning()
        }

        // Combo label color based on multiplier
        let mult = verdict.comboMult
        let multColor: SKColor = mult >= 3.0 ? .flameRose
                               : mult >= 2.0 ? .nuggetGold
                               : mult >= 1.5 ? .mintGlow
                               : .starDim
        comboLabel.fontColor = multColor
    }

    private func showMatchFlash(color: SKColor) {
        let flash = SKSpriteNode(color: color, size: size)
        flash.position  = CGPoint(x: size.width / 2, y: size.height / 2)
        flash.alpha     = 0.18
        flash.zPosition = 40
        addChild(flash)
        flash.run(.sequence([
            .fadeOut(withDuration: 0.3),
            .removeFromParent()
        ]))
    }

    // MARK: - HUD update

    private func updateHUD() {
        roundLabel?.text  = "Round \(currentRound) / \(config.roundCount)"
        scoreLabel?.text  = "Score: \(totalScore)"
        let mult = VaultOracle.brandComboMult(comboCount: comboCount, chamber: chamber,
                                              boon: config.fateWheelBoon)
        comboLabel?.text  = "×\(String(format: "%.1f", mult))"
        if comboCount > 0 {
            comboLabel?.text = "🔥 \(comboCount)  ×\(String(format: "%.1f", mult))"
        }
    }

    // MARK: - End session

    private func endSession() {
        let ledger = SpinLedger.from(config: config, totalScore: totalScore, maxCombo: maxCombo)
        ReliquaryStore.sharedVault.appendSessionLedger(ledger)
        NuggetCoffer.sharedCoffer.depositNuggets(ledger.earnedCoins)

        let newTrophies = TrophySanctum.sharedSanctum.evaluateAfterSession(
            config: config,
            rounds: roundRecords,
            sessionScore: totalScore,
            maxCombo: maxCombo
        )

        let resultScene = CrestResultScene(
            size:        size,
            totalScore:  totalScore,
            maxCombo:    maxCombo,
            coins:       ledger.earnedCoins,
            rounds:      roundRecords,
            newTrophies: newTrophies
        )
        resultScene.scaleMode = scaleMode
        view?.presentScene(resultScene, transition: SKTransition.fade(with: .black, duration: 0.4))
    }

    // MARK: - Quit confirm

    private func confirmQuit() {
        let dialog = CrestDialog(sceneSize: size)
        dialog.brandPresent(
            title: "Quit Game?",
            message: "Your current progress will be lost.",
            actions: [
                DialogAction(label: "Quit", style: .flameRed, handler: { [weak self] in
                    let menu = GleamMenuScene(size: self?.size ?? UIScreen.main.bounds.size)
                    menu.scaleMode = self?.scaleMode ?? .resizeFill
                    self?.view?.presentScene(menu, transition: SKTransition.push(with: .right, duration: 0.35))
                }),
                DialogAction(label: "Keep Playing", style: .prismPurple, handler: {})
            ],
            in: self
        )
    }

    // MARK: - Fate wheel (machine 6)

    private func showFateWheel() {
        let dialog = CrestDialog(sceneSize: size)
        let boons  = FateWheelBoon.allCases

        // Temporarily disable user interaction
        spinButton.brandSetEnabled(false)

        dialog.brandPresentFateWheel(boons: boons, in: self) { [weak self] boon in
            guard let self = self else { return }
            TrophySanctum.sharedSanctum.recordFateWheelUse()
            self.config.fateWheelBoon = boon
            self.comboCount = VaultOracle.initialComboCount(boon: boon)
            VaultToast.brandShow(message: "✦ \(boon.rawValue) ✦", in: self, duration: 3.0)
            self.spinButton.brandSetEnabled(true)
        }
    }
}

