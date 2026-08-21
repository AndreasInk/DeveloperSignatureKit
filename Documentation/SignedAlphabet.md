# Signed Alphabet

`SignedSignatureView` turns a developer name string into a handwritten-style
SwiftUI signature using the package's built-in alphabet.

```swift
SignedSignatureView("Your Name")
```

Use it anywhere a SwiftUI view is accepted:

```swift
DeveloperSignatureCard(
    signature: SignedSignatureView("Your Name", animatesOnAppear: false),
    personalizationMessage: "Thanks for supporting the app.",
    developerName: "Your Name",
    role: "Developer",
    profileImage: Image("ProfilePhoto")
)
```

## Supported Input

The alphabet renders:

- `A` through `Z`
- lowercase letters, rendered as smaller follow-on signed glyphs
- spaces
- hyphen, comma, period, straight apostrophe, and curly apostrophe
- simple diacritics that fold to a supported base letter, such as `é` to `E`

Unsupported characters are omitted from the rendered path. Validate input before
shipping a custom card:

```swift
let unsupported = SignedSignatureAlphabet.unsupportedCharacters(in: "Ava 2.0!")

if unsupported.isEmpty {
    SignedSignatureView("Ava 2.0!")
} else {
    Text("Unsupported signature characters: \(String(unsupported))") // "20!"
}
```

## Preview Validation

The preview catalog includes:

- `Signed Signature Alphabet`, which renders every `A-Z` glyph and validates
  the alphabet string.
- `Signed Signature Samples`, which checks spaces, punctuation, diacritic
  folding, and unsupported-character reporting.
- `Signed Signature Card`, which renders a full `DeveloperSignatureCard` with a
  string-driven signature.

Use those previews before changing glyph paths, spacing, or animation timing.
