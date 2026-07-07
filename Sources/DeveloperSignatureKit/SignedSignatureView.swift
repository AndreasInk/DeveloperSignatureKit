import Foundation
import SwiftUI

/// Validation helpers for the string-driven signature renderer.
public enum SignedSignatureAlphabet {
    /// Characters the built-in signed alphabet can render.
    public static let supportedCharacters: Set<Character> = Set(
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz -'.’"
    )

    /// Returns true when every character in `text` can be rendered.
    public static func canRender(_ text: String) -> Bool {
        unsupportedCharacters(in: text).isEmpty
    }

    /// Returns unsupported characters in first-seen order, without duplicates.
    public static func unsupportedCharacters(in text: String) -> [Character] {
        var seen = Set<Character>()
        var unsupported: [Character] = []

        for character in text where glyphKey(for: character) == nil {
            if seen.insert(character).inserted {
                unsupported.append(character)
            }
        }

        return unsupported
    }

    public static func isSupported(_ character: Character) -> Bool {
        glyphKey(for: character) != nil
    }

    static func glyphKey(for character: Character) -> Character? {
        if character == "’" {
            return "'"
        }

        if character == " " {
            return " "
        }

        let normalized = String(character)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .uppercased()

        guard normalized.count == 1, let key = normalized.first else {
            return nil
        }

        return renderableKeys.contains(key) ? key : nil
    }

    static func rendersAsLowercase(_ character: Character) -> Bool {
        String(character).rangeOfCharacter(from: .lowercaseLetters) != nil
    }

    private static let renderableKeys: Set<Character> = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ-'.")
}

/// A SwiftUI vector signature generated from a developer name string.
///
/// Pass a name such as `SignedSignatureView("Taylor Lee")` and the view renders
/// it using the package's built-in handwritten alphabet. Unsupported characters
/// are skipped by the renderer and can be detected with
/// `SignedSignatureAlphabet.unsupportedCharacters(in:)`.
public struct SignedSignatureView: View {
    private let text: String
    private let color: Color
    private let lineWidth: CGFloat
    private let animatesOnAppear: Bool
    private let animationDelay: TimeInterval
    private let animationDuration: TimeInterval?
    private let characterSpacing: CGFloat
    private let wordSpacing: CGFloat
    private let style: ProgrammaticSignatureStyle

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealProgress: CGFloat = 0
    @State private var animationTask: Task<Void, Never>?

    public init(
        _ text: String,
        color: Color = Color(red: 0.0, green: 0.16, blue: 0.95),
        lineWidth: CGFloat = 3.2,
        animatesOnAppear: Bool = true,
        animationDelay: TimeInterval = 0.18,
        animationDuration: TimeInterval? = nil,
        characterSpacing: CGFloat = -0.025,
        wordSpacing: CGFloat = 0.34,
        style: ProgrammaticSignatureStyle = .default
    ) {
        self.text = text
        self.color = color
        self.lineWidth = lineWidth
        self.animatesOnAppear = animatesOnAppear
        self.animationDelay = animationDelay
        self.animationDuration = animationDuration
        self.characterSpacing = characterSpacing
        self.wordSpacing = wordSpacing
        self.style = style
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = SignedSignatureLayout(
                text: text,
                characterSpacing: characterSpacing,
                wordSpacing: wordSpacing,
                style: style
            )
            let scale = layout.scale(in: proxy.size)

            ZStack {
                ForEach(SignedSignatureLineCap.allCases) { lineCap in
                    layout.path(in: proxy.size, lineCap: lineCap)
                        .trim(from: 0, to: renderedProgress)
                        .stroke(
                            color,
                            style: StrokeStyle(
                                lineWidth: scaledLineWidth(scale: scale),
                                lineCap: resolvedLineCap(for: lineCap),
                                lineJoin: resolvedLineJoin(for: lineCap)
                            )
                        )
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .leading)
        }
        .aspectRatio(
            SignedSignatureLayout.aspectRatio(
                for: text,
                characterSpacing: characterSpacing,
                wordSpacing: wordSpacing,
                style: style
            ),
            contentMode: .fit
        )
        .onAppear(perform: animateSignatureIfNeeded)
        .onChange(of: text) { _, _ in
            animateSignatureIfNeeded()
        }
        .onDisappear {
            animationTask?.cancel()
        }
        .accessibilityLabel("Signature for \(text)")
    }

    private var renderedProgress: CGFloat {
        if animatesOnAppear, !reduceMotion {
            return revealProgress
        }

        return 1
    }

    private var resolvedAnimationDuration: TimeInterval {
        if let animationDuration {
            return max(0.01, animationDuration)
        }

        let renderableCount = text.reduce(0) { count, character in
            SignedSignatureAlphabet.glyphKey(for: character) == nil ? count : count + 1
        }

        let baseDuration = min(2.4, max(0.7, Double(renderableCount) * 0.09))
        return baseDuration / max(0.1, style.replaySpeed)
    }

    private func scaledLineWidth(scale: CGFloat) -> CGFloat {
        max(1.1, lineWidth * scale / 46)
    }

    private func resolvedLineCap(for lineCap: SignedSignatureLineCap) -> CGLineCap {
        guard lineCap == .round else {
            return lineCap.strokeLineCap
        }

        return style.roundedness >= 0.5 ? .round : .butt
    }

    private func resolvedLineJoin(for lineCap: SignedSignatureLineCap) -> CGLineJoin {
        guard lineCap == .round else {
            return lineCap.strokeLineJoin
        }

        return style.roundedness >= 0.5 ? .round : .miter
    }

    private func animateSignatureIfNeeded() {
        animationTask?.cancel()

        guard animatesOnAppear, !reduceMotion else {
            revealProgress = 1
            return
        }

        revealProgress = 0
        animationTask = Task { @MainActor in
            let startDelay = animationDelay.isFinite ? max(0, animationDelay) : 0
            try? await Task.sleep(nanoseconds: UInt64(startDelay * 1_000_000_000))

            guard !Task.isCancelled else { return }

            withAnimation(.easeInOut(duration: resolvedAnimationDuration)) {
                revealProgress = 1
            }
        }
    }
}

private struct SignedSignatureLayout {
    private let glyphs: [SignedSignatureLaidOutGlyph]
    private let characterSpacing: CGFloat
    private let wordSpacing: CGFloat
    private let style: ProgrammaticSignatureStyle

    init(text: String, characterSpacing: CGFloat, wordSpacing: CGFloat, style: ProgrammaticSignatureStyle) {
        self.glyphs = text.enumerated().compactMap { index, character -> SignedSignatureLaidOutGlyph? in
            guard let key = SignedSignatureAlphabet.glyphKey(for: character) else {
                return nil
            }

            if key == " " {
                return SignedSignatureLaidOutGlyph(
                    glyph: .space(width: wordSpacing),
                    scale: 1,
                    yOffset: 0,
                    flourishScale: 1
                )
            }

            guard let glyph = SignedSignatureGlyph.alphabet[key] else {
                return nil
            }

            let wobble = SignedSignaturePersonalization.value(
                seed: style.seed,
                index: index,
                salt: 17,
                amplitude: CGFloat(style.baselineWobble)
            )
            let variance = SignedSignaturePersonalization.value(
                seed: style.seed,
                index: index,
                salt: 29,
                amplitude: CGFloat(style.scaleVariance)
            )
            let flourishScale = key == "A" || key == "I" || key == "T" ? CGFloat(style.flourishStrength) : 1

            if SignedSignatureAlphabet.rendersAsLowercase(character) {
                return SignedSignatureLaidOutGlyph(
                    glyph: glyph,
                    scale: max(0.35, 0.58 + variance * 0.12),
                    yOffset: 0.30 + wobble * 0.05,
                    flourishScale: flourishScale
                )
            }

            return SignedSignatureLaidOutGlyph(
                glyph: glyph,
                scale: max(0.55, CGFloat(style.uppercaseEmphasis) + variance * 0.10),
                yOffset: wobble * 0.04,
                flourishScale: flourishScale
            )
        }
        self.characterSpacing = characterSpacing
        self.wordSpacing = wordSpacing
        self.style = style
    }

    static func aspectRatio(
        for text: String,
        characterSpacing: CGFloat,
        wordSpacing: CGFloat,
        style: ProgrammaticSignatureStyle
    ) -> CGFloat {
        let layout = SignedSignatureLayout(
            text: text,
            characterSpacing: characterSpacing,
            wordSpacing: wordSpacing,
            style: style
        )
        return max(1, layout.totalWidth)
    }

    var totalWidth: CGFloat {
        guard !glyphs.isEmpty else {
            return 1
        }

        let glyphWidth = glyphs.reduce(CGFloat.zero) { partial, glyph in
            partial + glyph.advanceWidth
        }
        return glyphWidth + CGFloat(max(0, glyphs.count - 1)) * characterSpacing
    }

    func scale(in size: CGSize) -> CGFloat {
        guard totalWidth > 0 else {
            return min(size.width, size.height)
        }

        return max(0.1, min(size.width / totalWidth, size.height))
    }

    func path(in size: CGSize, lineCap: SignedSignatureLineCap) -> Path {
        var path = Path()
        let scale = scale(in: size)
        var xOffset = CGFloat.zero
        let yOffset = (size.height - scale) / 2

        for glyph in glyphs {
            glyph.append(
                to: &path,
                xOffset: xOffset,
                yOffset: yOffset,
                scale: scale,
                lineCap: lineCap,
                slant: CGFloat(style.slant)
            )
            xOffset += glyph.advanceWidth + characterSpacing
        }

        return path
    }
}

private struct SignedSignatureLaidOutGlyph {
    let glyph: SignedSignatureGlyph
    let scale: CGFloat
    let yOffset: CGFloat
    let flourishScale: CGFloat

    var advanceWidth: CGFloat {
        glyph.width * scale
    }

    func append(
        to path: inout Path,
        xOffset: CGFloat,
        yOffset: CGFloat,
        scale: CGFloat,
        lineCap: SignedSignatureLineCap,
        slant: CGFloat
    ) {
        glyph.append(
            to: &path,
            xOffset: xOffset,
            yOffset: yOffset,
            scale: scale,
            glyphScale: self.scale,
            glyphYOffset: self.yOffset,
            lineCap: lineCap,
            slant: slant,
            flourishScale: flourishScale
        )
    }
}

private struct SignedSignatureGlyph {
    let width: CGFloat
    let strokes: [SignedSignatureStroke]

    static func space(width: CGFloat) -> SignedSignatureGlyph {
        SignedSignatureGlyph(width: width, strokes: [])
    }

    func append(
        to path: inout Path,
        xOffset: CGFloat,
        yOffset: CGFloat,
        scale: CGFloat,
        glyphScale: CGFloat,
        glyphYOffset: CGFloat,
        lineCap: SignedSignatureLineCap,
        slant: CGFloat,
        flourishScale: CGFloat
    ) {
        for stroke in strokes where stroke.lineCap == lineCap {
            for command in stroke.commands {
                command.apply(
                    to: &path,
                    xOffset: xOffset,
                    yOffset: yOffset,
                    scale: scale,
                    glyphScale: glyphScale,
                    glyphYOffset: glyphYOffset,
                    slant: slant,
                    flourishScale: flourishScale
                )
            }
        }
    }

    static let alphabet: [Character: SignedSignatureGlyph] = [
        "A": glyph(0.66, [
            stroke([.move(0.06, 0.84), .curve(0.20, 0.66, 0.32, 0.26, 0.45, 0.08), .curve(0.53, -0.02, 0.51, 0.61, 0.58, 0.86)]),
            stroke([.move(0.16, 0.60), .curve(0.32, 0.51, 0.49, 0.48, 0.64, 0.45)])
        ]),
        "B": glyph(0.64, [
            stroke([.move(0.12, 0.84), .curve(0.16, 0.58, 0.16, 0.30, 0.14, 0.12)]),
            stroke([.move(0.15, 0.16), .curve(0.46, 0.02, 0.63, 0.30, 0.34, 0.45), .curve(0.67, 0.47, 0.61, 0.86, 0.16, 0.78)])
        ]),
        "C": glyph(0.62, [
            stroke([.move(0.54, 0.24), .curve(0.32, 0.06, 0.07, 0.24, 0.10, 0.51), .curve(0.13, 0.82, 0.42, 0.91, 0.58, 0.70)])
        ]),
        "D": glyph(0.68, [
            stroke([.move(0.12, 0.84), .curve(0.15, 0.60, 0.15, 0.33, 0.13, 0.13)]),
            stroke([.move(0.13, 0.16), .curve(0.72, 0.08, 0.74, 0.80, 0.15, 0.80)])
        ]),
        "E": glyph(0.58, [
            stroke([.move(0.50, 0.19), .curve(0.32, 0.10, 0.14, 0.15, 0.12, 0.35), .curve(0.12, 0.48, 0.33, 0.47, 0.43, 0.43), .curve(0.21, 0.51, 0.09, 0.68, 0.20, 0.79), .curve(0.32, 0.91, 0.52, 0.81, 0.55, 0.68)])
        ]),
        "F": glyph(0.56, [
            stroke([.move(0.14, 0.84), .curve(0.18, 0.56, 0.18, 0.30, 0.15, 0.12)]),
            stroke([.move(0.17, 0.18), .curve(0.34, 0.11, 0.48, 0.12, 0.54, 0.18)]),
            stroke([.move(0.16, 0.48), .curve(0.32, 0.43, 0.44, 0.45, 0.50, 0.50)])
        ]),
        "G": glyph(0.68, [
            stroke([.move(0.58, 0.25), .curve(0.38, 0.05, 0.09, 0.20, 0.10, 0.52), .curve(0.12, 0.86, 0.50, 0.91, 0.62, 0.65), .curve(0.52, 0.58, 0.42, 0.61, 0.35, 0.69)])
        ]),
        "H": glyph(0.70, [
            stroke([.move(0.11, 0.84), .curve(0.16, 0.55, 0.17, 0.31, 0.13, 0.13)]),
            stroke([.move(0.57, 0.14), .curve(0.52, 0.43, 0.52, 0.64, 0.57, 0.84)]),
            stroke([.move(0.16, 0.50), .curve(0.30, 0.45, 0.45, 0.46, 0.56, 0.50)])
        ]),
        "I": glyph(0.50, [
            stroke([.move(0.04, 0.22), .line(0.46, 0.17)]),
            stroke([.move(0.34, 0.19), .line(0.14, 0.84)]),
            stroke([.move(0.10, 0.84), .line(0.49, 0.70)])
        ]),
        "J": glyph(0.50, [
            stroke([.move(0.36, 0.14), .curve(0.37, 0.45, 0.33, 0.74, 0.20, 0.84), .curve(0.10, 0.92, 0.02, 0.80, 0.08, 0.68)]),
            stroke([.move(0.24, 0.15), .curve(0.33, 0.10, 0.43, 0.11, 0.48, 0.17)])
        ]),
        "K": glyph(0.64, [
            stroke([.move(0.12, 0.84), .curve(0.16, 0.55, 0.16, 0.32, 0.13, 0.12)]),
            stroke([.move(0.54, 0.16), .curve(0.38, 0.32, 0.26, 0.43, 0.15, 0.52)]),
            stroke([.move(0.25, 0.46), .curve(0.38, 0.58, 0.50, 0.72, 0.59, 0.86)])
        ]),
        "L": glyph(0.56, [
            stroke([.move(0.16, 0.13), .curve(0.12, 0.38, 0.12, 0.62, 0.16, 0.82), .curve(0.29, 0.89, 0.45, 0.84, 0.54, 0.72)])
        ]),
        "M": glyph(0.86, [
            stroke([.move(0.10, 0.84), .curve(0.16, 0.54, 0.17, 0.28, 0.14, 0.13)]),
            stroke([.move(0.16, 0.18), .curve(0.28, 0.37, 0.34, 0.60, 0.40, 0.78), .curve(0.48, 0.58, 0.55, 0.35, 0.66, 0.15)]),
            stroke([.move(0.66, 0.15), .curve(0.67, 0.40, 0.72, 0.65, 0.80, 0.84)])
        ]),
        "N": glyph(0.72, [
            stroke([.move(0.11, 0.84), .curve(0.16, 0.55, 0.17, 0.31, 0.14, 0.13)]),
            stroke([.move(0.15, 0.18), .curve(0.34, 0.39, 0.46, 0.62, 0.59, 0.84), .curve(0.56, 0.58, 0.57, 0.34, 0.63, 0.14)])
        ]),
        "O": glyph(0.68, [
            stroke([.move(0.56, 0.48), .curve(0.59, 0.19, 0.31, 0.06, 0.16, 0.24), .curve(-0.02, 0.46, 0.11, 0.84, 0.37, 0.84), .curve(0.60, 0.84, 0.70, 0.61, 0.56, 0.48)])
        ]),
        "P": glyph(0.60, [
            stroke([.move(0.12, 0.84), .curve(0.16, 0.58, 0.16, 0.31, 0.14, 0.13)]),
            stroke([.move(0.14, 0.15), .curve(0.52, 0.05, 0.68, 0.36, 0.37, 0.52), .curve(0.28, 0.57, 0.19, 0.55, 0.14, 0.51)])
        ]),
        "Q": glyph(0.72, [
            stroke([.move(0.57, 0.48), .curve(0.60, 0.19, 0.32, 0.06, 0.17, 0.24), .curve(-0.01, 0.46, 0.12, 0.84, 0.38, 0.84), .curve(0.62, 0.84, 0.72, 0.61, 0.57, 0.48)]),
            stroke([.move(0.43, 0.68), .curve(0.52, 0.76, 0.61, 0.84, 0.69, 0.91)])
        ]),
        "R": glyph(0.64, [
            stroke([.move(0.12, 0.84), .curve(0.16, 0.58, 0.16, 0.31, 0.14, 0.13)]),
            stroke([.move(0.14, 0.15), .curve(0.52, 0.05, 0.68, 0.36, 0.37, 0.52), .curve(0.27, 0.57, 0.18, 0.55, 0.14, 0.51)]),
            stroke([.move(0.34, 0.51), .curve(0.43, 0.63, 0.52, 0.75, 0.60, 0.86)])
        ]),
        "S": glyph(0.56, [
            stroke([.move(0.51, 0.24), .curve(0.37, 0.08, 0.10, 0.16, 0.14, 0.38), .curve(0.18, 0.57, 0.48, 0.46, 0.50, 0.65), .curve(0.53, 0.87, 0.20, 0.92, 0.07, 0.75)])
        ]),
        "T": glyph(0.62, [
            stroke([.move(0.06, 0.17), .curve(0.25, 0.10, 0.45, 0.11, 0.60, 0.20)]),
            stroke([.move(0.34, 0.15), .curve(0.29, 0.40, 0.29, 0.64, 0.34, 0.84)])
        ]),
        "U": glyph(0.68, [
            stroke([.move(0.12, 0.16), .curve(0.08, 0.43, 0.12, 0.78, 0.33, 0.83), .curve(0.55, 0.88, 0.61, 0.48, 0.57, 0.17)])
        ]),
        "V": glyph(0.64, [
            stroke([.move(0.09, 0.16), .curve(0.19, 0.48, 0.27, 0.68, 0.35, 0.84), .curve(0.43, 0.66, 0.51, 0.43, 0.59, 0.16)])
        ]),
        "W": glyph(0.88, [
            stroke([.move(0.09, 0.16), .curve(0.14, 0.45, 0.21, 0.67, 0.30, 0.84), .curve(0.39, 0.65, 0.44, 0.43, 0.48, 0.22)]),
            stroke([.move(0.48, 0.22), .curve(0.56, 0.49, 0.62, 0.68, 0.69, 0.84), .curve(0.76, 0.65, 0.81, 0.42, 0.84, 0.16)])
        ]),
        "X": glyph(0.62, [
            stroke([.move(0.10, 0.17), .curve(0.27, 0.39, 0.42, 0.62, 0.56, 0.84)]),
            stroke([.move(0.55, 0.17), .curve(0.39, 0.38, 0.24, 0.61, 0.09, 0.84)])
        ]),
        "Y": glyph(0.62, [
            stroke([.move(0.08, 0.16), .curve(0.20, 0.38, 0.29, 0.52, 0.34, 0.60), .curve(0.44, 0.44, 0.52, 0.28, 0.58, 0.15)]),
            stroke([.move(0.34, 0.60), .curve(0.30, 0.77, 0.20, 0.94, 0.08, 0.86)])
        ]),
        "Z": glyph(0.58, [
            stroke([.move(0.08, 0.18), .curve(0.23, 0.13, 0.42, 0.12, 0.55, 0.17), .curve(0.40, 0.37, 0.24, 0.58, 0.10, 0.79), .curve(0.27, 0.87, 0.46, 0.84, 0.58, 0.75)])
        ]),
        "-": glyph(0.36, [
            stroke([.move(0.06, 0.54), .curve(0.16, 0.50, 0.26, 0.51, 0.34, 0.54)])
        ]),
        "'": glyph(0.16, [
            stroke([.move(0.10, 0.16), .curve(0.07, 0.24, 0.06, 0.30, 0.04, 0.36)])
        ]),
        ".": glyph(0.18, [
            stroke([.move(0.09, 0.80), .curve(0.14, 0.82, 0.13, 0.89, 0.08, 0.88), .curve(0.03, 0.87, 0.04, 0.80, 0.09, 0.80)])
        ])
    ]

    private static func glyph(_ width: CGFloat, _ strokes: [SignedSignatureStroke]) -> SignedSignatureGlyph {
        SignedSignatureGlyph(width: width, strokes: strokes)
    }

    private static func stroke(
        _ commands: [SignedSignatureCommand],
        lineCap: SignedSignatureLineCap = .round
    ) -> SignedSignatureStroke {
        SignedSignatureStroke(commands: commands, lineCap: lineCap)
    }
}

private struct SignedSignatureStroke {
    let commands: [SignedSignatureCommand]
    let lineCap: SignedSignatureLineCap
}

private enum SignedSignatureLineCap: CaseIterable, Identifiable {
    case round
    case flat

    var id: Self { self }

    var strokeLineCap: CGLineCap {
        switch self {
        case .round:
            return .round
        case .flat:
            return .butt
        }
    }

    var strokeLineJoin: CGLineJoin {
        switch self {
        case .round:
            return .round
        case .flat:
            return .miter
        }
    }
}

private enum SignedSignatureCommand {
    case move(CGFloat, CGFloat)
    case line(CGFloat, CGFloat)
    case curve(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)

    func apply(
        to path: inout Path,
        xOffset: CGFloat,
        yOffset: CGFloat,
        scale: CGFloat,
        glyphScale: CGFloat,
        glyphYOffset: CGFloat,
        slant: CGFloat,
        flourishScale: CGFloat
    ) {
        switch self {
        case let .move(x, y):
            path.move(to: point(
                x,
                y,
                xOffset: xOffset,
                yOffset: yOffset,
                scale: scale,
                glyphScale: glyphScale,
                glyphYOffset: glyphYOffset,
                slant: slant,
                flourishScale: flourishScale
            ))
        case let .line(x, y):
            path.addLine(to: point(
                x,
                y,
                xOffset: xOffset,
                yOffset: yOffset,
                scale: scale,
                glyphScale: glyphScale,
                glyphYOffset: glyphYOffset,
                slant: slant,
                flourishScale: flourishScale
            ))
        case let .curve(control1X, control1Y, control2X, control2Y, endX, endY):
            path.addCurve(
                to: point(
                    endX,
                    endY,
                    xOffset: xOffset,
                    yOffset: yOffset,
                    scale: scale,
                    glyphScale: glyphScale,
                    glyphYOffset: glyphYOffset,
                    slant: slant,
                    flourishScale: flourishScale
                ),
                control1: point(
                    control1X,
                    control1Y,
                    xOffset: xOffset,
                    yOffset: yOffset,
                    scale: scale,
                    glyphScale: glyphScale,
                    glyphYOffset: glyphYOffset,
                    slant: slant,
                    flourishScale: flourishScale
                ),
                control2: point(
                    control2X,
                    control2Y,
                    xOffset: xOffset,
                    yOffset: yOffset,
                    scale: scale,
                    glyphScale: glyphScale,
                    glyphYOffset: glyphYOffset,
                    slant: slant,
                    flourishScale: flourishScale
                )
            )
        }
    }

    private func point(
        _ x: CGFloat,
        _ y: CGFloat,
        xOffset: CGFloat,
        yOffset: CGFloat,
        scale: CGFloat,
        glyphScale: CGFloat,
        glyphYOffset: CGFloat,
        slant: CGFloat,
        flourishScale: CGFloat
    ) -> CGPoint {
        let centeredX = 0.5 + (x - 0.5) * flourishScale
        let slantedX = centeredX + (0.53 - y) * slant + 0.06
        return CGPoint(
            x: (xOffset + slantedX * glyphScale) * scale,
            y: yOffset + (glyphYOffset + y * glyphScale) * scale
        )
    }
}

private enum SignedSignaturePersonalization {
    static func value(seed: UInt64, index: Int, salt: UInt64, amplitude: CGFloat) -> CGFloat {
        guard amplitude > 0 else { return 0 }
        var value = seed &+ UInt64(index + 1) &* 0x9E37_79B9_7F4A_7C15 &+ salt
        value ^= value >> 30
        value &*= 0xBF58_476D_1CE4_E5B9
        value ^= value >> 27
        value &*= 0x94D0_49BB_1331_11EB
        value ^= value >> 31
        let normalized = Double(value % 10_000) / 10_000.0
        return CGFloat((normalized * 2.0 - 1.0)) * amplitude
    }
}

#Preview("Signed Signature Alphabet") {
    VStack(alignment: .leading, spacing: 14) {
        Text("A-Z validation: \(SignedSignatureAlphabet.canRender("ABCDEFGHIJKLMNOPQRSTUVWXYZ") ? "valid" : "missing characters")")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 42), spacing: 8)], spacing: 8) {
            ForEach(Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ").map(String.init), id: \.self) { letter in
                VStack(spacing: 4) {
                    SignedSignatureView(letter, animatesOnAppear: true)
                        .frame(width: 40, height: 32)
                    Text(letter)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
    .padding()
    .frame(width: 420)
}

#Preview("Signed Signature Samples") {
    VStack(alignment: .leading, spacing: 20) {
        SignedSignatureView("Andreas Ink", animatesOnAppear: true)
            .frame(height: 58)

        SignedSignatureView("Anne-Marie O'Neil", animatesOnAppear: true)
            .frame(height: 58)

        SignedSignatureView("José Alvarez", animatesOnAppear: true)
            .frame(height: 58)

        Text("Unsupported in \"Ava 2.0!\": \(String(SignedSignatureAlphabet.unsupportedCharacters(in: "Ava 2.0!")))")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
    .padding()
}

#Preview("Signed Signature Initials") {
    SignedSignatureView("AI", animatesOnAppear: true)
        .frame(width: 360, height: 240)
        .padding()
}

#Preview("Signed Signature Card") {
    DeveloperSignatureCard(
        signature: SignedSignatureView("Your Name", animatesOnAppear: true),
        personalizationMessage: "Thanks for supporting the app.",
        developerName: "Your Name",
        role: "Developer",
        profileImage: Image(systemName: "person.crop.circle.fill"),
        appIconImage: Image(systemName: "app.fill")
    )
    .padding()
    .frame(width: 360)
}
