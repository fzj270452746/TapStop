// TrophyCabinetScene.swift
// TapStop - Achievement list with progress and unlock status

import SpriteKit
import UIKit

private let kBadgeCellID = "BadgeCell"

final class TrophyCabinetScene: SKScene, UITableViewDataSource, UITableViewDelegate {

    private let sanctum = TrophySanctum.sharedSanctum
    private var badges:  [TrophyBadge] = []
    private var badgeTableView: UITableView?

    // MARK: - Scene lifecycle

    override func didMove(to view: SKView) {
        VaultLayout.calibrate(sceneWidth: size.width)
        badges = sanctum.loadBadges()
        buildBackground()
        buildBackButton()
        buildTitle()
        buildBadgeTable(in: view)
    }

    override func willMove(from view: SKView) {
        badgeTableView?.removeFromSuperview()
        badgeTableView = nil
    }

    // MARK: - Background

    private func buildBackground() {
        let bgTex = GleamTextureForge.conjureGradient(
            colors: [
                UIColor(hexString: "#120720"),
                UIColor(hexString: "#2E0D5E")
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
        view?.presentScene(GleamMenuScene(size: size),
                           transition: SKTransition.push(with: .down, duration: 0.3))
    }

    // MARK: - Title

    private func buildTitle() {
        let safeTop  = view?.safeAreaInsets.top ?? 0
        let unlocked = badges.filter { $0.isUnlatched }.count
        let lbl = SKLabelNode.brandLabel(
            text: "🏆  Achievements  \(unlocked)/\(badges.count)",
            fontSize: 20, weight: .bold
        )
        lbl.position = CGPoint(x: size.width / 2, y: size.height - safeTop - VaultLayout.brandPt(70))
        addChild(lbl)
    }

    // MARK: - Badge UITableView

    private func buildBadgeTable(in skView: SKView) {
        let safeTop = skView.safeAreaInsets.top
        let safeBot = skView.safeAreaInsets.bottom
        let scale   = VaultLayout.brandScale

        let tableTop = safeTop + 100 * scale
        let tableBot = skView.bounds.height - safeBot - 12
        let tableH   = max(tableBot - tableTop, 100)
        let hPad     = 12 * scale

        let frame = CGRect(x: hPad, y: tableTop,
                           width: skView.bounds.width - hPad * 2, height: tableH)

        let tv = UITableView(frame: frame, style: .plain)
        tv.backgroundColor     = .clear
        tv.separatorStyle      = .none
        tv.showsVerticalScrollIndicator = false
        tv.dataSource = self
        tv.delegate   = self
        tv.register(TrophyBadgeCell.self, forCellReuseIdentifier: kBadgeCellID)
        tv.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 8, right: 0)

        skView.addSubview(tv)
        badgeTableView = tv
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        badges.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: kBadgeCellID,
                                                 for: indexPath) as! TrophyBadgeCell
        cell.configure(with: badges[indexPath.row], scale: VaultLayout.brandScale)
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        84 * VaultLayout.brandScale
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        false
    }
}

// MARK: - Trophy badge cell

final class TrophyBadgeCell: UITableViewCell {

    private let cardView     = UIView()
    private let iconLabel    = UILabel()
    private let titleLabel   = UILabel()
    private let descLabel    = UILabel()
    private let coinLabel    = UILabel()
    private let progressBg   = UIView()
    private let progressFill = UIView()
    private let progressLbl  = UILabel()

    private var progressFillWidth: NSLayoutConstraint?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle  = .none

        // Card background
        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.layer.cornerRadius = 14
        cardView.layer.masksToBounds = true
        contentView.addSubview(cardView)

        [iconLabel, titleLabel, descLabel, coinLabel, progressBg, progressLbl].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            cardView.addSubview($0)
        }

        progressFill.translatesAutoresizingMaskIntoConstraints = false
        progressFill.backgroundColor = UIColor(red: 0.26, green: 0.91, blue: 0.48, alpha: 1) // mintGlow
        progressFill.layer.cornerRadius = 2
        progressBg.addSubview(progressFill)

        progressBg.backgroundColor = UIColor(white: 1, alpha: 0.12)
        progressBg.layer.cornerRadius = 2

        NSLayoutConstraint.activate([
            // Card inset
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 2),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -2),

            // Icon
            iconLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            iconLabel.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            iconLabel.widthAnchor.constraint(equalToConstant: 24),

            // Title
            titleLabel.leadingAnchor.constraint(equalTo: iconLabel.trailingAnchor, constant: 8),
            titleLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: coinLabel.leadingAnchor, constant: -8),

            // Desc
            descLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            descLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            descLabel.trailingAnchor.constraint(equalTo: coinLabel.leadingAnchor, constant: -8),

            // Coin
            coinLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            coinLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            coinLabel.widthAnchor.constraint(equalToConstant: 60),

            // Progress bar background
            progressBg.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            progressBg.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -10),
            progressBg.widthAnchor.constraint(equalToConstant: 90),
            progressBg.heightAnchor.constraint(equalToConstant: 4),

            // Progress bar fill (leading + width set in configure)
            progressFill.leadingAnchor.constraint(equalTo: progressBg.leadingAnchor),
            progressFill.topAnchor.constraint(equalTo: progressBg.topAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressBg.bottomAnchor),

            // Progress label
            progressLbl.leadingAnchor.constraint(equalTo: progressBg.trailingAnchor, constant: 6),
            progressLbl.centerYAnchor.constraint(equalTo: progressBg.centerYAnchor),
        ])

        progressFillWidth = progressFill.widthAnchor.constraint(equalToConstant: 0)
        progressFillWidth?.isActive = true
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(with badge: TrophyBadge, scale: CGFloat) {
        let unlocked = badge.isUnlatched

        // Card background color
        cardView.backgroundColor = unlocked
            ? UIColor(red: 0.26, green: 0.91, blue: 0.48, alpha: 0.13)
            : UIColor(white: 1, alpha: 0.07)
        cardView.layer.borderColor = (unlocked
            ? UIColor(white: 1, alpha: 0.28)
            : UIColor(white: 1, alpha: 0.10)).cgColor
        cardView.layer.borderWidth = 1

        // Icon
        iconLabel.text      = unlocked ? "✓" : "○"
        iconLabel.font      = UIFont.boldSystemFont(ofSize: 18 * scale)
        iconLabel.textColor = unlocked
            ? UIColor(red: 0.26, green: 0.91, blue: 0.48, alpha: 1)
            : UIColor(white: 1, alpha: 0.25)
        iconLabel.textAlignment = .center

        // Title
        titleLabel.text      = badge.brandTitle
        titleLabel.font      = UIFont.systemFont(ofSize: 13 * scale, weight: .bold)
        titleLabel.textColor = unlocked ? .white : UIColor(white: 1, alpha: 0.55)

        // Desc
        descLabel.text          = badge.brandDesc
        descLabel.font          = UIFont.systemFont(ofSize: 10 * scale, weight: .regular)
        descLabel.textColor     = UIColor(white: 1, alpha: 0.38)
        descLabel.numberOfLines = 2

        // Coin
        coinLabel.text          = "🪙 \(badge.coinReward)"
        coinLabel.font          = UIFont.systemFont(ofSize: 12 * scale, weight: .bold)
        coinLabel.textColor     = UIColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1) // nuggetGold
        coinLabel.textAlignment = .right

        // Progress bar
        let showProgress = badge.progressGoal > 1 && !unlocked
        progressBg.isHidden  = !showProgress
        progressLbl.isHidden = !showProgress
        if showProgress {
            let fraction = CGFloat(badge.progressFraction)
            progressFillWidth?.constant = 90 * fraction
            progressLbl.text      = badge.progressText
            progressLbl.font      = UIFont.systemFont(ofSize: 9 * scale, weight: .regular)
            progressLbl.textColor = UIColor(white: 1, alpha: 0.38)
        } else {
            progressFillWidth?.constant = 0
        }
    }
}
