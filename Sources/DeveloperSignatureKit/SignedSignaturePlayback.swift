import SwiftUI

/// A deterministic, caller-controlled playback model for a generated signature.
///
/// Progress advances across drawable strokes in glyph order. Pen lifts between
/// strokes consume no time, so unsupported characters and whitespace never
/// create a visible pause in the playback timeline.
public struct SignedSignaturePlayback: Sendable {
    public let text: String
    public let aspectRatio: CGFloat
    public let unsupportedCharacters: [Character]
    public let hasDrawableInk: Bool

    let characterSpacing: CGFloat
    let wordSpacing: CGFloat
    let style: ProgrammaticSignatureStyle
    let plan: SignedSignaturePlaybackPlan

    public init(
        _ text: String,
        characterSpacing: CGFloat = -0.025,
        wordSpacing: CGFloat = 0.34,
        style: ProgrammaticSignatureStyle = .default
    ) {
        self.text = text
        self.characterSpacing = characterSpacing
        self.wordSpacing = wordSpacing
        self.style = style
        self.unsupportedCharacters = SignedSignatureAlphabet.unsupportedCharacters(in: text)

        let layout = SignedSignatureLayout(
            text: text,
            characterSpacing: characterSpacing,
            wordSpacing: wordSpacing,
            style: style
        )
        let plan = SignedSignaturePlaybackPlan(layout: layout)
        self.plan = plan
        self.aspectRatio = max(1, plan.width)
        self.hasDrawableInk = plan.totalLength > 0
    }

    /// The normalized pen-tip position at a playback progress value.
    ///
    /// Finite values are clamped to `0...1`; `NaN` and negative infinity map
    /// to zero, while positive infinity maps to one. A signature without ink
    /// has no pen-tip position.
    public func normalizedPenTip(at progress: CGFloat) -> CGPoint? {
        plan.normalizedPenTip(at: Self.clampedProgress(progress))
    }

    static func clampedProgress(_ progress: CGFloat) -> CGFloat {
        if progress.isNaN || progress == -.infinity { return 0 }
        if progress == .infinity { return 1 }
        return min(max(progress, 0), 1)
    }
}

struct SignedSignaturePlaybackPlan: Sendable {
    struct Stroke: Sendable {
        let points: [CGPoint]
        let cumulativeLengths: [CGFloat]
        let startLength: CGFloat
        let length: CGFloat
        let lineCap: SignedSignatureLineCap
    }

    let strokes: [Stroke]
    let width: CGFloat
    let totalLength: CGFloat

    init(layout: SignedSignatureLayout) {
        self.width = layout.totalWidth
        var strokes: [Stroke] = []
        var globalLength: CGFloat = 0
        var xOffset: CGFloat = 0

        for glyph in layout.glyphs {
            for stroke in glyph.glyph.strokes {
                let points = Self.sampledPoints(
                    stroke: stroke,
                    xOffset: xOffset,
                    glyph: glyph,
                    slant: CGFloat(layout.style.slant)
                )
                let cumulativeLengths = Self.cumulativeLengths(for: points)
                let length = cumulativeLengths.last ?? 0
                if length > 0 {
                    strokes.append(Stroke(
                        points: points,
                        cumulativeLengths: cumulativeLengths,
                        startLength: globalLength,
                        length: length,
                        lineCap: stroke.lineCap
                    ))
                    globalLength += length
                }
            }
            xOffset += glyph.advanceWidth + layout.characterSpacing
        }

        self.strokes = strokes
        self.totalLength = globalLength
    }

    #if DEBUG
    /// Internal fixture entry point for validating cap-partitioned playback.
    init(testStrokes: [Stroke], width: CGFloat) {
        self.strokes = testStrokes
        self.width = width
        self.totalLength = testStrokes.map(\.length).reduce(0, +)
    }
    #endif

    func normalizedPenTip(at progress: CGFloat) -> CGPoint? {
        guard totalLength > 0, width > 0 else { return nil }
        let target = progress * totalLength
        // A pen lift is instantaneous: an exact non-final boundary belongs to
        // the next stroke, while the final boundary remains the last endpoint.
        guard let stroke = strokes.first(where: { target < $0.startLength + $0.length }) ?? strokes.last,
              let point = point(on: stroke, at: min(max(target - stroke.startLength, 0), stroke.length)) else {
            return nil
        }
        return CGPoint(
            x: min(max(point.x / width, 0), 1),
            y: min(max(point.y, 0), 1)
        )
    }

    func path(through rawProgress: CGFloat, lineCap: SignedSignatureLineCap, scale: CGFloat, yOffset: CGFloat) -> Path {
        let target = SignedSignaturePlayback.clampedProgress(rawProgress) * totalLength
        var path = Path()
        for stroke in strokes where stroke.lineCap == lineCap {
            let visibleLength = min(max(target - stroke.startLength, 0), stroke.length)
            guard visibleLength > 0, let first = stroke.points.first else { continue }
            path.move(to: CGPoint(x: first.x * scale, y: yOffset + first.y * scale))
            for point in points(on: stroke, through: visibleLength).dropFirst() {
                path.addLine(to: CGPoint(x: point.x * scale, y: yOffset + point.y * scale))
            }
        }
        return path
    }

    private func points(on stroke: Stroke, through length: CGFloat) -> [CGPoint] {
        guard length > 0 else { return [] }
        var result: [CGPoint] = []
        for (index, candidate) in stroke.points.enumerated() {
            let cumulative = stroke.cumulativeLengths[index]
            if cumulative < length {
                result.append(candidate)
            } else {
                if let partial = point(on: stroke, at: length) { result.append(partial) }
                break
            }
        }
        return result
    }

    private func point(on stroke: Stroke, at length: CGFloat) -> CGPoint? {
        guard let first = stroke.points.first else { return nil }
        guard length > 0 else { return first }
        guard length < stroke.length else { return stroke.points.last }

        for index in 1..<stroke.points.count where stroke.cumulativeLengths[index] >= length {
            let lower = stroke.cumulativeLengths[index - 1]
            let upper = stroke.cumulativeLengths[index]
            let fraction = (length - lower) / max(upper - lower, .leastNonzeroMagnitude)
            return Self.interpolate(stroke.points[index - 1], stroke.points[index], fraction: fraction)
        }
        return stroke.points.last
    }

    private static func sampledPoints(
        stroke: SignedSignatureStroke,
        xOffset: CGFloat,
        glyph: SignedSignatureLaidOutGlyph,
        slant: CGFloat
    ) -> [CGPoint] {
        var points: [CGPoint] = []
        var current: CGPoint?
        let transform: (CGFloat, CGFloat) -> CGPoint = { x, y in
            SignedSignatureCommand.move(x, y).transformedPoint(
                x, y,
                xOffset: xOffset,
                yOffset: 0,
                scale: 1,
                glyphScale: glyph.scale,
                glyphYOffset: glyph.yOffset,
                slant: slant,
                flourishScale: glyph.flourishScale
            )
        }

        for command in stroke.commands {
            switch command {
            case let .move(x, y):
                current = transform(x, y)
                if let current { points.append(current) }
            case let .line(x, y):
                let end = transform(x, y)
                if current != nil { points.append(end) }
                current = end
            case let .curve(c1x, c1y, c2x, c2y, endX, endY):
                let end = transform(endX, endY)
                guard let start = current else { current = end; continue }
                let control1 = transform(c1x, c1y)
                let control2 = transform(c2x, c2y)
                Self.appendFlattenedCubic(
                    start: start,
                    control1: control1,
                    control2: control2,
                    end: end,
                    to: &points
                )
                current = end
            }
        }
        return points
    }

    private static func cumulativeLengths(for points: [CGPoint]) -> [CGFloat] {
        guard !points.isEmpty else { return [] }
        var lengths: [CGFloat] = [0]
        for index in 1..<points.count {
            lengths.append(lengths[index - 1] + distance(points[index - 1], points[index]))
        }
        return lengths
    }

    /// Canonical design-space error limit for deterministic cubic flattening.
    /// The fixed recursion order and depth cap make this lookup repeatable.
    private static let cubicFlatnessTolerance: CGFloat = 1 / 512
    private static let cubicMaximumDepth = 10

    private static func appendFlattenedCubic(
        start: CGPoint,
        control1: CGPoint,
        control2: CGPoint,
        end: CGPoint,
        to points: inout [CGPoint],
        depth: Int = 0
    ) {
        if depth >= cubicMaximumDepth || max(
            distanceFromLine(control1, start, end),
            distanceFromLine(control2, start, end)
        ) <= cubicFlatnessTolerance {
            points.append(end)
            return
        }

        let startControl1 = midpoint(start, control1)
        let controls = midpoint(control1, control2)
        let control2End = midpoint(control2, end)
        let leftControl2 = midpoint(startControl1, controls)
        let rightControl1 = midpoint(controls, control2End)
        let middle = midpoint(leftControl2, rightControl1)
        appendFlattenedCubic(
            start: start,
            control1: startControl1,
            control2: leftControl2,
            end: middle,
            to: &points,
            depth: depth + 1
        )
        appendFlattenedCubic(
            start: middle,
            control1: rightControl1,
            control2: control2End,
            end: end,
            to: &points,
            depth: depth + 1
        )
    }

    private static func interpolate(_ a: CGPoint, _ b: CGPoint, fraction: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * fraction, y: a.y + (b.y - a.y) * fraction)
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(b.x - a.x, b.y - a.y)
    }

    private static func midpoint(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    private static func distanceFromLine(_ point: CGPoint, _ start: CGPoint, _ end: CGPoint) -> CGFloat {
        let lineLength = distance(start, end)
        guard lineLength > .leastNonzeroMagnitude else { return distance(point, start) }
        return abs((end.x - start.x) * (start.y - point.y) - (start.x - point.x) * (end.y - start.y)) / lineLength
    }
}
