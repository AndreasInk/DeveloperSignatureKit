# DeveloperSignatureKit

Private SwiftUI package for the developer signature footer used in Andreas Ink apps.

The package owns the small product-facing card shown at the end of settings screens: app icon, profile-image placement, name and role row, thank-you copy, and an animated vector signature.

Explore Andreas Ink apps and projects at [andreas.ink](https://www.andreas.ink).

https://github.com/user-attachments/assets/1a2f5dd4-19a0-404a-a155-fa807f4db984

## Requirements

- Swift 5.9 or later.
- iOS 17, macOS 14, tvOS 17, or visionOS 1.
- SwiftUI.

## Installation

Use Swift Package Manager:

```swift
.package(url: "https://github.com/AndreasInk/DeveloperSignatureKit.git", from: "1.1.0")
```

Then add the `DeveloperSignatureKit` product to the app target that renders the settings footer.

## Quick Start

```swift
import DeveloperSignatureKit
import SwiftUI

AndreasDeveloperSignatureCard(
    personalizationMessage: "WalkLock is built to help you turn movement into real phone freedom. Thanks for making it part of how you protect your attention.",
    profileImage: Image("andreas_pfp")
)
```

`AndreasDeveloperSignatureCard` uses the host app's main-bundle icon, the default "Andreas Ink" name card, and `AndreasSignatureView`. Pass `profileImage` from the consuming app when you want a real profile photo; otherwise the package uses a generic system placeholder.

## Generic Use

Use `DeveloperSignatureCard` when an app needs to pass its own name, copy, or images:

```swift
DeveloperSignatureCard(
    signature: SignedSignatureView("Your Name"),
    personalizationMessage: "Thanks for supporting the app.",
    developerName: "Your Name",
    role: "Developer",
    profileImage: Image("ProfilePhoto"),
    appIconImage: Image("AppIconPreview")
)
```

If `appIconImage` is nil and `showsAppIcon` is true, the card attempts to read the host app icon from `Bundle.main`.

## String Signatures

`SignedSignatureView` renders a developer name from the built-in signed alphabet:

```swift
SignedSignatureView("Anne-Marie O'Neil")
```

The alphabet supports `A-Z`, lowercase input rendered as smaller follow-on strokes, spaces, hyphen, period, apostrophes, and simple diacritics that fold to a base letter. Validate a string before shipping it:

```swift
let unsupported = SignedSignatureAlphabet.unsupportedCharacters(in: "Ava 2.0!")
```

See [SignedAlphabet.md](Documentation/SignedAlphabet.md) for supported input and preview validation notes.

## Preview Catalog

| Preview | Use Case | Notes |
| --- | --- | --- |
| Default placeholder profile | Package default | No personal profile photo is bundled in the package. |
| App-provided profile image | Production app footer | Pass `profileImage: Image("YourProfileAsset")` from the consuming app target. |
| Signed alphabet | String-driven signatures | Use `SignedSignatureView("Your Name")` and validate with `SignedSignatureAlphabet`. |
| Card integration | Settings footer preview | Render `DeveloperSignatureCard(signature: SignedSignatureView(...))` before shipping. |

## Public API

- `AndreasDeveloperSignatureCard`: convenience card for Andreas Ink apps.
- `DeveloperSignatureCard`: generic card with custom signature, copy, profile image, and app icon options.
- `AndreasSignatureView`: animated SwiftUI vector signature.
- `SignedSignatureView`: string-driven SwiftUI vector signature backed by the built-in signed alphabet.
- `SignedSignatureAlphabet`: validation helpers for supported signature text.
- `DeveloperSignatureAssets.defaultProfileImage`: generic system placeholder for custom composition.

## Behavior Notes

- The signature respects Reduce Motion and renders complete without animation when motion is reduced.
- The card fades in once and replays the signature when it becomes visible in a scroll view on supported OS versions.
- App icon lookup is best-effort. If the main bundle does not expose an icon through `CFBundleIcons`, the card still renders the profile image and text.
- The package does not bundle a personal profile photo. Apps should pass their own `profileImage` when needed.
- The package does not depend on app state, analytics, HealthKit, networking, or settings models.

## Verification

For package-only work:

```bash
swift test
```

For app integration, build the consuming app target through Xcode or the repo's native Xcode verification tools. UI changes should be visually inspected in a preview, simulator, or device.

## Release Status

- Personal profile photos are app-provided, not bundled.
- The README includes a preview catalog.
- Current semantic version: `1.1.0`.
- Consumers should use version requirements instead of branch tracking.
