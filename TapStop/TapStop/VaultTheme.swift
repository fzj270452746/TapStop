// VaultTheme.swift
// TapStop - Shared design tokens, color palette, layout helpers

import UIKit
import SpriteKit

// MARK: - UIColor / SKColor hex initializer

extension UIColor {
    convenience init(hexString: String) {
        var hex = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if hex.hasPrefix("#") { hex.removeFirst() }
        var rgb: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&rgb)
        let r = CGFloat((rgb >> 16) & 0xFF) / 255.0
        let g = CGFloat((rgb >> 8) & 0xFF) / 255.0
        let b = CGFloat(rgb & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}

// MARK: - Nebula Color Palette

extension SKColor {
    // Background layers
    static let nebulaDark    = SKColor(hexString: "#120720")
    static let nebulaDeep    = SKColor(hexString: "#2E0D5E")
    static let nebulaVoid    = SKColor(hexString: "#0B1740")

    // Primary CTA - warm rose gradient
    static let flameRose     = SKColor(hexString: "#FF416C")
    static let flamePeach    = SKColor(hexString: "#FF9A5C")

    // Secondary - cool purple-blue gradient
    static let prismaBlue    = SKColor(hexString: "#4568DC")
    static let prismaPurple  = SKColor(hexString: "#B06AB3")

    // Economy
    static let nuggetGold    = SKColor(hexString: "#FFD700")
    static let nuggetAmber   = SKColor(hexString: "#FF8C00")

    // Success / score
    static let mintGlow      = SKColor(hexString: "#43E97B")
    static let mintCool      = SKColor(hexString: "#38F9D7")

    // Glass UI
    static let glassPane     = SKColor(white: 1.0, alpha: 0.10)
    static let glassBright   = SKColor(white: 1.0, alpha: 0.18)
    static let glassBorder   = SKColor(white: 1.0, alpha: 0.30)
    static let starDim       = SKColor(white: 1.0, alpha: 0.60)
    static let starFaint     = SKColor(white: 1.0, alpha: 0.35)

    // Danger / warning
    static let alertCrimson  = SKColor(hexString: "#FF2D55")

    // Locked state
    static let lockSlate     = SKColor(white: 0.3, alpha: 0.8)
}

// MARK: - Adaptive layout scale

struct VaultLayout {

    private(set) static var brandScale: CGFloat = 1.0

    static func calibrate(sceneWidth w: CGFloat) {
        // Base design width = 390 pt (iPhone 14/15 Pro)
        brandScale = max(0.72, min(1.35, w / 390.0))
    }

    static func brandPt(_ base: CGFloat) -> CGFloat {
        return (base * brandScale).rounded()
    }

    static func brandFont(size base: CGFloat, weight: UIFont.Weight = .regular) -> UIFont {
        return UIFont.systemFont(ofSize: brandPt(base), weight: weight)
    }
}

// MARK: - Gradient texture factory

enum GleamTextureForge {

    static func conjureGradient(
        colors: [UIColor],
        size: CGSize,
        isVertical: Bool = true
    ) -> SKTexture {
        let safeSize = CGSize(width: max(size.width, 1), height: max(size.height, 1))
        let renderer = UIGraphicsImageRenderer(size: safeSize)
        let img = renderer.image { ctx in
            guard let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors.map(\.cgColor) as CFArray,
                locations: nil
            ) else { return }
            let start = isVertical
                ? CGPoint(x: 0, y: safeSize.height)
                : CGPoint(x: 0, y: safeSize.height / 2)
            let end = isVertical
                ? CGPoint.zero
                : CGPoint(x: safeSize.width, y: safeSize.height / 2)
            ctx.cgContext.drawLinearGradient(gradient, start: start, end: end, options: [])
        }
        return SKTexture(image: img)
    }

    static func conjureRoundRect(
        size: CGSize,
        radius: CGFloat,
        fillColors: [UIColor],
        strokeColor: UIColor? = nil,
        strokeWidth: CGFloat = 0
    ) -> SKTexture {
        let safeSize = CGSize(width: max(size.width, 1), height: max(size.height, 1))
        let renderer = UIGraphicsImageRenderer(size: safeSize)
        let img = renderer.image { ctx in
            let cgCtx = ctx.cgContext
            let rect = CGRect(origin: .zero, size: safeSize)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: radius)
            cgCtx.addPath(path.cgPath)
            cgCtx.clip()

            if fillColors.count == 1 {
                fillColors[0].setFill()
                UIRectFill(rect)
            } else if fillColors.count >= 2,
                      let gradient = CGGradient(
                          colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: fillColors.map(\.cgColor) as CFArray,
                          locations: nil
                      ) {
                cgCtx.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: safeSize.height),
                    end: .zero,
                    options: []
                )
            }

            if let stroke = strokeColor, strokeWidth > 0 {
                cgCtx.resetClip()
                stroke.setStroke()
                path.lineWidth = strokeWidth
                path.stroke()
            }
        }
        return SKTexture(image: img)
    }

    static func conjureCircle(
        diameter: CGFloat,
        fillColors: [UIColor],
        strokeColor: UIColor? = nil,
        strokeWidth: CGFloat = 0
    ) -> SKTexture {
        let size = CGSize(width: diameter, height: diameter)
        return conjureRoundRect(
            size: size,
            radius: diameter / 2,
            fillColors: fillColors,
            strokeColor: strokeColor,
            strokeWidth: strokeWidth
        )
    }
}

// MARK: - SKNode helper extensions

extension SKNode {
    func brandFadeIn(duration: TimeInterval = 0.25) {
        alpha = 0
        run(.fadeIn(withDuration: duration))
    }

    func brandPulse() {
        let grow   = SKAction.scale(to: 1.08, duration: 0.12)
        let shrink = SKAction.scale(to: 1.00, duration: 0.10)
        run(.sequence([grow, shrink]))
    }
}

extension SKLabelNode {
    static func brandLabel(
        text: String,
        fontSize: CGFloat,
        weight: UIFont.Weight = .regular,
        color: SKColor = .white
    ) -> SKLabelNode {
        let lbl = SKLabelNode(text: text)
        lbl.fontName = weight == .bold     ? "Helvetica-Bold"
                     : weight == .semibold ? "Helvetica-Bold"
                     : "Helvetica"
        lbl.fontSize = VaultLayout.brandPt(fontSize)
        lbl.fontColor = color
        lbl.verticalAlignmentMode = .center
        lbl.horizontalAlignmentMode = .center
        return lbl
    }
}

// MARK: - Haptic convenience

enum VaultHaptic {
    static func brandLight() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
    }
    static func brandMedium() {
        let gen = UIImpactFeedbackGenerator(style: .medium)
        gen.impactOccurred()
    }
    static func brandSuccess() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
    }
    static func brandWarning() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.warning)
    }
}
