import Foundation
import SwiftUI

#if os(iOS) || os(tvOS) || os(visionOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// A reusable settings-footer card that pairs a developer profile image, the
/// host app icon, thank-you copy, and a signature view.
public struct DeveloperSignatureCard: View {
    private let signatureContent: AnyView
    private let personalizationMessage: String
    private let developerName: String
    private let role: String
    private let thankYouTitle: String
    private let thankYouMessage: String?
    private let profileImage: Image
    private let appIconImage: Image?
    private let showsAppIcon: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var didAppear = DeveloperSignatureRuntime.isRunningInPreviews
    @State private var didRevealVisibleSignature = DeveloperSignatureRuntime.isRunningInPreviews
    @State private var signatureReplayToken = 0

    /// Creates a card from an image-based signature.
    ///
    /// - Parameters:
    ///   - signatureImage: Static signature image. It is resized to fit the
    ///     signature slot.
    ///   - personalizationMessage: App-specific note shown under the thank-you
    ///     title.
    ///   - developerName: Name shown in the profile row.
    ///   - role: Role label shown under the name.
    ///   - thankYouTitle: Optional custom title. Defaults to the host app name.
    ///   - thankYouMessage: Optional secondary thank-you copy.
    ///   - profileImage: Profile image. Defaults to a generic system
    ///     placeholder so apps can opt into their own image assets.
    ///   - appIconImage: Optional explicit app icon. If nil, the card attempts
    ///     to read the host app icon from the main bundle.
    ///   - showsAppIcon: Controls whether the app icon appears beside the
    ///     profile image.
    public init(
        signatureImage: Image,
        personalizationMessage: String,
        developerName: String = "Andreas Ink",
        role: String = "Developer",
        thankYouTitle: String? = nil,
        thankYouMessage: String? = nil,
        profileImage: Image? = nil,
        appIconImage: Image? = nil,
        showsAppIcon: Bool = true
    ) {
        self.signatureContent = AnyView(signatureImage.resizable().scaledToFit())
        self.personalizationMessage = personalizationMessage
        self.developerName = developerName
        self.role = role
        self.thankYouTitle = thankYouTitle ?? Self.defaultThankYouTitle()
        self.thankYouMessage = thankYouMessage
        self.profileImage = profileImage ?? DeveloperSignatureAssets.defaultProfileImage
        self.appIconImage = appIconImage
        self.showsAppIcon = showsAppIcon
    }

    /// Creates a card from any SwiftUI signature view.
    public init<Signature: View>(
        signature: Signature,
        personalizationMessage: String,
        developerName: String = "Andreas Ink",
        role: String = "Developer",
        thankYouTitle: String? = nil,
        thankYouMessage: String? = nil,
        profileImage: Image? = nil,
        appIconImage: Image? = nil,
        showsAppIcon: Bool = true
    ) {
        self.signatureContent = AnyView(signature)
        self.personalizationMessage = personalizationMessage
        self.developerName = developerName
        self.role = role
        self.thankYouTitle = thankYouTitle ?? Self.defaultThankYouTitle()
        self.thankYouMessage = thankYouMessage
        self.profileImage = profileImage ?? DeveloperSignatureAssets.defaultProfileImage
        self.appIconImage = appIconImage
        self.showsAppIcon = showsAppIcon
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                DeveloperSignatureProfileStack(
                    profileImage: profileImage,
                    appIconImage: appIconImage,
                    showsAppIcon: showsAppIcon
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(developerName)
                        .font(.headline)
                    Text(role)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(thankYouTitle)
                    .font(.title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)

                if let thankYouMessage, !thankYouMessage.isEmpty {
                    Text(thankYouMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(personalizationMessage)
                    .font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }

            signatureContent
                .id(signatureReplayToken)
                .frame(maxWidth: 220, maxHeight: 56, alignment: .leading)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(didAppear ? 1 : 0)
        .offset(y: reduceMotion || didAppear ? 0 : 8)
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.32),
            value: didAppear
        )
        .onAppear {
            didAppear = true
        }
        .modifier(DeveloperSignatureVisibilityModifier {
            revealSignatureWhenVisible()
        })
        .accessibilityElement(children: .combine)
    }

    private func revealSignatureWhenVisible() {
        guard !didRevealVisibleSignature else { return }
        didRevealVisibleSignature = true

        if reduceMotion {
            return
        }

        signatureReplayToken += 1
    }

    private static func defaultThankYouTitle() -> String {
        "Thank you for using \(DeveloperSignatureHostApp.name)"
    }
}

/// Convenience wrapper for Andreas Ink's current card: app icon, profile image,
/// name/role row, thank-you copy, and animated signature.
public struct AndreasDeveloperSignatureCard: View {
    private let personalizationMessage: String
    private let developerName: String
    private let role: String
    private let thankYouTitle: String?
    private let thankYouMessage: String?
    private let profileImage: Image?
    private let appIconImage: Image?
    private let showsAppIcon: Bool
    private let signatureColor: Color
    private let signatureLineWidth: CGFloat
    private let signatureAnimatesOnAppear: Bool
    private let signatureAnimationDelay: TimeInterval

    public init(
        personalizationMessage: String,
        developerName: String = "Andreas Ink",
        role: String = "Developer",
        thankYouTitle: String? = nil,
        thankYouMessage: String? = nil,
        profileImage: Image? = nil,
        appIconImage: Image? = nil,
        showsAppIcon: Bool = true,
        signatureColor: Color = Color(red: 0.0, green: 0.16, blue: 0.95),
        signatureLineWidth: CGFloat = 3.6,
        signatureAnimatesOnAppear: Bool = true,
        signatureAnimationDelay: TimeInterval = 1.4
    ) {
        self.personalizationMessage = personalizationMessage
        self.developerName = developerName
        self.role = role
        self.thankYouTitle = thankYouTitle
        self.thankYouMessage = thankYouMessage
        self.profileImage = profileImage
        self.appIconImage = appIconImage
        self.showsAppIcon = showsAppIcon
        self.signatureColor = signatureColor
        self.signatureLineWidth = signatureLineWidth
        self.signatureAnimatesOnAppear = signatureAnimatesOnAppear
        self.signatureAnimationDelay = signatureAnimationDelay
    }

    public var body: some View {
        DeveloperSignatureCard(
            signature: signatureView,
            personalizationMessage: personalizationMessage,
            developerName: developerName,
            role: role,
            thankYouTitle: thankYouTitle,
            thankYouMessage: thankYouMessage,
            profileImage: profileImage ?? DeveloperSignatureAssets.andreasProfileImage,
            appIconImage: appIconImage,
            showsAppIcon: showsAppIcon
        )
    }

    @ViewBuilder
    private var signatureView: some View {
        if let capturedSignature = AndreasSignatureResource.signature {
            CapturedSignatureReplayView(
                signature: capturedSignature,
                color: signatureColor,
                lineWidth: signatureLineWidth,
                animatesOnAppear: signatureAnimatesOnAppear,
                animationDelay: signatureAnimationDelay,
                trimsWhitespace: true
            )
        } else {
            AndreasSignatureView(
                color: signatureColor,
                lineWidth: signatureLineWidth,
                animatesOnAppear: signatureAnimatesOnAppear,
                animationDelay: signatureAnimationDelay
            )
        }
    }
}

/// Public image helpers for consumers that want to compose their own card.
public enum DeveloperSignatureAssets {
    public static var andreasProfileImage: Image {
        guard
            let url = Bundle.module.url(forResource: "AndreasProfile", withExtension: "png"),
            let data = try? Data(contentsOf: url)
        else {
            return defaultProfileImage
        }

        #if os(iOS) || os(tvOS) || os(visionOS)
        guard let image = UIImage(data: data) else { return defaultProfileImage }
        return Image(uiImage: image)
        #elseif os(macOS)
        guard let image = NSImage(data: data) else { return defaultProfileImage }
        return Image(nsImage: image)
        #else
        return defaultProfileImage
        #endif
    }

    public static var defaultProfileImage: Image {
        Image(systemName: "person.crop.circle.fill")
    }
}

private struct DeveloperSignatureVisibilityModifier: ViewModifier {
    let onVisible: () -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *) {
            content.onScrollVisibilityChange(threshold: 0.45) { isVisible in
                if isVisible {
                    onVisible()
                }
            }
        } else {
            content.onAppear(perform: onVisible)
        }
    }
}

private struct DeveloperSignatureProfileStack: View {
    let profileImage: Image
    let appIconImage: Image?
    let showsAppIcon: Bool

    var body: some View {
        HStack(spacing: -14) {
            if showsAppIcon, let appIcon = appIconImage ?? DeveloperSignatureHostApp.icon {
                DeveloperSignatureAvatar(image: appIcon, size: 54, cornerRadius: 13)
                    .zIndex(1)
            }

            DeveloperSignatureAvatar(image: profileImage, size: 54, cornerRadius: 27)
        }
        .accessibilityHidden(true)
    }
}

private struct DeveloperSignatureAvatar: View {
    let image: Image
    let size: CGFloat
    let cornerRadius: CGFloat

    var body: some View {
        image
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
            }
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.background)
            }
    }
}

private enum DeveloperSignatureHostApp {
    static var name: String {
        let displayName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        let bundleName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
        return displayName ?? bundleName ?? "this app"
    }

    @MainActor
    static var icon: Image? {
        #if os(iOS) || os(tvOS) || os(visionOS)
        guard
            let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
            let primaryIcon = icons["CFBundlePrimaryIcon"] as? [String: Any],
            let iconFiles = primaryIcon["CFBundleIconFiles"] as? [String],
            let iconName = iconFiles.last,
            let uiImage = UIImage(named: iconName)
        else {
            return nil
        }
        return Image(uiImage: uiImage)
        #elseif os(macOS)
        return Image(nsImage: NSApplication.shared.applicationIconImage)
        #else
        return nil
        #endif
    }
}

private enum DeveloperSignatureRuntime {
    static var isRunningInPreviews: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }
}

#Preview {
    List {
        Section("Settings") {
            Label("Help & About", systemImage: "questionmark.circle")
            AndreasDeveloperSignatureCard(
                personalizationMessage: "WalkLock is built to help you turn movement into real phone freedom.",
                signatureAnimatesOnAppear: false
            )
        }
    }
}
