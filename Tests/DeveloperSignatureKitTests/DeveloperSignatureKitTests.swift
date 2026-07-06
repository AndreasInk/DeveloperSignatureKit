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
}
