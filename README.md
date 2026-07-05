# DeveloperSignatureKit

Private SwiftUI package for the developer signature footer used in Andreas Ink apps.

The package owns the small product-facing card shown at the end of settings screens: app icon, Andreas profile photo, name and role row, thank-you copy, and an animated vector signature.

Explore Andreas Ink apps and projects at [andreas.ink](https://www.andreas.ink).

## Status

- Distribution: private SwiftPM repository.
- Current consumer: WalkLock settings.
- Intended future: public/open-source package after the API and naming stabilize.
- License: MIT.

## Requirements

- Swift 5.9 or later.
- iOS 17, macOS 14, tvOS 17, or visionOS 1.
- SwiftUI.

## Installation

Use Swift Package Manager:

```swift
.package(url: "https://github.com/AndreasInk/DeveloperSignatureKit.git", branch: "main")
```

Then add the `DeveloperSignatureKit` product to the app target that renders the settings footer.

## Quick Start

```swift
import DeveloperSignatureKit

AndreasDeveloperSignatureCard(
    personalizationMessage: "WalkLock is built to help you turn movement into real phone freedom. Thanks for making it part of how you protect your attention."
)
```

`AndreasDeveloperSignatureCard` uses the package-bundled profile image, the host app's main-bundle icon, the default "Andreas Ink" name card, and `AndreasSignatureView`.

## Generic Use

Use `DeveloperSignatureCard` when an app needs to pass its own signature view or images:

```swift
DeveloperSignatureCard(
    signature: MySignatureView(),
    personalizationMessage: "Thanks for supporting the app.",
    developerName: "Your Name",
    role: "Developer",
    profileImage: Image("ProfilePhoto"),
    appIconImage: Image("AppIconPreview")
)
```

If `appIconImage` is nil and `showsAppIcon` is true, the card attempts to read the host app icon from `Bundle.main`.

## Custom Signature Prompt

Use [GenerateSignaturePrompt.md](Documentation/GenerateSignaturePrompt.md) with a coding agent to create your own SwiftUI signature view for the card.

## Public API

- `AndreasDeveloperSignatureCard`: convenience card for Andreas Ink apps.
- `DeveloperSignatureCard`: generic card with custom signature, copy, profile image, and app icon options.
- `AndreasSignatureView`: animated SwiftUI vector signature.
- `DeveloperSignatureAssets.andreasProfileImage`: package-bundled profile image accessor for custom composition.

## Behavior Notes

- The signature respects Reduce Motion and renders complete without animation when motion is reduced.
- The card fades in once and replays the signature when it becomes visible in a scroll view on supported OS versions.
- App icon lookup is best-effort. If the main bundle does not expose an icon through `CFBundleIcons`, the card still renders the profile image and text.
- The package does not depend on app state, analytics, HealthKit, networking, or settings models.

## Verification

For package-only work:

```bash
swift test
```

For app integration, build the consuming app target through Xcode or the repo's native Xcode verification tools. UI changes should be visually inspected in a preview, simulator, or device.

## Open-Source Checklist

Before making this repository public:

- Decide whether the Andreas profile image should remain bundled, move to examples, or be replaced by a placeholder.
- Add a small example app or preview catalog.
- Tag a semantic version and switch consumers from branch tracking to version requirements.
