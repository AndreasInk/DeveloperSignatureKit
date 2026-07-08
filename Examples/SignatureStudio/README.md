# SignatureStudio

SignatureStudio is a tiny iOS example app for personalizing a developer
signature before using it in a settings footer.

It has two modes:

- Draw with Apple Pencil or touch, then replay and export the captured vector
  signature as `DeveloperSignature.json` from the bottom toolbar.
- Tune a generated signature with line width, slant, spacing, roundedness,
  baseline wobble, scale variance, flourish, uppercase emphasis, and replay
  speed.

Run it from this folder:

```bash
xcodegen generate
open SignatureStudio.xcodeproj
```
