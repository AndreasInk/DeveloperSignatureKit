# Integration Notes

## WalkLock Footer Contract

WalkLock's settings footer currently needs only one app-specific value:

```swift
let message = "WalkLock is built to help you turn movement into real phone freedom. Thanks for making it part of how you protect your attention."
```

The package supplies the default profile image, name card, app-icon lookup, and signature animation. WalkLock should not pass `ViewModel`, HealthKit state, analytics services, or settings navigation state into this component.

## Ownership Boundary

`DeveloperSignatureKit` owns:

- developer name and role row
- app-icon plus profile-image stack
- thank-you and personalization copy layout
- signature rendering and replay behavior
- package-bundled Andreas profile image

The consuming app owns:

- where the footer is placed
- app-specific personalization copy
- optional overrides for app icon, profile image, title, and role
- visual verification in the actual settings surface

## Migration From AboutAIKit

This package is a narrower replacement for the settings footer only. Do not move portfolio screens, impact views, shader demos, or broader about-page surfaces here. Those belong in their own package or app-local code.

Expected WalkLock callsite:

```swift
import DeveloperSignatureKit

AndreasDeveloperSignatureCard(
    personalizationMessage: "WalkLock is built to help you turn movement into real phone freedom. Thanks for making it part of how you protect your attention."
)
```

## Release Guidance

Use a private repository while the API is still specific to Andreas apps. When it is ready to open source, replace branch-based consumers with a tagged version and document the default asset policy.
