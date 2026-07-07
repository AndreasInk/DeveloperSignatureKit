import Foundation
import SwiftUI

/// Tunable parameters for a generated signature.
public struct ProgrammaticSignatureStyle: Codable, Equatable, Sendable {
    public var ink: SignatureInk
    public var lineWidth: Double { didSet { lineWidth = Self.clamp(lineWidth, to: 1.0...8.0, fallback: Self.default.lineWidth) } }
    public var slant: Double { didSet { slant = Self.clamp(slant, to: -0.25...0.60, fallback: Self.default.slant) } }
    public var characterSpacing: Double { didSet { characterSpacing = Self.clamp(characterSpacing, to: -0.12...0.16, fallback: Self.default.characterSpacing) } }
    public var wordSpacing: Double { didSet { wordSpacing = Self.clamp(wordSpacing, to: 0.12...0.80, fallback: Self.default.wordSpacing) } }
    public var roundedness: Double { didSet { roundedness = Self.clamp(roundedness, to: 0.0...1.0, fallback: Self.default.roundedness) } }
    public var baselineWobble: Double { didSet { baselineWobble = Self.clamp(baselineWobble, to: 0.0...1.0, fallback: Self.default.baselineWobble) } }
    public var scaleVariance: Double { didSet { scaleVariance = Self.clamp(scaleVariance, to: 0.0...1.0, fallback: Self.default.scaleVariance) } }
    public var flourishStrength: Double { didSet { flourishStrength = Self.clamp(flourishStrength, to: 0.65...1.50, fallback: Self.default.flourishStrength) } }
    public var uppercaseEmphasis: Double { didSet { uppercaseEmphasis = Self.clamp(uppercaseEmphasis, to: 0.70...1.35, fallback: Self.default.uppercaseEmphasis) } }
    public var replaySpeed: Double { didSet { replaySpeed = Self.clamp(replaySpeed, to: 0.25...3.0, fallback: Self.default.replaySpeed) } }
    public var animationDelay: Double { didSet { animationDelay = Self.clamp(animationDelay, to: 0.0...5.0, fallback: Self.default.animationDelay) } }
    public var seed: UInt64

    public init(
        ink: SignatureInk = .developerBlue,
        lineWidth: Double = 3.2,
        slant: Double = 0.24,
        characterSpacing: Double = -0.025,
        wordSpacing: Double = 0.34,
        roundedness: Double = 1.0,
        baselineWobble: Double = 0.0,
        scaleVariance: Double = 0.0,
        flourishStrength: Double = 1.0,
        uppercaseEmphasis: Double = 1.0,
        replaySpeed: Double = 1.0,
        animationDelay: Double = 0.18,
        seed: UInt64 = 0x4149_7369_676E
    ) {
        self.ink = ink
        self.lineWidth = Self.clamp(lineWidth, to: 1.0...8.0, fallback: 3.2)
        self.slant = Self.clamp(slant, to: -0.25...0.60, fallback: 0.24)
        self.characterSpacing = Self.clamp(characterSpacing, to: -0.12...0.16, fallback: -0.025)
        self.wordSpacing = Self.clamp(wordSpacing, to: 0.12...0.80, fallback: 0.34)
        self.roundedness = Self.clamp(roundedness, to: 0.0...1.0, fallback: 1.0)
        self.baselineWobble = Self.clamp(baselineWobble, to: 0.0...1.0, fallback: 0.0)
        self.scaleVariance = Self.clamp(scaleVariance, to: 0.0...1.0, fallback: 0.0)
        self.flourishStrength = Self.clamp(flourishStrength, to: 0.65...1.50, fallback: 1.0)
        self.uppercaseEmphasis = Self.clamp(uppercaseEmphasis, to: 0.70...1.35, fallback: 1.0)
        self.replaySpeed = Self.clamp(replaySpeed, to: 0.25...3.0, fallback: 1.0)
        self.animationDelay = Self.clamp(animationDelay, to: 0.0...5.0, fallback: 0.18)
        self.seed = seed
    }

    public static let `default` = ProgrammaticSignatureStyle()

    private enum CodingKeys: String, CodingKey {
        case ink
        case lineWidth
        case slant
        case characterSpacing
        case wordSpacing
        case roundedness
        case baselineWobble
        case scaleVariance
        case flourishStrength
        case uppercaseEmphasis
        case replaySpeed
        case animationDelay
        case seed
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            ink: try container.decodeIfPresent(SignatureInk.self, forKey: .ink) ?? .developerBlue,
            lineWidth: try container.decodeIfPresent(Double.self, forKey: .lineWidth) ?? Self.default.lineWidth,
            slant: try container.decodeIfPresent(Double.self, forKey: .slant) ?? Self.default.slant,
            characterSpacing: try container.decodeIfPresent(Double.self, forKey: .characterSpacing) ?? Self.default.characterSpacing,
            wordSpacing: try container.decodeIfPresent(Double.self, forKey: .wordSpacing) ?? Self.default.wordSpacing,
            roundedness: try container.decodeIfPresent(Double.self, forKey: .roundedness) ?? Self.default.roundedness,
            baselineWobble: try container.decodeIfPresent(Double.self, forKey: .baselineWobble) ?? Self.default.baselineWobble,
            scaleVariance: try container.decodeIfPresent(Double.self, forKey: .scaleVariance) ?? Self.default.scaleVariance,
            flourishStrength: try container.decodeIfPresent(Double.self, forKey: .flourishStrength) ?? Self.default.flourishStrength,
            uppercaseEmphasis: try container.decodeIfPresent(Double.self, forKey: .uppercaseEmphasis) ?? Self.default.uppercaseEmphasis,
            replaySpeed: try container.decodeIfPresent(Double.self, forKey: .replaySpeed) ?? Self.default.replaySpeed,
            animationDelay: try container.decodeIfPresent(Double.self, forKey: .animationDelay) ?? Self.default.animationDelay,
            seed: try container.decodeIfPresent(UInt64.self, forKey: .seed) ?? Self.default.seed
        )
    }

    private static func clamp(_ value: Double, to range: ClosedRange<Double>, fallback: Double) -> Double {
        guard value.isFinite else {
            return fallback
        }

        return min(max(value, range.lowerBound), range.upperBound)
    }
}

/// Codable RGBA ink value used by captured and programmatic signatures.
public struct SignatureInk: Codable, Equatable, Sendable {
    public var red: Double { didSet { red = Self.clampedChannel(red) } }
    public var green: Double { didSet { green = Self.clampedChannel(green) } }
    public var blue: Double { didSet { blue = Self.clampedChannel(blue) } }
    public var opacity: Double { didSet { opacity = Self.clampedChannel(opacity) } }

    public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {
        self.red = Self.clampedChannel(red)
        self.green = Self.clampedChannel(green)
        self.blue = Self.clampedChannel(blue)
        self.opacity = Self.clampedChannel(opacity)
    }

    public static let developerBlue = SignatureInk(red: 0.0, green: 0.16, blue: 0.95)

    public var color: Color {
        Color(red: red, green: green, blue: blue).opacity(opacity)
    }

    private enum CodingKeys: String, CodingKey {
        case red
        case green
        case blue
        case opacity
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            red: try container.decodeIfPresent(Double.self, forKey: .red) ?? Self.developerBlue.red,
            green: try container.decodeIfPresent(Double.self, forKey: .green) ?? Self.developerBlue.green,
            blue: try container.decodeIfPresent(Double.self, forKey: .blue) ?? Self.developerBlue.blue,
            opacity: try container.decodeIfPresent(Double.self, forKey: .opacity) ?? 1
        )
    }

    private static func clampedChannel(_ value: Double) -> Double {
        guard value.isFinite else {
            return 1
        }

        return min(max(value, 0), 1)
    }
}

/// A richer generated-signature view with tunable style parameters.
public struct ProgrammaticSignatureView: View {
    private let text: String
    private let style: ProgrammaticSignatureStyle
    private let animatesOnAppear: Bool
    private let animationDuration: TimeInterval?

    public init(
        _ text: String,
        style: ProgrammaticSignatureStyle = .default,
        animatesOnAppear: Bool = true,
        animationDuration: TimeInterval? = nil
    ) {
        self.text = text
        self.style = style
        self.animatesOnAppear = animatesOnAppear
        self.animationDuration = animationDuration
    }

    public var body: some View {
        SignedSignatureView(
            text,
            color: style.ink.color,
            lineWidth: CGFloat(style.lineWidth),
            animatesOnAppear: animatesOnAppear,
            animationDelay: style.animationDelay,
            animationDuration: animationDuration,
            characterSpacing: CGFloat(style.characterSpacing),
            wordSpacing: CGFloat(style.wordSpacing),
            style: style
        )
    }
}

#Preview("Programmatic Signature Styles") {
    VStack(alignment: .leading, spacing: 22) {
        ProgrammaticSignatureView("Your Name", animatesOnAppear: false)
            .frame(height: 58)

        ProgrammaticSignatureView(
            "Your Name",
            style: ProgrammaticSignatureStyle(
                ink: SignatureInk(red: 0.06, green: 0.24, blue: 0.78),
                lineWidth: 3.8,
                slant: 0.34,
                characterSpacing: -0.04,
                roundedness: 0.95,
                baselineWobble: 0.75,
                scaleVariance: 0.8,
                flourishStrength: 1.16,
                uppercaseEmphasis: 1.04,
                replaySpeed: 1.15,
                seed: 42
            ),
            animatesOnAppear: false
        )
        .frame(height: 58)

        ProgrammaticSignatureView(
            "Your Name",
            style: ProgrammaticSignatureStyle(
                ink: SignatureInk(red: 0.02, green: 0.08, blue: 0.14),
                lineWidth: 2.4,
                slant: 0.1,
                characterSpacing: 0.01,
                roundedness: 0.1,
                baselineWobble: 0.2,
                scaleVariance: 0.2,
                flourishStrength: 0.88,
                uppercaseEmphasis: 0.92,
                replaySpeed: 0.9,
                seed: 108
            ),
            animatesOnAppear: false
        )
        .frame(height: 58)
    }
    .padding()
    .frame(width: 360)
}
