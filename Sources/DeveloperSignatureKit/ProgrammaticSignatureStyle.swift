import Foundation
import SwiftUI

/// Tunable parameters for a generated signature.
public struct ProgrammaticSignatureStyle: Codable, Equatable, Sendable {
    public var ink: SignatureInk
    public var lineWidth: Double
    public var slant: Double
    public var characterSpacing: Double
    public var wordSpacing: Double
    public var roundedness: Double
    public var baselineWobble: Double
    public var scaleVariance: Double
    public var flourishStrength: Double
    public var uppercaseEmphasis: Double
    public var replaySpeed: Double
    public var animationDelay: Double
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
        self.lineWidth = lineWidth
        self.slant = slant
        self.characterSpacing = characterSpacing
        self.wordSpacing = wordSpacing
        self.roundedness = roundedness
        self.baselineWobble = baselineWobble
        self.scaleVariance = scaleVariance
        self.flourishStrength = flourishStrength
        self.uppercaseEmphasis = uppercaseEmphasis
        self.replaySpeed = replaySpeed
        self.animationDelay = animationDelay
        self.seed = seed
    }

    public static let `default` = ProgrammaticSignatureStyle()
}

/// Codable RGBA ink value used by captured and programmatic signatures.
public struct SignatureInk: Codable, Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var opacity: Double

    public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.opacity = opacity
    }

    public static let developerBlue = SignatureInk(red: 0.0, green: 0.16, blue: 0.95)

    public var color: Color {
        Color(red: red, green: green, blue: blue).opacity(opacity)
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
