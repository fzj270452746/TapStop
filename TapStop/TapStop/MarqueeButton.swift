// MarqueeButton.swift
// TapStop - Gradient-styled button node

import SpriteKit

// MARK: - Button style presets

enum MarqueeStyle {
    case flameRed       // rose → peach  (primary CTA)
    case prismPurple    // blue → purple (secondary)
    case nuggetGold     // gold → amber  (unlock/buy)
    case mintFresh      // mint → teal   (success)
    case ghostOutline   // transparent with border
    case lockSlate      // dark locked state
}

// MARK: - MarqueeButton node

final class MarqueeButton: SKNode {

    var onTap: (() -> Void)?
    private(set) var isEnabled: Bool = true

    private var background: SKSpriteNode!
    private var titleLabel: SKLabelNode!
    private var subtitleLabel: SKLabelNode?
    private var iconNode: SKSpriteNode?
    private var buttonSize: CGSize = .zero
    private var currentStyle: MarqueeStyle = .flameRed

    // MARK: - Init

    init(title: String,
         subtitle: String? = nil,
         iconName: String? = nil,
         size: CGSize,
         style: MarqueeStyle = .flameRed) {
        super.init()
        buttonSize   = size
        currentStyle = style
        isUserInteractionEnabled = true
        brandLayout(title: title, subtitle: subtitle, iconName: iconName, size: size, style: style)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Layout

    private func brandLayout(title: String, subtitle: String?, iconName: String?, size: CGSize, style: MarqueeStyle) {
        let r = min(size.height / 2, VaultLayout.brandPt(18))
        let bgTex = makeBackgroundTexture(size: size, radius: r, style: style)
        background = SKSpriteNode(texture: bgTex, size: size)
        addChild(background)

        // Title label
        let titleSize: CGFloat = subtitle != nil ? 16 : 18
        titleLabel = SKLabelNode.brandLabel(text: title, fontSize: titleSize, weight: .bold, color: textColor(for: style))
        let yOffset: CGFloat = subtitle != nil ? VaultLayout.brandPt(6) : 0
        titleLabel.position  = CGPoint(x: 0, y: yOffset)
        titleLabel.zPosition = 1
        addChild(titleLabel)

        // Subtitle
        if let sub = subtitle {
            let subLbl = SKLabelNode.brandLabel(text: sub, fontSize: 12, weight: .regular,
                                                color: textColor(for: style).withAlphaComponent(0.72))
            subLbl.position  = CGPoint(x: 0, y: -VaultLayout.brandPt(10))
            subLbl.zPosition = 1
            addChild(subLbl)
            subtitleLabel = subLbl
        }

        // Icon
        if let iconKey = iconName, let tex = SKTexture.safeTexture(named: iconKey) {
            let iconSize = VaultLayout.brandPt(22)
            let icon = SKSpriteNode(texture: tex, size: CGSize(width: iconSize, height: iconSize))
            icon.position  = CGPoint(x: -(size.width / 2) + VaultLayout.brandPt(26), y: 0)
            icon.zPosition = 1
            addChild(icon)
            iconNode = icon
        }
    }

    // MARK: - Texture factory

    private func makeBackgroundTexture(size: CGSize, radius: CGFloat, style: MarqueeStyle) -> SKTexture {
        switch style {
        case .flameRed:
            return GleamTextureForge.conjureRoundRect(size: size, radius: radius,
                fillColors: [UIColor(hexString: "#FF416C"), UIColor(hexString: "#FF9A5C")],
                strokeColor: nil)
        case .prismPurple:
            return GleamTextureForge.conjureRoundRect(size: size, radius: radius,
                fillColors: [UIColor(hexString: "#4568DC"), UIColor(hexString: "#B06AB3")],
                strokeColor: nil)
        case .nuggetGold:
            return GleamTextureForge.conjureRoundRect(size: size, radius: radius,
                fillColors: [UIColor(hexString: "#F7971E"), UIColor(hexString: "#FFD200")],
                strokeColor: nil)
        case .mintFresh:
            return GleamTextureForge.conjureRoundRect(size: size, radius: radius,
                fillColors: [UIColor(hexString: "#43E97B"), UIColor(hexString: "#38F9D7")],
                strokeColor: nil)
        case .ghostOutline:
            return GleamTextureForge.conjureRoundRect(size: size, radius: radius,
                fillColors: [UIColor(white: 1, alpha: 0.08)],
                strokeColor: UIColor(white: 1, alpha: 0.45), strokeWidth: 1.5)
        case .lockSlate:
            return GleamTextureForge.conjureRoundRect(size: size, radius: radius,
                fillColors: [UIColor(white: 0.2, alpha: 0.7)],
                strokeColor: UIColor(white: 1, alpha: 0.15), strokeWidth: 1)
        }
    }

    private func textColor(for style: MarqueeStyle) -> SKColor {
        switch style {
        case .lockSlate:  return SKColor(white: 1.0, alpha: 0.4)
        case .nuggetGold: return SKColor(hexString: "#3B2000")
        default:          return .white
        }
    }

    // MARK: - Enabled / disabled

    func brandSetEnabled(_ enabled: Bool) {
        isEnabled = enabled
        alpha = enabled ? 1.0 : 0.45
        isUserInteractionEnabled = enabled
    }

    // MARK: - Update title

    func brandUpdateTitle(_ text: String) {
        titleLabel.text = text
    }

    func brandUpdateSubtitle(_ text: String) {
        subtitleLabel?.text = text
    }

    // MARK: - Restyle

    func brandRestyle(_ newStyle: MarqueeStyle) {
        currentStyle = newStyle
        let r = min(buttonSize.height / 2, VaultLayout.brandPt(18))
        background.texture = makeBackgroundTexture(size: buttonSize, radius: r, style: newStyle)
        titleLabel.fontColor = textColor(for: newStyle)
    }

    // MARK: - Touch handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isEnabled else { return }
        run(.scale(to: 0.93, duration: 0.08))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isEnabled else { return }
        let bounce = SKAction.sequence([
            .scale(to: 1.05, duration: 0.05),
            .scale(to: 1.00, duration: 0.06)
        ])
        run(bounce)
        VaultHaptic.brandLight()
        onTap?()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        run(.scale(to: 1.0, duration: 0.08))
    }
}

