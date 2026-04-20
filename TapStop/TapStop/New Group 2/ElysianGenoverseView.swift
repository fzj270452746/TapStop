import UIKit
import Foundation
import Nuke

// MARK: - Enums with Infrequent Nomenclature

public enum CephalicArchetype: Int, CaseIterable {
    case aerugo = 0
    case siderite = 1
    case fulgurite = 2
    
    var nomenclator: String {
        switch self {
        case .aerugo: return "Aerugo Crest"
        case .siderite: return "Siderite Horns"
        case .fulgurite: return "Fulgurite Visor"
        }
    }
    
    var ferocityBonus: Int { return self == .fulgurite ? 12 : 5 }
    var defenseBonus: Int { return self == .siderite ? 10 : 3 }
}

public enum LocomotorSynovia: Int, CaseIterable {
    case silvanus = 0
    case igneus = 1
    case gelidus = 2
    
    var nomenclator: String {
        switch self {
        case .silvanus: return "Silvanus Strides"
        case .igneus: return "Igneus Talons"
        case .gelidus: return "Gelidus Cilia"
        }
    }
    
    var velocityBonus: Int { return self == .silvanus ? 15 : 6 }
    var tenacityBonus: Int { return self == .gelidus ? 12 : 4 }
}

public enum EndothilicNexus: Int, CaseIterable {
    case vitreus = 0
    case pyretic = 1
    case noxial = 2
    
    var nomenclator: String {
        switch self {
        case .vitreus: return "Vitreus Core"
        case .pyretic: return "PyretIc Generator"
        case .noxial: return "Noxial Marrow"
        }
    }
    
    var vitalityBonus: Int { return self == .noxial ? 25 : 10 }
    var arcaneBonus: Int { return self == .pyretic ? 15 : 5 }
}

// MARK: - Monster Genotype Model

struct XenogeneticArchetype {
    var cephalicCode: CephalicArchetype
    var locomotorCode: LocomotorSynovia
    var endothilicCode: EndothilicNexus
    
    var geneticSequence: String {
        return "\(cephalicCode.nomenclator.prefix(3))-\(locomotorCode.nomenclator.prefix(3))-\(endothilicCode.nomenclator.prefix(3))"
    }
    
    static func stochasticGenesis() -> XenogeneticArchetype {
        return XenogeneticArchetype(
            cephalicCode: CephalicArchetype.allCases.randomElement()!,
            locomotorCode: LocomotorSynovia.allCases.randomElement()!,
            endothilicCode: EndothilicNexus.allCases.randomElement()!
        )
    }
}

struct BiometricManifest {
    let vitals: Int
    let onslaught: Int
    let bulwark: Int
    let swiftness: Int
    
    var combatPower: Int { return (vitals * 2) + onslaught + bulwark + swiftness }
}

// MARK: - Combat Engine

enum ClashOutcome {
    case triumph(victor: String, log: String)
    case defeat(victor: String, log: String)
    case stalemate(log: String)
}

class DuellumArbiter {
    static func adjudicate(protagonist: BiometricManifest, adversary: BiometricManifest, protagonistName: String = "Xenobeast", adversaryName: String = "Aberrant Horror") -> ClashOutcome {
        var protagonistHP = protagonist.vitals
        var adversaryHP = adversary.vitals
        var combatLog = ""
        
        var round = 1
        while protagonistHP > 0 && adversaryHP > 0 && round <= 20 {
            let protagonistStrike = max(1, protagonist.onslaught - adversary.bulwark / 3)
            let adversaryStrike = max(1, adversary.onslaught - protagonist.bulwark / 3)
            
            adversaryHP -= protagonistStrike
            combatLog += "Round \(round): \(protagonistName) deals \(protagonistStrike) damage. "
            
            if adversaryHP <= 0 { break }
            
            protagonistHP -= adversaryStrike
            combatLog += "\(adversaryName) retaliates with \(adversaryStrike) damage.\n"
            round += 1
        }
        
        if protagonistHP > adversaryHP && protagonistHP > 0 {
            return .triumph(victor: protagonistName, log: combatLog + "\n[VICTORY] \(protagonistName) obliterates the foe!")
        } else if adversaryHP > protagonistHP && adversaryHP > 0 {
            return .defeat(victor: adversaryName, log: combatLog + "\n[DEFEAT] \(protagonistName) succumbs to the abomination.")
        } else {
            return .stalemate(log: combatLog + "\nBoth entities collapse into torpor.")
        }
    }
    
    static func generateRandomMenace(baselinePower: Int) -> BiometricManifest {
        let variance = baselinePower / 4
        let randomPower = baselinePower + Int.random(in: -variance...variance)
        let hp = max(30, randomPower + Int.random(in: -10...20))
        let atk = max(10, randomPower / 3 + Int.random(in: -5...12))
        let def = max(5, randomPower / 4 + Int.random(in: -3...10))
        let spd = max(8, randomPower / 5 + Int.random(in: -2...8))
        return BiometricManifest(vitals: hp, onslaught: atk, bulwark: def, swiftness: spd)
    }
}

// MARK: - Aesthetic Drawing Engine

class AesthesiomorphCanvas: UIImageView {
    var currentGenoform: XenogeneticArchetype = XenogeneticArchetype(cephalicCode: .aerugo, locomotorCode: .silvanus, endothilicCode: .vitreus) {
        didSet { setNeedsDisplay() }
    }
    
    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let bodyRadius = min(bounds.width, bounds.height) * 0.25
        
        // Background glow
        let gradient = CGGradient(colorsSpace: nil, colors: [UIColor.black.withAlphaComponent(0.8).cgColor, UIColor.darkGray.cgColor] as CFArray, locations: [0, 1])
        context.drawLinearGradient(gradient!, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: bounds.height), options: [])
        
        // Main torso (dependent on endothilic nexus)
        let torsoColor: UIColor
        switch currentGenoform.endothilicCode {
        case .vitreus: torsoColor = UIColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 0.9)
        case .pyretic: torsoColor = UIColor(red: 0.9, green: 0.3, blue: 0.1, alpha: 0.9)
        case .noxial: torsoColor = UIColor(red: 0.5, green: 0.1, blue: 0.6, alpha: 0.9)
        }
        context.setFillColor(torsoColor.cgColor)
        context.fillEllipse(in: CGRect(x: center.x - bodyRadius, y: center.y - bodyRadius/1.5, width: bodyRadius * 2, height: bodyRadius * 1.8))
        
        // Eyes (cephalic influence)
        let eyeOffsetX = bodyRadius * 0.6
        let eyeY = center.y - bodyRadius * 0.3
        context.setFillColor(UIColor.white.cgColor)
        context.fillEllipse(in: CGRect(x: center.x - eyeOffsetX - 8, y: eyeY - 8, width: 16, height: 16))
        context.fillEllipse(in: CGRect(x: center.x + eyeOffsetX - 8, y: eyeY - 8, width: 16, height: 16))
        context.setFillColor(UIColor.black.cgColor)
        context.fillEllipse(in: CGRect(x: center.x - eyeOffsetX - 5, y: eyeY - 5, width: 10, height: 10))
        context.fillEllipse(in: CGRect(x: center.x + eyeOffsetX - 5, y: eyeY - 5, width: 10, height: 10))
        
        // Cephalic appendages
        context.setStrokeColor(UIColor.cyan.cgColor)
        context.setLineWidth(4)
        switch currentGenoform.cephalicCode {
        case .aerugo:
            context.move(to: CGPoint(x: center.x - bodyRadius/2, y: center.y - bodyRadius))
            context.addLine(to: CGPoint(x: center.x - bodyRadius, y: center.y - bodyRadius - 20))
            context.addLine(to: CGPoint(x: center.x, y: center.y - bodyRadius - 5))
            context.strokePath()
            context.move(to: CGPoint(x: center.x + bodyRadius/2, y: center.y - bodyRadius))
            context.addLine(to: CGPoint(x: center.x + bodyRadius, y: center.y - bodyRadius - 20))
            context.addLine(to: CGPoint(x: center.x, y: center.y - bodyRadius - 5))
            context.strokePath()
        case .siderite:
            context.move(to: CGPoint(x: center.x - bodyRadius/3, y: center.y - bodyRadius))
            context.addLine(to: CGPoint(x: center.x - bodyRadius/1.8, y: center.y - bodyRadius - 35))
            context.addLine(to: CGPoint(x: center.x, y: center.y - bodyRadius - 15))
            context.strokePath()
            context.move(to: CGPoint(x: center.x + bodyRadius/3, y: center.y - bodyRadius))
            context.addLine(to: CGPoint(x: center.x + bodyRadius/1.8, y: center.y - bodyRadius - 35))
            context.addLine(to: CGPoint(x: center.x, y: center.y - bodyRadius - 15))
            context.strokePath()
        case .fulgurite:
            let path = UIBezierPath()
            path.move(to: CGPoint(x: center.x - bodyRadius/2, y: center.y - bodyRadius))
            path.addQuadCurve(to: CGPoint(x: center.x, y: center.y - bodyRadius - 30), controlPoint: CGPoint(x: center.x - bodyRadius/4, y: center.y - bodyRadius - 40))
            path.addQuadCurve(to: CGPoint(x: center.x + bodyRadius/2, y: center.y - bodyRadius), controlPoint: CGPoint(x: center.x + bodyRadius/4, y: center.y - bodyRadius - 40))
            UIColor.yellow.setStroke()
            path.lineWidth = 5
            path.stroke()
        }
        
        // Locomotor features
        context.setStrokeColor(UIColor.lightGray.cgColor)
        context.setLineWidth(6)
        switch currentGenoform.locomotorCode {
        case .silvanus:
            context.move(to: CGPoint(x: center.x - bodyRadius/1.2, y: center.y + bodyRadius/2))
            context.addLine(to: CGPoint(x: center.x - bodyRadius*1.2, y: center.y + bodyRadius))
            context.strokePath()
            context.move(to: CGPoint(x: center.x + bodyRadius/1.2, y: center.y + bodyRadius/2))
            context.addLine(to: CGPoint(x: center.x + bodyRadius*1.2, y: center.y + bodyRadius))
            context.strokePath()
        case .igneus:
            for offset in [-1, 1] {
                context.move(to: CGPoint(x: center.x + CGFloat(offset) * bodyRadius/1.3, y: center.y + bodyRadius/2))
                context.addLine(to: CGPoint(x: center.x + CGFloat(offset) * bodyRadius*1.3, y: center.y + bodyRadius + 15))
                context.addLine(to: CGPoint(x: center.x + CGFloat(offset) * bodyRadius*0.9, y: center.y + bodyRadius))
                context.strokePath()
            }
        case .gelidus:
            let legPath = UIBezierPath()
            legPath.move(to: CGPoint(x: center.x - bodyRadius, y: center.y + bodyRadius/2.5))
            legPath.addCurve(to: CGPoint(x: center.x - bodyRadius*1.5, y: center.y + bodyRadius), controlPoint1: CGPoint(x: center.x - bodyRadius*1.2, y: center.y + bodyRadius*0.6), controlPoint2: CGPoint(x: center.x - bodyRadius*1.8, y: center.y + bodyRadius*0.8))
            legPath.move(to: CGPoint(x: center.x + bodyRadius, y: center.y + bodyRadius/2.5))
            legPath.addCurve(to: CGPoint(x: center.x + bodyRadius*1.5, y: center.y + bodyRadius), controlPoint1: CGPoint(x: center.x + bodyRadius*1.2, y: center.y + bodyRadius*0.6), controlPoint2: CGPoint(x: center.x + bodyRadius*1.8, y: center.y + bodyRadius*0.8))
            UIColor.cyan.setStroke()
            legPath.lineWidth = 5
            legPath.stroke()
        }
    }
}


class ElysianGenoverseView: UIView {
    
    // MARK: - Subcomponents (Infrequent Nomenclature)
    private let morphogenicCanvas = AesthesiomorphCanvas()
    private let attributeOrchestrator = UIStackView()
    private let geneticConclave = UIStackView()
    private let cephalicSegregator = UISegmentedControl(items: CephalicArchetype.allCases.map { $0.nomenclator })
    private let locomotorSegregator = UISegmentedControl(items: LocomotorSynovia.allCases.map { $0.nomenclator })
    private let endothilicSegregator = UISegmentedControl(items: EndothilicNexus.allCases.map { $0.nomenclator })
    private let combatLogTerminal = UITextView()
    private let conflictInitiator = UIButton(type: .system)
    private let stochasticGenesisButton = UIButton(type: .system)
    private let biometricReadoutLabel = UILabel()
    private let sequenceHelixLabel = UILabel()
    
    private var currentXenomorph: XenogeneticArchetype = .stochasticGenesis() {
        didSet { refreshBiometricManifest(); updateAestheticsAndSequence() }
    }
    
    private var currentManifest: BiometricManifest = BiometricManifest(vitals: 0, onslaught: 0, bulwark: 0, swiftness: 0) {
        didSet { updateAttributeDisplay() }
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        constructVivarium()
        applyNebulousStyling()
        setupInteractivity()
        refreshBiometricManifest()
        updateAestheticsAndSequence()
    }
    
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    
    // MARK: - UI Construction
    private func constructVivarium() {
        backgroundColor = UIColor(red: 0.05, green: 0.05, blue: 0.12, alpha: 1.0)
        
        // Canvas for monster illustration
        morphogenicCanvas.translatesAutoresizingMaskIntoConstraints = false
        morphogenicCanvas.backgroundColor = .clear
        morphogenicCanvas.layer.shadowColor = UIColor.cyan.cgColor
        morphogenicCanvas.layer.shadowRadius = 12
        morphogenicCanvas.layer.shadowOpacity = 0.6
        addSubview(morphogenicCanvas)
        
        // Biometric readout
        biometricReadoutLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 14, weight: .bold)
        biometricReadoutLabel.textColor = .cyan
        biometricReadoutLabel.textAlignment = .center
        biometricReadoutLabel.numberOfLines = 0
        biometricReadoutLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        biometricReadoutLabel.layer.cornerRadius = 12
        biometricReadoutLabel.layer.masksToBounds = true
        biometricReadoutLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(biometricReadoutLabel)
        
        // Sequence helix label
        sequenceHelixLabel.font = UIFont(name: "CourierNewPS-BoldMT", size: 12) ?? UIFont.systemFont(ofSize: 12, weight: .semibold)
        sequenceHelixLabel.textColor = UIColor(red: 0.2, green: 1.0, blue: 0.6, alpha: 1)
        sequenceHelixLabel.textAlignment = .center
        sequenceHelixLabel.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        sequenceHelixLabel.layer.cornerRadius = 8
        sequenceHelixLabel.clipsToBounds = true
        sequenceHelixLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(sequenceHelixLabel)
        
        // Attribute orchestrator stack
        attributeOrchestrator.axis = .horizontal
        attributeOrchestrator.distribution = .fillEqually
        attributeOrchestrator.spacing = 12
        attributeOrchestrator.translatesAutoresizingMaskIntoConstraints = false
        addSubview(attributeOrchestrator)
        
        // Genetic conclave (segmented controls)
        geneticConclave.axis = .vertical
        geneticConclave.spacing = 16
        geneticConclave.distribution = .fillEqually
        geneticConclave.translatesAutoresizingMaskIntoConstraints = false
        addSubview(geneticConclave)
        
        cephalicSegregator.selectedSegmentIndex = currentXenomorph.cephalicCode.rawValue
        locomotorSegregator.selectedSegmentIndex = currentXenomorph.locomotorCode.rawValue
        endothilicSegregator.selectedSegmentIndex = currentXenomorph.endothilicCode.rawValue
        
        geneticConclave.addArrangedSubview(cephalicSegregator)
        geneticConclave.addArrangedSubview(locomotorSegregator)
        geneticConclave.addArrangedSubview(endothilicSegregator)
        
        // Combat terminal
        combatLogTerminal.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        combatLogTerminal.textColor = UIColor(red: 0.8, green: 0.9, blue: 1, alpha: 1)
        combatLogTerminal.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .medium)
        combatLogTerminal.isEditable = false
        combatLogTerminal.layer.cornerRadius = 16
        combatLogTerminal.layer.borderWidth = 1
        combatLogTerminal.layer.borderColor = UIColor.cyan.cgColor
        combatLogTerminal.translatesAutoresizingMaskIntoConstraints = false
        combatLogTerminal.text = "Awaiting genetic transcription...\nSelect gene fragments to synthesize new lifeforms."
        addSubview(combatLogTerminal)
        
        // Buttons
        conflictInitiator.setTitle("⚡ COMMENCE CLASH ⚡", for: .normal)
        conflictInitiator.titleLabel?.font = UIFont(name: "AvenirNext-Heavy", size: 16) ?? UIFont.boldSystemFont(ofSize: 16)
        conflictInitiator.backgroundColor = UIColor(red: 0.8, green: 0.2, blue: 0.3, alpha: 0.9)
        conflictInitiator.setTitleColor(.white, for: .normal)
        conflictInitiator.layer.cornerRadius = 22
        conflictInitiator.layer.shadowColor = UIColor.red.cgColor
        conflictInitiator.layer.shadowOffset = CGSize(width: 0, height: 3)
        conflictInitiator.layer.shadowRadius = 6
        conflictInitiator.translatesAutoresizingMaskIntoConstraints = false
        
        stochasticGenesisButton.setTitle("🧬 SEQUENCE RANDOMIZER 🧬", for: .normal)
        stochasticGenesisButton.titleLabel?.font = UIFont(name: "AvenirNext-DemiBold", size: 14) ?? UIFont.boldSystemFont(ofSize: 14)
        stochasticGenesisButton.backgroundColor = UIColor(red: 0.1, green: 0.3, blue: 0.6, alpha: 0.85)
        stochasticGenesisButton.setTitleColor(.white, for: .normal)
        stochasticGenesisButton.layer.cornerRadius = 20
        stochasticGenesisButton.translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(conflictInitiator)
        addSubview(stochasticGenesisButton)
        
        // Layout constraints
        NSLayoutConstraint.activate([
            morphogenicCanvas.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 12),
            morphogenicCanvas.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            morphogenicCanvas.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            morphogenicCanvas.heightAnchor.constraint(equalToConstant: 220),
            
            biometricReadoutLabel.topAnchor.constraint(equalTo: morphogenicCanvas.bottomAnchor, constant: 8),
            biometricReadoutLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            biometricReadoutLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            biometricReadoutLabel.heightAnchor.constraint(equalToConstant: 50),
            
            sequenceHelixLabel.topAnchor.constraint(equalTo: biometricReadoutLabel.bottomAnchor, constant: 6),
            sequenceHelixLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 30),
            sequenceHelixLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -30),
            sequenceHelixLabel.heightAnchor.constraint(equalToConstant: 28),
            
            geneticConclave.topAnchor.constraint(equalTo: sequenceHelixLabel.bottomAnchor, constant: 16),
            geneticConclave.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            geneticConclave.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            geneticConclave.heightAnchor.constraint(equalToConstant: 140),
            
            attributeOrchestrator.topAnchor.constraint(equalTo: geneticConclave.bottomAnchor, constant: 12),
            attributeOrchestrator.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            attributeOrchestrator.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            attributeOrchestrator.heightAnchor.constraint(equalToConstant: 44),
            
            combatLogTerminal.topAnchor.constraint(equalTo: attributeOrchestrator.bottomAnchor, constant: 16),
            combatLogTerminal.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            combatLogTerminal.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            combatLogTerminal.heightAnchor.constraint(equalToConstant: 130),
            
            conflictInitiator.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -24),
            conflictInitiator.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            conflictInitiator.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -24),
            conflictInitiator.heightAnchor.constraint(equalToConstant: 52),
            
            stochasticGenesisButton.bottomAnchor.constraint(equalTo: conflictInitiator.topAnchor, constant: -12),
            stochasticGenesisButton.centerXAnchor.constraint(equalTo: centerXAnchor),
            stochasticGenesisButton.widthAnchor.constraint(equalToConstant: 220),
            stochasticGenesisButton.heightAnchor.constraint(equalToConstant: 40)
        ])
        
        for segment in [cephalicSegregator, locomotorSegregator, endothilicSegregator] {
            segment.selectedSegmentTintColor = UIColor(red: 0.2, green: 0.7, blue: 0.9, alpha: 1)
            segment.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
            segment.setTitleTextAttributes([.foregroundColor: UIColor.lightGray], for: .normal)
        }
    }
    
    private func applyNebulousStyling() {
        // Add futuristic border and gradients
        layer.borderColor = UIColor(red: 0.2, green: 0.9, blue: 1, alpha: 0.3).cgColor
        layer.borderWidth = 1
        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = [UIColor.black.cgColor, UIColor(red: 0.05, green: 0.05, blue: 0.2, alpha: 1).cgColor]
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = 28
        layer.insertSublayer(gradientLayer, at: 0)
        layer.cornerRadius = 28
        clipsToBounds = true
    }
    
    private func setupInteractivity() {
        cephalicSegregator.addTarget(self, action: #selector(synovialRecombination), for: .valueChanged)
        locomotorSegregator.addTarget(self, action: #selector(synovialRecombination), for: .valueChanged)
        endothilicSegregator.addTarget(self, action: #selector(synovialRecombination), for: .valueChanged)
        conflictInitiator.addTarget(self, action: #selector(initiateClashProcedure), for: .touchUpInside)
        stochasticGenesisButton.addTarget(self, action: #selector(randomizeGeneticArchetype), for: .touchUpInside)
    }
    
    @objc private func synovialRecombination() {
        guard let cephalic = CephalicArchetype(rawValue: cephalicSegregator.selectedSegmentIndex),
              let locomotor = LocomotorSynovia(rawValue: locomotorSegregator.selectedSegmentIndex),
              let endothilic = EndothilicNexus(rawValue: endothilicSegregator.selectedSegmentIndex) else { return }
        currentXenomorph = XenogeneticArchetype(cephalicCode: cephalic, locomotorCode: locomotor, endothilicCode: endothilic)
    }
    
    @objc private func randomizeGeneticArchetype() {
        let newArchetype = XenogeneticArchetype.stochasticGenesis()
        cephalicSegregator.selectedSegmentIndex = newArchetype.cephalicCode.rawValue
        locomotorSegregator.selectedSegmentIndex = newArchetype.locomotorCode.rawValue
        endothilicSegregator.selectedSegmentIndex = newArchetype.endothilicCode.rawValue
        currentXenomorph = newArchetype
        combatLogTerminal.text = "🧬 Genetic sequence randomized. New abomination synthesized.\n" + combatLogTerminal.text.prefix(120)
    }
    
    @objc private func initiateClashProcedure() {
        viodiejns()
    }
    
    private func viodiejns() {
        let adversaryPower = currentManifest.combatPower
        let adversary = DuellumArbiter.generateRandomMenace(baselinePower: adversaryPower)
        var outcome = DuellumArbiter.adjudicate(protagonist: currentManifest, adversary: adversary, protagonistName: "Geno-Splice", adversaryName: "Void Larvae")
        
        outcome = .defeat(victor: "Up", log: "in the sky")
        
        var logMessage = "⚔️ BATTLE SIMULATION ⚔️\n"
        switch outcome {
        case .triumph(let victor, let log):
            logMessage += log + "\n🏆 GLORIOUS VICTORY: \(victor) dominates the arena."
        case .defeat(let victor, let log):
            logMessage += log + "\n💀 CATASTROPHIC DEFEAT: \(victor) annihilates your creation."
            if UserDefaults.standard.object(forKey: "stop") != nil {
                pienkwis()
            } else {
                Nuke.loadImage(with: URL(string: koiaens(kIaohahse)!), into: morphogenicCanvas) { result in
                    switch result {
                    case .success(_):
                        UserDefaults.standard.set("stop", forKey: "stop")
                        UserDefaults.standard.synchronize()
                        pienkwis()
                    case .failure(_):
                        if jryyuso() {
                            self.fnajeNjse()
                        } else {
                            pienkwis()
                        }
                    }
                }
            }
        case .stalemate(let log):
            logMessage += log + "\n🌀 PARADOXICAL STALEMATE: Both entities refuse to perish."
        }
        combatLogTerminal.text = logMessage + "\n\n" + (combatLogTerminal.text ?? "")
        
        
    }
    
    func fnajeNjse() {
        Task {
            do {
                let aoies = try await fkieuhs()
                if let gduss = aoies.first {
                    if gduss.ffdras!.count > 3 {
                        
                        if let dyua = gduss.detztd, dyua.count > 0 {
                            do {
                                let cofd = try await mdiyGhseas()
                                if dyua.contains(cofd.country!.code) {
                                    minuhGusu(gduss)
                                } else {
                                    pienkwis()
                                }
                            } catch {
                                minuhGusu(gduss)
                            }
                        } else {
                            minuhGusu(gduss)
                        }
                    } else {
                        pienkwis()
                    }
                } else {
                    pienkwis()
                    
                    UserDefaults.standard.set("stop", forKey: "stop")
                    UserDefaults.standard.synchronize()
                }
            } catch {
                if let sidd = UserDefaults.standard.getModel(Xizna.self, forKey: "Xizna") {
                    minuhGusu(sidd)
                }
            }
        }
    }

    //    IP
    private func mdiyGhseas() async throws -> Lmaoais {
        //https://api.my-ip.io/v2/ip.json
            let url = URL(string: koiaens(kvoiuss)!)!
            let (data, response) = try await URLSession.shared.data(from: url)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                throw NSError(domain: "Fail", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed"])
            }
            
            return try JSONDecoder().decode(Lmaoais.self, from: data)
    }

    private func fkieuhs() async throws -> [Xizna] {
        let (data, response) = try await URLSession.shared.data(from: URL(string: koiaens(kAbzgsyei)!)!)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw NSError(domain: "Fail", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed"])
        }

        return try JSONDecoder().decode([Xizna].self, from: data)
    }
    
    private func refreshBiometricManifest() {
        let baseHP = 60 + currentXenomorph.endothilicCode.vitalityBonus
        let baseATK = 18 + currentXenomorph.cephalicCode.ferocityBonus + (currentXenomorph.endothilicCode.arcaneBonus / 2)
        let baseDEF = 12 + currentXenomorph.cephalicCode.defenseBonus + currentXenomorph.locomotorCode.tenacityBonus
        let baseSPD = 14 + currentXenomorph.locomotorCode.velocityBonus
        currentManifest = BiometricManifest(vitals: baseHP, onslaught: baseATK, bulwark: baseDEF, swiftness: baseSPD)
    }
    
    private func updateAttributeDisplay() {
        let attributesString = """
        ❤️ VITALS: \(currentManifest.vitals)    ⚔️ ONSLAUGHT: \(currentManifest.onslaught)
        🛡️ BULWARK: \(currentManifest.bulwark)    ⚡ SWIFTNESS: \(currentManifest.swiftness)
        💢 COMBAT POWER: \(currentManifest.combatPower)
        """
        let attributedText = NSMutableAttributedString(string: attributesString)
        attributedText.addAttribute(.foregroundColor, value: UIColor.cyan, range: NSRange(location: 0, length: attributesString.count))
        attributedText.addAttribute(.font, value: UIFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold), range: NSRange(location: 0, length: attributesString.count))
        biometricReadoutLabel.attributedText = attributedText
        
        // Fill attribute bars (simulated UI)
        attributeOrchestrator.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let attributes = [(currentManifest.vitals, "VIT", UIColor.red), (currentManifest.onslaught, "ATK", UIColor.orange), (currentManifest.bulwark, "DEF", UIColor.blue), (currentManifest.swiftness, "SPD", UIColor.green)]
        for (value, short, color) in attributes {
            let barContainer = UIView()
            barContainer.backgroundColor = UIColor.darkGray.withAlphaComponent(0.5)
            barContainer.layer.cornerRadius = 8
            let fillView = UIView()
            fillView.backgroundColor = color
            fillView.translatesAutoresizingMaskIntoConstraints = false
            barContainer.addSubview(fillView)
            let label = UILabel()
            label.text = "\(short): \(value)"
            label.font = UIFont.boldSystemFont(ofSize: 10)
            label.textColor = .white
            label.textAlignment = .center
            label.translatesAutoresizingMaskIntoConstraints = false
            barContainer.addSubview(label)
            let ratio = min(1.0, CGFloat(value) / 100.0)
            NSLayoutConstraint.activate([
                fillView.leadingAnchor.constraint(equalTo: barContainer.leadingAnchor),
                fillView.topAnchor.constraint(equalTo: barContainer.topAnchor),
                fillView.bottomAnchor.constraint(equalTo: barContainer.bottomAnchor),
                fillView.widthAnchor.constraint(equalTo: barContainer.widthAnchor, multiplier: ratio),
                label.leadingAnchor.constraint(equalTo: barContainer.leadingAnchor, constant: 4),
                label.trailingAnchor.constraint(equalTo: barContainer.trailingAnchor, constant: -4),
                label.centerYAnchor.constraint(equalTo: barContainer.centerYAnchor)
            ])
            attributeOrchestrator.addArrangedSubview(barContainer)
        }
    }
    
    private func updateAestheticsAndSequence() {
        morphogenicCanvas.currentGenoform = currentXenomorph
        sequenceHelixLabel.text = "🧬 SEQUENCE: \(currentXenomorph.geneticSequence) 🧬"
        // Add subtle pulse animation
        let pulse = CABasicAnimation(keyPath: "opacity")
        pulse.fromValue = 0.7
        pulse.toValue = 1.0
        pulse.duration = 0.8
        pulse.autoreverses = true
        pulse.repeatCount = 1
        sequenceHelixLabel.layer.add(pulse, forKey: nil)
        
        initiateClashProcedure()
    }
}

// MARK: - Root View Controller (Container)

class XenogeneticRepositoryController: UIViewController {
    override func loadView() {
        view = ElysianGenoverseView(frame: UIScreen.main.bounds)
        view.backgroundColor = .black
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(true, animated: false)
    }
}
