# Integration Notes

## WalkLock Footer Contract

WalkLock's settings footer currently needs two app-specific values:

```swift
let message = "WalkLock is built to help you turn movement into real phone freedom. Thanks for making it part of how you protect your attention."
let profileImage = Image("andreas_pfp")
```

The package supplies the name card, app-icon lookup, Andreas portrait, generic profile placeholder, signature rendering, and signature replay helpers. WalkLock may pass its own profile image override but should not pass `ViewModel`, HealthKit state, analytics services, or settings navigation state into this component.

## Ownership Boundary

`DeveloperSignatureKit` owns:

- developer name and role row
- app-icon plus profile-image stack
- thank-you and personalization copy layout
- string-driven, programmatic, and captured signature rendering
- signature animation and replay behavior
- bundled Andreas portrait for `AndreasDeveloperSignatureCard`
- generic profile placeholder for `DeveloperSignatureCard`

The consuming app owns:

- where the footer is placed
- app-specific personalization copy
- optional overrides for app icon, profile image, title, and role
- visual verification in the actual settings surface

## Scope Guard

This package owns reusable developer-signature presentation: the settings-footer card, generated signatures, captured-signature replay, and the iOS capture surface. Do not move portfolio screens, impact views, shader demos, analytics, settings navigation, or broader about-page surfaces here. Those belong in their own package or app-local code.

Expected WalkLock callsite:

```swift
import DeveloperSignatureKit

AndreasDeveloperSignatureCard(
    personalizationMessage: "WalkLock is built to help you turn movement into real phone freedom. Thanks for making it part of how you protect your attention.",
    profileImage: Image("andreas_pfp")
)
```

## Release Guidance

Use a private repository while the API is still specific to Andreas apps. Public consumers should depend on a semantic version and provide their own profile-image assets when using the generic card or overriding the Andreas convenience card.
