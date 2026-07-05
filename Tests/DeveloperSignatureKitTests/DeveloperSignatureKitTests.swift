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
}
