// CrestDialog.swift
// TapStop - Custom in-scene dialog overlay (replaces all UIAlertController usage)

import SpriteKit

// MARK: - Dialog button config

struct DialogAction {
    let label:  String
    let style:  MarqueeStyle
    let handler: () -> Void
}

// MARK: - CrestDialog node

final class CrestDialog: SKNode {

    private let sceneSize: CGSize
    private var dimOverlay: SKSpriteNode!
    private var cardNode:   SKSpriteNode!

    // MARK: - Init

    init(sceneSize: CGSize) {
        self.sceneSize = sceneSize
        super.init()
        zPosition = 100
        isUserInteractionEnabled = true
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Present a standard message dialog

    func brandPresent(
        title: String,
        message: String,
        actions: [DialogAction],
        in parent: SKNode
    ) {
        buildDim()
        let cardW     = min(sceneSize.width - VaultLayout.brandPt(48), VaultLayout.brandPt(320))
        let rowH      = VaultLayout.brandPt(52)
        let lineCount = CGFloat(message.components(separatedBy: "\n").count)
        let msgHeight = VaultLayout.brandPt(18) * lineCount
        // cardH: top pad(24) + title(28) + gap(12) + msg + gap(12) + divider(1) + gap(14) + buttons + bottom pad(20)
        let cardH = VaultLayout.brandPt(111) + msgHeight +
                    CGFloat(actions.count) * (rowH + VaultLayout.brandPt(10))

        buildCard(width: cardW, height: cardH)

        // yOffset tracks the TOP of the next element (Y increases upward in SpriteKit)
        var yOffset = cardH / 2 - VaultLayout.brandPt(24)

        // Title — center it at yOffset - titleH/2
        let titleH = VaultLayout.brandPt(28)
        let titleLbl = SKLabelNode.brandLabel(text: title, fontSize: 20, weight: .bold)
        titleLbl.position  = CGPoint(x: 0, y: yOffset - titleH / 2)
        titleLbl.zPosition = 1
        titleLbl.numberOfLines = 1
        titleLbl.preferredMaxLayoutWidth = cardW - VaultLayout.brandPt(32)
        cardNode.addChild(titleLbl)
        yOffset -= titleH + VaultLayout.brandPt(12)

        // Message — center it within its height block
        let msgLbl = SKLabelNode.brandLabel(text: message, fontSize: 14, color: .starDim)
        msgLbl.numberOfLines = 0
        msgLbl.preferredMaxLayoutWidth = cardW - VaultLayout.brandPt(32)
        msgLbl.position  = CGPoint(x: 0, y: yOffset - msgHeight / 2)
        msgLbl.zPosition = 1
        cardNode.addChild(msgLbl)
        yOffset -= msgHeight + VaultLayout.brandPt(12)

        // Divider line
        let divider = SKShapeNode(rectOf: CGSize(width: cardW - VaultLayout.brandPt(32), height: 0.75))
        divider.fillColor   = .glassBorder
        divider.strokeColor = .clear
        divider.position    = CGPoint(x: 0, y: yOffset)
        divider.zPosition   = 1
        cardNode.addChild(divider)
        yOffset -= VaultLayout.brandPt(14)

        // Action buttons
        for action in actions {
            let btn = MarqueeButton(
                title: action.label,
                size: CGSize(width: cardW - VaultLayout.brandPt(32), height: rowH),
                style: action.style
            )
            btn.position  = CGPoint(x: 0, y: yOffset - rowH / 2)
            btn.zPosition = 1
            btn.onTap = { [weak self] in
                self?.brandDismiss()
                action.handler()
            }
            cardNode.addChild(btn)
            yOffset -= rowH + VaultLayout.brandPt(10)
        }

        parent.addChild(self)
        brandAnimateIn()
    }

    // MARK: - Present fate wheel spinner (machine 6)

    func brandPresentFateWheel(boons: [FateWheelBoon], in parent: SKNode, completion: @escaping (FateWheelBoon) -> Void) {
        buildDim()
        let cardW = min(sceneSize.width - VaultLayout.brandPt(32), VaultLayout.brandPt(340))
        let cardH = VaultLayout.brandPt(380)
        buildCard(width: cardW, height: cardH)

        let titleLbl = SKLabelNode.brandLabel(text: "✦  FATE WHEEL  ✦", fontSize: 18, weight: .bold, color: .nuggetGold)
        titleLbl.position  = CGPoint(x: 0, y: cardH / 2 - VaultLayout.brandPt(34))
        titleLbl.zPosition = 1
        cardNode.addChild(titleLbl)

        // Wheel container
        let wheelSize = VaultLayout.brandPt(180)
        let wheelBg = SKShapeNode(circleOfRadius: wheelSize / 2)
        wheelBg.fillColor   = .glassPane
        wheelBg.strokeColor = .nuggetGold
        wheelBg.lineWidth   = 2
        wheelBg.position    = CGPoint(x: 0, y: VaultLayout.brandPt(10))
        wheelBg.zPosition   = 1
        cardNode.addChild(wheelBg)

        // Boon labels on wheel
        let boonCount   = boons.count
        let angleStep   = CGFloat.pi * 2 / CGFloat(boonCount)
        let textRadius  = wheelSize * 0.33

        for (i, boon) in boons.enumerated() {
            let angle     = angleStep * CGFloat(i) - .pi / 2
            let lbl = SKLabelNode.brandLabel(text: boon.rawValue, fontSize: 9, weight: .regular, color: .white)
            lbl.position  = CGPoint(
                x: cos(angle) * textRadius,
                y: sin(angle) * textRadius
            )
            lbl.numberOfLines = 2
            lbl.preferredMaxLayoutWidth = textRadius * 1.4
            wheelBg.addChild(lbl)
        }

        // Spin & reveal
        let chosen = boons.randomElement()!
        let spinAction = SKAction.sequence([
            SKAction.rotate(byAngle: CGFloat.pi * 6, duration: 1.8),
            SKAction.wait(forDuration: 0.3)
        ])
        wheelBg.run(spinAction)

        let resultLbl = SKLabelNode.brandLabel(text: "✦  \(chosen.rawValue)  ✦", fontSize: 15, weight: .bold, color: .mintGlow)
        resultLbl.position  = CGPoint(x: 0, y: -(cardH / 2) + VaultLayout.brandPt(80))
        resultLbl.zPosition = 1
        resultLbl.alpha = 0
        cardNode.addChild(resultLbl)

        let tapBtn = MarqueeButton(title: "Claim Boon!", size: CGSize(width: cardW - VaultLayout.brandPt(40), height: VaultLayout.brandPt(48)), style: .nuggetGold)
        tapBtn.position  = CGPoint(x: 0, y: -(cardH / 2) + VaultLayout.brandPt(30))
        tapBtn.zPosition = 1
        tapBtn.alpha = 0
        tapBtn.onTap = { [weak self] in
            self?.brandDismiss()
            completion(chosen)
        }
        cardNode.addChild(tapBtn)

        run(.sequence([
            .wait(forDuration: 2.1),
            .run {
                resultLbl.run(.fadeIn(withDuration: 0.4))
                tapBtn.run(.fadeIn(withDuration: 0.4))
            }
        ]))

        parent.addChild(self)
        brandAnimateIn()
    }

    // MARK: - Present moon blessing notification

    func brandPresentMoonBlessing(pts: Int, in parent: SKNode, completion: @escaping () -> Void) {
        buildDim()
        let cardW = min(sceneSize.width - VaultLayout.brandPt(64), VaultLayout.brandPt(280))
        let cardH = VaultLayout.brandPt(200)
        buildCard(width: cardW, height: cardH)

        let moonLbl = SKLabelNode.brandLabel(text: "🌙", fontSize: 48)
        moonLbl.position  = CGPoint(x: 0, y: VaultLayout.brandPt(30))
        moonLbl.zPosition = 1
        cardNode.addChild(moonLbl)

        let titleLbl = SKLabelNode.brandLabel(text: "Moonlight Blessing!", fontSize: 16, weight: .bold, color: .nuggetGold)
        titleLbl.position  = CGPoint(x: 0, y: -VaultLayout.brandPt(14))
        titleLbl.zPosition = 1
        cardNode.addChild(titleLbl)

        let ptsLbl = SKLabelNode.brandLabel(text: "+\(pts) bonus pts", fontSize: 14, color: .mintGlow)
        ptsLbl.position  = CGPoint(x: 0, y: -VaultLayout.brandPt(34))
        ptsLbl.zPosition = 1
        cardNode.addChild(ptsLbl)

        parent.addChild(self)
        brandAnimateIn()

        run(.sequence([
            .wait(forDuration: 1.8),
            .run { [weak self] in
                self?.brandDismiss()
                completion()
            }
        ]))
    }

    // MARK: - Layout helpers

    private func buildDim() {
        dimOverlay = SKSpriteNode(color: .black, size: sceneSize)
        dimOverlay.alpha    = 0.55
        dimOverlay.position = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        dimOverlay.zPosition = -1
        addChild(dimOverlay)
    }

    private func buildCard(width: CGFloat, height: CGFloat) {
        let cardTex = GleamTextureForge.conjureRoundRect(
            size: CGSize(width: width, height: height),
            radius: VaultLayout.brandPt(22),
            fillColors: [
                UIColor(hexString: "#2E0D5E"),
                UIColor(hexString: "#120720")
            ],
            strokeColor: UIColor(white: 1, alpha: 0.22),
            strokeWidth: 1.5
        )
        cardNode = SKSpriteNode(texture: cardTex, size: CGSize(width: width, height: height))
        cardNode.position = CGPoint(x: sceneSize.width / 2, y: sceneSize.height / 2)
        addChild(cardNode)
    }

    // MARK: - Animate

    private func brandAnimateIn() {
        cardNode.setScale(0.85)
        cardNode.alpha = 0
        dimOverlay.alpha = 0
        let appear = SKAction.group([
            SKAction.fadeIn(withDuration: 0.18),
            SKAction.scale(to: 1.0, duration: 0.22)
        ])
        cardNode.run(appear)
        dimOverlay.run(.fadeAlpha(to: 0.55, duration: 0.18))
    }

    private func brandDismiss() {
        let disappear = SKAction.group([
            .fadeOut(withDuration: 0.15),
            .scale(to: 0.88, duration: 0.15)
        ])
        cardNode.run(disappear)
        dimOverlay.run(.sequence([
            .fadeOut(withDuration: 0.15),
            .run { [weak self] in self?.removeFromParent() }
        ]))
    }

    // Touch through prevention
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {}
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {}
}

// MARK: - Toast notification node

final class VaultToast: SKNode {

    static func brandShow(message: String, in scene: SKScene, duration: TimeInterval = 2.5) {
        let padding = VaultLayout.brandPt(16)
        let lbl = SKLabelNode.brandLabel(text: message, fontSize: 14, weight: .bold, color: .white)
        lbl.numberOfLines = 1

        let bgW = min(lbl.frame.width + padding * 2, scene.size.width - VaultLayout.brandPt(40))
        let bgH = VaultLayout.brandPt(42)

        let bgTex = GleamTextureForge.conjureRoundRect(
            size: CGSize(width: bgW, height: bgH),
            radius: bgH / 2,
            fillColors: [UIColor(hexString: "#43E97B"), UIColor(hexString: "#1A8C4E")],
            strokeColor: nil
        )
        let bg = SKSpriteNode(texture: bgTex, size: CGSize(width: bgW, height: bgH))
        bg.position = CGPoint(x: scene.size.width / 2, y: scene.size.height - VaultLayout.brandPt(130))
        bg.zPosition = 200
        bg.alpha = 0
        bg.addChild(lbl)
        scene.addChild(bg)

        let seq = SKAction.sequence([
            .fadeIn(withDuration: 0.25),
            .wait(forDuration: duration - 0.5),
            .fadeOut(withDuration: 0.25),
            .removeFromParent()
        ])
        bg.run(seq)
    }
}
