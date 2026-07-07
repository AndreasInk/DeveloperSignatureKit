# Personalized Signatures

DeveloperSignatureKit supports two personalization paths:

- Generated signatures tuned with `ProgrammaticSignatureStyle`.
- Captured signatures drawn on iOS with `SignatureCaptureView` and replayed
  with `CapturedSignatureReplayView`.

## Programmatic Style

Use `ProgrammaticSignatureView` when the developer does not have an Apple
Pencil or wants a fast, code-driven signature.

```swift
let style = ProgrammaticSignatureStyle(
    ink: .developerBlue,
    lineWidth: 3.6,
    slant: 0.28,
    characterSpacing: -0.035,
    roundedness: 0.9,
    baselineWobble: 0.4,
    scaleVariance: 0.35,
    flourishStrength: 1.08,
    uppercaseEmphasis: 1.02,
    replaySpeed: 1.1,
    seed: 87
)

DeveloperSignatureCard(
    signature: ProgrammaticSignatureView("Your Name", style: style),
    personalizationMessage: "Thanks for supporting the app.",
    developerName: "Your Name",
    role: "Developer"
)
```

Parameter guide:

- `ink`: RGBA signature color.
- `lineWidth`: stroke thickness.
- `slant`: horizontal handwriting lean.
- `characterSpacing`: spacing between generated glyphs.
- `wordSpacing`: spacing for spaces in the input string.
- `roundedness`: rounded endpoints and joins when near `1`, sharper endpoints
  when near `0`.
- `baselineWobble`: deterministic per-character vertical variation.
- `scaleVariance`: deterministic per-character size variation.
- `flourishStrength`: width emphasis for expressive glyphs such as initials.
- `uppercaseEmphasis`: scale multiplier for uppercase characters.
- `replaySpeed`: draw-in animation speed.
- `animationDelay`: delay before replay begins.
- `seed`: deterministic personalization seed.

`ProgrammaticSignatureStyle` is `Codable`, `Equatable`, and `Sendable`, so apps
can persist a chosen style in settings or ship a preconfigured style constant.

## Captured Style

On iOS, record Apple Pencil or touch input:

```swift
@State private var signature: CapturedSignature?

SignatureCaptureView(signature: $signature)
```

Store the result as JSON:

```swift
let data = try signature.jsonData()
let restored = try CapturedSignature(jsonData: data)
```

Replay it later:

```swift
CapturedSignatureReplayView(
    signature: signature,
    ink: .developerBlue,
    lineWidth: 3.2
)
```

Captured signatures are normalized to the drawing canvas size. They preserve
stroke timing so replay feels written instead of faded in. The format includes
`formatVersion`, `canvasSize`, `strokes`, `duration`, and `createdAt`.
`CapturedSignature(jsonData:)` rejects data with a newer `formatVersion` than
the package understands.

Each `CapturedSignaturePoint` stores normalized `x` and `y` coordinates, a
`timeOffset`, and optional Pencil force. `CapturedSignatureStroke` can carry ink
and line-width metadata. Replay uses stroke metadata when present and falls back
to the `CapturedSignatureReplayView` ink and line width otherwise.

## Example App

`Examples/SignatureStudio` includes:

- A draw tab for iPad + Apple Pencil or touch capture.
- A tune tab for developers who want to adjust a generated signature.
- A card preview that swaps between the captured signature and generated
  signature.
- Pretty-printed JSON output for captured signatures.

Generate the project with XcodeGen from the example folder:

```bash
xcodegen generate
open SignatureStudio.xcodeproj
```
