# Generate A Custom Signature

Use this prompt with a coding agent when you want to add your own SwiftUI signature view to an app that uses `DeveloperSignatureKit`.

```text
You are working in a SwiftUI app that uses DeveloperSignatureKit.

Goal:
Create a custom animated signature view for the developer card.

Inputs:
- My name: <your name>
- Optional signature reference image: <attach or link to a clear signature image>
- Preferred ink color: <color>
- Preferred animation style: handwritten stroke reveal

Requirements:
1. Inspect the existing SwiftUI package API before editing.
2. Create a new `YourNameSignatureView: View` that draws the signature with SwiftUI `Path` strokes.
3. Keep the signature scalable with `GeometryReader` and normalized points.
4. Respect Reduce Motion by rendering the full signature without animation when motion is reduced.
5. Provide a SwiftUI preview that shows the signature inside `DeveloperSignatureCard`.
6. Add or update a small test that can construct the new view without requiring app state.
7. Do not add networking, analytics, app settings state, or image-processing dependencies.

Implementation guidance:
- Prefer vector paths over a bitmap when the goal is a crisp, themeable signature.
- Use a small number of named strokes, each with its own duration.
- Keep public configuration simple: color, line width, animation enabled, and animation delay.
- If the reference image is complex, approximate the visual feel rather than tracing every point.

Done when:
- `swift test` passes.
- The preview renders the card with my custom signature.
- The README or local integration docs show the exact card callsite.
```
