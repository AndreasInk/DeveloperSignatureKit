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

    func testCapturedSignatureRoundTripsThroughJSON() throws {
        let data = try CapturedSignature.sample.jsonData()
        let decoded = try CapturedSignature(jsonData: data)

        XCTAssertEqual(decoded, CapturedSignature.sample)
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

    @MainActor
    func testCapturedSignatureReplayCanBeConstructedWithoutAnimation() {
        _ = CapturedSignatureReplayView(
            signature: .sample,
            animatesOnAppear: false,
            animationDelay: 0
        )
    }
}
