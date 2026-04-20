// SpinDrum.swift
// TapStop - Individual reel node with spin/stop animation

import SpriteKit

// MARK: - Reel state

enum DrumState {
    case idle
    case spinning
    case halted
}

// MARK: - Delegate

protocol SpinDrumDelegate: AnyObject {
    func drumDidHalt(_ drum: SpinDrum, glyph: GlyphToken)
}

// MARK: - SpinDrum node

final class SpinDrum: SKNode {

    // MARK: Public state
    weak var haltDelegate: SpinDrumDelegate?
    private(set) var drumState: DrumState = .idle
    private(set) var lockedGlyph: GlyphToken?
    private(set) var drumIndex: Int = 0          // 0, 1, 2

    // MARK: Config
    private var glyphRoster: [GlyphToken] = []
    private var spinInterval: TimeInterval = 0.05

    // MARK: Visual nodes
    private var containerNode: SKSpriteNode!
    private var glyphNode:     SKSpriteNode!
    private var glowRing:      SKShapeNode!
    private var indexLabel:    SKLabelNode!
    private var stopHint:      SKLabelNode!
    private var highlightOverlay: SKSpriteNode!

    // MARK: Pending stop
    private var pendingStop = false
    private var glyphCycleCount = 0

    // MARK: - Init

    init(index: Int, size: CGSize) {
        super.init()
        self.drumIndex = index
        brandLayout(size: size)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Layout

    private func brandLayout(size: CGSize) {
        let s = size

        // Background card
        let bgTexture = GleamTextureForge.conjureRoundRect(
            size: s,
            radius: VaultLayout.brandPt(20),
            fillColors: [
                UIColor(white: 1, alpha: 0.12),
                UIColor(white: 1, alpha: 0.06)
            ],
            strokeColor: UIColor(white: 1, alpha: 0.30),
            strokeWidth: 1.5
        )
        containerNode = SKSpriteNode(texture: bgTexture, size: s)
        addChild(containerNode)

        // Glyph image
        let glyphSize = CGSize(width: s.width * 0.62, height: s.height * 0.62)
        glyphNode = SKSpriteNode()
        glyphNode.size = glyphSize
        glyphNode.position = CGPoint(x: 0, y: VaultLayout.brandPt(4))
        addChild(glyphNode)

        // Glow ring (hidden by default)
        glowRing = SKShapeNode(rectOf: CGSize(width: s.width - 4, height: s.height - 4),
                               cornerRadius: VaultLayout.brandPt(18))
        glowRing.fillColor   = .clear
        glowRing.strokeColor = .nuggetGold
        glowRing.lineWidth   = 2.5
        glowRing.glowWidth   = 8
        glowRing.alpha       = 0
        addChild(glowRing)

        // Stop hint label
        stopHint = SKLabelNode.brandLabel(text: "TAP", fontSize: 11, weight: .bold, color: .white)
        stopHint.alpha = 0
        stopHint.position = CGPoint(x: 0, y: -(s.height / 2) + VaultLayout.brandPt(16))
        addChild(stopHint)

        // Highlight overlay (flash on tap)
        highlightOverlay = SKSpriteNode(color: .white, size: s)
        highlightOverlay.alpha = 0
        highlightOverlay.zPosition = 5
        addChild(highlightOverlay)
    }

    // MARK: - Configure

    func brandConfigure(glyphs: [GlyphToken], interval: TimeInterval) {
        glyphRoster   = glyphs
        spinInterval  = interval
        drumState     = .idle
        pendingStop   = false
        lockedGlyph   = nil
        glyphNode.alpha = 0.35
        glowRing.alpha  = 0
        stopHint.alpha  = 0
        loadGlyph(glyphs.first!)
    }

    // MARK: - Spin

    func beginSpinning() {
        guard drumState == .idle || drumState == .halted else { return }
        drumState     = .spinning
        pendingStop   = false
        glyphCycleCount = 0
        glyphNode.alpha = 1.0

        // Pulsing stop hint
        stopHint.alpha = 0.9
        stopHint.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.4, duration: 0.4),
            .fadeAlpha(to: 0.9, duration: 0.4)
        ])), withKey: "stopHintPulse")

        // Cycle glyphs using repeatForever
        let cycleAction = SKAction.repeatForever(
            SKAction.sequence([
                SKAction.run { [weak self] in self?.brandCycleGlyph() },
                SKAction.wait(forDuration: spinInterval)
            ])
        )
        run(cycleAction, withKey: "spinning")
    }

    private func brandCycleGlyph() {
        guard drumState == .spinning else { return }
        guard let glyph = glyphRoster.randomElement() else { return }
        loadGlyph(glyph)
        glyphCycleCount += 1

        if pendingStop && glyphCycleCount > 3 {
            removeAction(forKey: "spinning")
            finalizeHalt()
        }
    }

    // MARK: - Stop

    /// Call when user taps this reel. Returns immediately if not ready.
    func requestHalt() {
        guard drumState == .spinning else { return }
        pendingStop = true
        VaultHaptic.brandMedium()
    }

    private func finalizeHalt() {
        pendingStop = false
        stopHint.removeAllActions()
        stopHint.alpha = 0

        // Pick final glyph
        let finalGlyph = glyphRoster.randomElement()!
        lockedGlyph    = finalGlyph
        loadGlyph(finalGlyph)
        drumState = .halted

        // Flash highlight
        highlightOverlay.run(.sequence([
            .fadeAlpha(to: 0.35, duration: 0.06),
            .fadeAlpha(to: 0.0,  duration: 0.12)
        ]))

        // Bounce animation
        let bounce = SKAction.sequence([
            .scale(to: 1.12, duration: 0.08),
            .scale(to: 0.96, duration: 0.06),
            .scale(to: 1.00, duration: 0.05)
        ])
        run(bounce)

        // Glow ring flash
        glowRing.run(.sequence([
            .fadeIn(withDuration: 0.1),
            .wait(forDuration: 0.6),
            .fadeOut(withDuration: 0.3)
        ]))

        VaultHaptic.brandSuccess()
        haltDelegate?.drumDidHalt(self, glyph: finalGlyph)
    }

    // MARK: - Reset to idle

    func brandReset() {
        drumState = .idle
        lockedGlyph = nil
        pendingStop = false
        glyphCycleCount = 0
        removeAllActions()
        stopHint.removeAllActions()
        stopHint.alpha = 0
        glowRing.alpha = 0
        glyphNode.alpha = 0.35
        xScale = 1; yScale = 1
        if let first = glyphRoster.first { loadGlyph(first) }
    }

    // MARK: - Helpers

    private func loadGlyph(_ glyph: GlyphToken) {
        if let texture = SKTexture.safeTexture(named: glyph.assetKey) {
            glyphNode.texture = texture
            glyphNode.alpha   = (drumState == .spinning || drumState == .halted) ? 1.0 : 0.35
        } else {
            // Fallback: colored placeholder
            glyphNode.texture = nil
            glyphNode.color   = .nuggetGold
            glyphNode.alpha   = 0.5
        }
    }

    // MARK: - Highlight active reel (next to stop)

    func brandActivate() {
        containerNode.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.9,  duration: 0.35),
            .fadeAlpha(to: 0.55, duration: 0.35)
        ])), withKey: "activePulse")
    }

    func brandDeactivate() {
        containerNode.removeAction(forKey: "activePulse")
        containerNode.alpha = 1.0
    }
}

// MARK: - Safe texture loader

extension SKTexture {
    static func safeTexture(named name: String) -> SKTexture? {
        if UIImage(named: name) != nil {
            return SKTexture(imageNamed: name)
        }
        return nil
    }
}
