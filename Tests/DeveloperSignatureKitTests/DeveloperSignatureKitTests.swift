import SwiftUI
import XCTest
@testable import DeveloperSignatureKit

final class DeveloperSignatureKitTests: XCTestCase {
    @MainActor
    func testAndreasCardCanBeConstructed() {
        _ = AndreasDeveloperSignatureCard(
            personalizationMessage: "Thanks for using this app.",
            signatureAnimatesOnAppear: false
        )
    }

    @MainActor
    func testBundledAndreasProfileImageCanBeConstructed() {
        _ = DeveloperSignatureAssets.andreasProfileImage
    }

    @MainActor
    func testGenericCardAcceptsCustomImagesAndSignature() {
        _ = DeveloperSignatureCard(
            signature: Text("Signature"),
            personalizationMessage: "A custom message.",
            developerName: "Taylor Developer",
            role: "Maker",
            profileImage: Image(systemName: "person.crop.circle.fill"),
            appIconImage: Image(systemName: "app.fill")
        )
    }

    @MainActor
    func testSignatureCanBeConstructedWithoutAnimation() {
        _ = AndreasSignatureView(animatesOnAppear: false, animationDelay: 0)
    }

    @MainActor
    func testSignedSignatureCanBeConstructedWithoutAnimation() {
        _ = SignedSignatureView("Andreas Ink", animatesOnAppear: false, animationDelay: 0)
    }

    @MainActor
    func testGenericCardAcceptsSignedSignatureView() {
        _ = DeveloperSignatureCard(
            signature: SignedSignatureView("Taylor Developer", animatesOnAppear: false),
            personalizationMessage: "A custom message.",
            developerName: "Taylor Developer",
            role: "Maker",
            profileImage: Image(systemName: "person.crop.circle.fill"),
            appIconImage: Image(systemName: "app.fill")
        )
    }

    func testSignedAlphabetSupportsUppercaseAlphabet() {
        XCTAssertTrue(SignedSignatureAlphabet.canRender("ABCDEFGHIJKLMNOPQRSTUVWXYZ"))
        XCTAssertEqual(
            SignedSignatureAlphabet.unsupportedCharacters(in: "ABCDEFGHIJKLMNOPQRSTUVWXYZ"),
            []
        )
    }

    func testSignedAlphabetSupportsLowercaseSpacesAndPunctuation() {
        XCTAssertTrue(SignedSignatureAlphabet.canRender("anne-marie o'neil."))
        XCTAssertTrue(SignedSignatureAlphabet.canRender("Anne-Marie O’Neil."))
    }

    func testSignedAlphabetFoldsSimpleDiacritics() {
        XCTAssertTrue(SignedSignatureAlphabet.canRender("José Alvarez"))
    }

    func testSignedAlphabetReportsUnsupportedCharactersInFirstSeenOrder() {
        XCTAssertEqual(
            SignedSignatureAlphabet.unsupportedCharacters(in: "Ava 2.0! #2"),
            ["2", "0", "!", "#"]
        )
    }

    func testSignedAlphabetAllowsEmptyStrings() {
        XCTAssertTrue(SignedSignatureAlphabet.canRender(""))
        XCTAssertEqual(SignedSignatureAlphabet.unsupportedCharacters(in: ""), [])
    }

    @MainActor
    func testProgrammaticSignatureCanBeConstructedWithoutAnimation() {
        _ = ProgrammaticSignatureView(
            "Taylor Developer",
            style: ProgrammaticSignatureStyle(
                lineWidth: 2.8,
                slant: 0.18,
                roundedness: 0.25,
                baselineWobble: 0.5,
                scaleVariance: 0.3,
                flourishStrength: 0.95,
                replaySpeed: 1.2,
                seed: 12
            ),
            animatesOnAppear: false
        )
    }

    func testProgrammaticSignatureStyleRoundTripsThroughJSON() throws {
        let style = ProgrammaticSignatureStyle(
            ink: SignatureInk(red: 0.1, green: 0.2, blue: 0.3, opacity: 0.8),
            lineWidth: 4.1,
            slant: 0.31,
            characterSpacing: -0.04,
            wordSpacing: 0.42,
            roundedness: 0.2,
            baselineWobble: 0.6,
            scaleVariance: 0.7,
            flourishStrength: 1.2,
            uppercaseEmphasis: 1.1,
            replaySpeed: 1.4,
            animationDelay: 0.05,
            seed: 123
        )

        let data = try JSONEncoder().encode(style)
        let decoded = try JSONDecoder().decode(ProgrammaticSignatureStyle.self, from: data)

        XCTAssertEqual(decoded, style)
    }

    func testProgrammaticSignatureStyleClampsExtremeValues() throws {
        var style = ProgrammaticSignatureStyle(
            ink: SignatureInk(red: -1, green: 0.5, blue: 2, opacity: 4),
            lineWidth: -10,
            slant: 2,
            characterSpacing: -1,
            wordSpacing: 10,
            roundedness: 8,
            baselineWobble: -0.3,
            scaleVariance: 3,
            flourishStrength: 10,
            uppercaseEmphasis: 0.1,
            replaySpeed: 0,
            animationDelay: -1,
            seed: 123
        )

        XCTAssertEqual(style.ink.red, 0)
        XCTAssertEqual(style.ink.green, 0.5)
        XCTAssertEqual(style.ink.blue, 1)
        XCTAssertEqual(style.ink.opacity, 1)
        XCTAssertEqual(style.lineWidth, 1.0)
        XCTAssertEqual(style.slant, 0.60)
        XCTAssertEqual(style.characterSpacing, -0.12)
        XCTAssertEqual(style.wordSpacing, 0.80)
        XCTAssertEqual(style.roundedness, 1.0)
        XCTAssertEqual(style.baselineWobble, 0.0)
        XCTAssertEqual(style.scaleVariance, 1.0)
        XCTAssertEqual(style.flourishStrength, 1.50)
        XCTAssertEqual(style.uppercaseEmphasis, 0.70)
        XCTAssertEqual(style.replaySpeed, 0.25)
        XCTAssertEqual(style.animationDelay, 0.0)

        style.lineWidth = 99
        style.roundedness = -4
        style.replaySpeed = 99

        XCTAssertEqual(style.lineWidth, 8.0)
        XCTAssertEqual(style.roundedness, 0.0)
        XCTAssertEqual(style.replaySpeed, 3.0)
    }

    func testProgrammaticSignatureStyleDecodingClampsPersistedValues() throws {
        let json = """
        {
          "ink": { "red": 2, "green": -1, "blue": 0.25, "opacity": 9 },
          "lineWidth": 99,
          "slant": -99,
          "characterSpacing": 99,
          "wordSpacing": -99,
          "roundedness": -2,
          "baselineWobble": 7,
          "scaleVariance": -7,
          "flourishStrength": 4,
          "uppercaseEmphasis": 4,
          "replaySpeed": 99,
          "animationDelay": 99,
          "seed": 44
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(ProgrammaticSignatureStyle.self, from: json)

        XCTAssertEqual(decoded.ink.red, 1)
        XCTAssertEqual(decoded.ink.green, 0)
        XCTAssertEqual(decoded.ink.blue, 0.25)
        XCTAssertEqual(decoded.ink.opacity, 1)
        XCTAssertEqual(decoded.lineWidth, 8.0)
        XCTAssertEqual(decoded.slant, -0.25)
        XCTAssertEqual(decoded.characterSpacing, 0.16)
        XCTAssertEqual(decoded.wordSpacing, 0.12)
        XCTAssertEqual(decoded.roundedness, 0.0)
        XCTAssertEqual(decoded.baselineWobble, 1.0)
        XCTAssertEqual(decoded.scaleVariance, 0.0)
        XCTAssertEqual(decoded.flourishStrength, 1.50)
        XCTAssertEqual(decoded.uppercaseEmphasis, 1.35)
        XCTAssertEqual(decoded.replaySpeed, 3.0)
        XCTAssertEqual(decoded.animationDelay, 5.0)
        XCTAssertEqual(decoded.seed, 44)
    }

    func testCapturedSignatureRoundTripsThroughJSON() throws {
        let data = try CapturedSignature.sample.jsonData()
        let decoded = try CapturedSignature(jsonData: data)

        XCTAssertEqual(decoded, CapturedSignature.sample)
    }

    func testBundledAndreasSignatureLoadsFromResource() throws {
        let signature = try XCTUnwrap(AndreasSignatureResource.signature)

        XCTAssertEqual(signature.formatVersion, CapturedSignature.currentFormatVersion)
        XCTAssertEqual(signature.strokes.count, 5)
        XCTAssertGreaterThan(signature.duration, 0)
        XCTAssertEqual(signature.createdAt, Date(timeIntervalSinceReferenceDate: 0))
        XCTAssertTrue(signature.strokes.flatMap(\.points).allSatisfy { $0.force == nil })
    }

    func testCapturedSignatureRejectsFutureFormatVersion() throws {
        let futureSignature = CapturedSignature(
            formatVersion: CapturedSignature.currentFormatVersion + 1,
            strokes: []
        )
        let data = try futureSignature.jsonData()

        XCTAssertThrowsError(try CapturedSignature(jsonData: data)) { error in
            XCTAssertEqual(
                error as? CapturedSignatureError,
                .unsupportedFormatVersion(CapturedSignature.currentFormatVersion + 1)
            )
        }
    }

    func testCapturedSignatureRejectsMalformedPersistedData() throws {
        let malformedCases: [(CapturedSignature, CapturedSignatureError)] = [
            (
                CapturedSignature(
                    canvasSize: SignatureCanvasSize(width: 0, height: 120),
                    strokes: CapturedSignature.sample.strokes,
                    duration: 1,
                    createdAt: Date(timeIntervalSince1970: 0)
                ),
                .invalidCanvasSize
            ),
            (
                CapturedSignature(
                    strokes: [],
                    duration: 0,
                    createdAt: Date(timeIntervalSince1970: 0)
                ),
                .emptySignature
            ),
            (
                CapturedSignature(
                    canvasSize: SignatureCanvasSize(width: 320, height: 120),
                    strokes: [
                        CapturedSignatureStroke(points: [
                            CapturedSignaturePoint(x: 0.2, y: 0.2, timeOffset: 0)
                        ])
                    ],
                    duration: 0,
                    createdAt: Date(timeIntervalSince1970: 0)
                ),
                .emptyStroke
            ),
            (
                CapturedSignature(
                    canvasSize: SignatureCanvasSize(width: 320, height: 120),
                    strokes: [
                        CapturedSignatureStroke(points: [
                            CapturedSignaturePoint(x: 0.2, y: 0.2, timeOffset: 0.2),
                            CapturedSignaturePoint(x: 0.3, y: 0.3, timeOffset: 0.1)
                        ])
                    ],
                    duration: 0.2,
                    createdAt: Date(timeIntervalSince1970: 0)
                ),
                .nonMonotonicTiming
            ),
            (
                CapturedSignature(
                    canvasSize: SignatureCanvasSize(width: 320, height: 120),
                    strokes: [
                        CapturedSignatureStroke(points: [
                            CapturedSignaturePoint(x: 0.2, y: 0.2, timeOffset: 0),
                            CapturedSignaturePoint(x: 1.4, y: 0.3, timeOffset: 0.1)
                        ])
                    ],
                    duration: 0.1,
                    createdAt: Date(timeIntervalSince1970: 0)
                ),
                .invalidPoint
            ),
            (
                CapturedSignature(
                    canvasSize: SignatureCanvasSize(width: 320, height: 120),
                    strokes: [
                        CapturedSignatureStroke(
                            points: [
                                CapturedSignaturePoint(x: 0.2, y: 0.2, timeOffset: 0),
                                CapturedSignaturePoint(x: 0.4, y: 0.3, timeOffset: 0.4)
                            ],
                            lineWidth: -1
                        )
                    ],
                    duration: 0.4,
                    createdAt: Date(timeIntervalSince1970: 0)
                ),
                .invalidLineWidth
            ),
            (
                CapturedSignature(
                    canvasSize: SignatureCanvasSize(width: 320, height: 120),
                    strokes: [
                        CapturedSignatureStroke(points: [
                            CapturedSignaturePoint(x: 0.2, y: 0.2, timeOffset: 0),
                            CapturedSignaturePoint(x: 0.4, y: 0.3, timeOffset: 0.4)
                        ])
                    ],
                    duration: 0.1,
                    createdAt: Date(timeIntervalSince1970: 0)
                ),
                .invalidDuration
            )
        ]

        for (signature, expectedError) in malformedCases {
            let data = try signature.jsonData()

            XCTAssertThrowsError(try CapturedSignature(jsonData: data)) { error in
                XCTAssertEqual(error as? CapturedSignatureError, expectedError)
            }
        }
    }

    @MainActor
    func testCapturedSignatureReplayCanBeConstructedWithoutAnimation() {
        _ = CapturedSignatureReplayView(
            signature: .sample,
            color: .blue,
            animatesOnAppear: false,
            animationDelay: 0,
            trimsWhitespace: false
        )
    }

    @MainActor
    func testCapturedSignatureReplayCanUsePrecomputedRenderModel() {
        let renderModel = CapturedSignatureRenderModel(signature: .sample)

        _ = CapturedSignatureReplayView(
            renderModel: renderModel,
            color: .blue,
            animatesOnAppear: false,
            animationDelay: 0
        )
    }
}
