import Foundation
import SwiftUI

/// Timed vector signature captured from touch or Apple Pencil input.
public struct CapturedSignature: Codable, Equatable, Sendable {
    public static let currentFormatVersion = 1

    public var formatVersion: Int
    public var canvasSize: SignatureCanvasSize
    public var strokes: [CapturedSignatureStroke]
    public var duration: TimeInterval
    public var createdAt: Date

    public init(
        formatVersion: Int = CapturedSignature.currentFormatVersion,
        canvasSize: SignatureCanvasSize = SignatureCanvasSize(width: 1, height: 1),
        strokes: [CapturedSignatureStroke],
        duration: TimeInterval? = nil,
        createdAt: Date = Date()
    ) {
        self.formatVersion = formatVersion
        self.canvasSize = canvasSize
        self.strokes = strokes
        self.duration = duration ?? strokes
            .flatMap(\.points)
            .map(\.timeOffset)
            .max() ?? 0
        self.createdAt = createdAt
    }

    public init(jsonData: Data, decoder: JSONDecoder = JSONDecoder()) throws {
        let signature = try decoder.decode(CapturedSignature.self, from: jsonData)
        guard signature.formatVersion <= CapturedSignature.currentFormatVersion else {
            throw CapturedSignatureError.unsupportedFormatVersion(signature.formatVersion)
        }
        try signature.validate()
        self = signature
    }

    public func jsonData(encoder: JSONEncoder = JSONEncoder()) throws -> Data {
        try encoder.encode(self)
    }

    public func validate() throws {
        guard formatVersion >= 1 else {
            throw CapturedSignatureError.invalidFormatVersion(formatVersion)
        }

        guard canvasSize.width.isFinite,
              canvasSize.height.isFinite,
              canvasSize.width > 0,
              canvasSize.height > 0
        else {
            throw CapturedSignatureError.invalidCanvasSize
        }

        guard duration.isFinite, duration >= 0 else {
            throw CapturedSignatureError.invalidDuration
        }

        guard !strokes.isEmpty else {
            throw CapturedSignatureError.emptySignature
        }

        var latestPointTime: TimeInterval = 0
        for stroke in strokes {
            guard stroke.points.count > 1 else {
                throw CapturedSignatureError.emptyStroke
            }

            if let lineWidth = stroke.lineWidth, (!lineWidth.isFinite || lineWidth <= 0) {
                throw CapturedSignatureError.invalidLineWidth
            }

            var previousTime: TimeInterval?
            for point in stroke.points {
                guard point.x.isFinite,
                      point.y.isFinite,
                      (0...1).contains(point.x),
                      (0...1).contains(point.y)
                else {
                    throw CapturedSignatureError.invalidPoint
                }

                guard point.timeOffset.isFinite, point.timeOffset >= 0 else {
                    throw CapturedSignatureError.invalidTiming
                }

                if let previousTime, point.timeOffset < previousTime {
                    throw CapturedSignatureError.nonMonotonicTiming
                }

                if let force = point.force, (!force.isFinite || force < 0) {
                    throw CapturedSignatureError.invalidForce
                }

                previousTime = point.timeOffset
                latestPointTime = max(latestPointTime, point.timeOffset)
            }
        }

        guard duration >= latestPointTime else {
            throw CapturedSignatureError.invalidDuration
        }
    }

    public static let sample = CapturedSignature(
        canvasSize: SignatureCanvasSize(width: 320, height: 120),
        strokes: [
            CapturedSignatureStroke(points: [
                CapturedSignaturePoint(x: 0.06, y: 0.76, timeOffset: 0.0),
                CapturedSignaturePoint(x: 0.18, y: 0.60, timeOffset: 0.08),
                CapturedSignaturePoint(x: 0.34, y: 0.22, timeOffset: 0.18),
                CapturedSignaturePoint(x: 0.44, y: 0.72, timeOffset: 0.30)
            ]),
            CapturedSignatureStroke(points: [
                CapturedSignaturePoint(x: 0.12, y: 0.60, timeOffset: 0.35),
                CapturedSignaturePoint(x: 0.56, y: 0.50, timeOffset: 0.48)
            ]),
            CapturedSignatureStroke(points: [
                CapturedSignaturePoint(x: 0.68, y: 0.24, timeOffset: 0.58),
                CapturedSignaturePoint(x: 0.58, y: 0.78, timeOffset: 0.76)
            ]),
            CapturedSignatureStroke(points: [
                CapturedSignaturePoint(x: 0.58, y: 0.78, timeOffset: 0.82),
                CapturedSignaturePoint(x: 0.88, y: 0.66, timeOffset: 0.96)
            ])
        ],
        duration: 1.0,
        createdAt: Date(timeIntervalSince1970: 0)
    )
}

public struct SignatureCanvasSize: Codable, Equatable, Sendable {
    public var width: Double
    public var height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}

public struct CapturedSignatureStroke: Codable, Equatable, Sendable {
    public var points: [CapturedSignaturePoint]
    public var ink: SignatureInk?
    public var lineWidth: Double?

    public init(
        points: [CapturedSignaturePoint],
        ink: SignatureInk? = nil,
        lineWidth: Double? = nil
    ) {
        self.points = points
        self.ink = ink
        self.lineWidth = lineWidth
    }
}

public struct CapturedSignaturePoint: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var timeOffset: TimeInterval
    public var force: Double?

    public init(x: Double, y: Double, timeOffset: TimeInterval, force: Double? = nil) {
        self.x = x
        self.y = y
        self.timeOffset = timeOffset
        self.force = force
    }
}

public enum CapturedSignatureError: Error, Equatable {
    case invalidFormatVersion(Int)
    case unsupportedFormatVersion(Int)
    case invalidCanvasSize
    case emptySignature
    case emptyStroke
    case invalidPoint
    case invalidTiming
    case nonMonotonicTiming
    case invalidDuration
    case invalidForce
    case invalidLineWidth
}

/// Replays a captured vector signature using its original point timing.
public struct CapturedSignatureReplayView: View {
    private let signature: CapturedSignature
    private let ink: SignatureInk
    private let colorOverride: Color?
    private let lineWidth: CGFloat
    private let animatesOnAppear: Bool
    private let animationDelay: TimeInterval
    private let replaySpeed: Double
    private let trimsWhitespace: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double = 0
    @State private var animationTask: Task<Void, Never>?

    public init(
        signature: CapturedSignature,
        ink: SignatureInk = .developerBlue,
        color: Color? = nil,
        lineWidth: CGFloat = 3.2,
        animatesOnAppear: Bool = true,
        animationDelay: TimeInterval = 0.18,
        replaySpeed: Double = 1.0,
        trimsWhitespace: Bool = true
    ) {
        self.signature = signature
        self.ink = ink
        self.colorOverride = color
        self.lineWidth = lineWidth
        self.animatesOnAppear = animatesOnAppear
        self.animationDelay = animationDelay
        self.replaySpeed = replaySpeed
        self.trimsWhitespace = trimsWhitespace
    }

    public var body: some View {
        GeometryReader { proxy in
            let sourceBounds = signature.sourceBounds(trimsWhitespace: trimsWhitespace)
            let drawingRect = signature.drawingRect(in: proxy.size, sourceBounds: sourceBounds)

            ZStack {
                ForEach(Array(signature.strokes.enumerated()), id: \.offset) { _, stroke in
                    CapturedSignatureReplayShape(
                        signature: signature,
                        stroke: stroke,
                        sourceBounds: sourceBounds,
                        drawingRect: drawingRect,
                        progress: renderedProgress
                    )
                    .stroke(
                        colorOverride ?? (stroke.ink ?? ink).color,
                        style: StrokeStyle(
                            lineWidth: CGFloat(stroke.lineWidth ?? Double(lineWidth)),
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(signature.aspectRatio(trimsWhitespace: trimsWhitespace), contentMode: .fit)
        .onAppear(perform: animateSignatureIfNeeded)
        .onDisappear {
            animationTask?.cancel()
        }
        .accessibilityLabel("Captured signature")
    }

    private var renderedProgress: Double {
        if animatesOnAppear, !reduceMotion {
            return progress
        }
        return 1
    }

    private func animateSignatureIfNeeded() {
        animationTask?.cancel()

        guard animatesOnAppear, !reduceMotion else {
            progress = 1
            return
        }

        progress = 0
        animationTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(max(0, animationDelay) * 1_000_000_000))
            guard !Task.isCancelled else { return }

            let duration = max(0.1, signature.duration / max(0.1, replaySpeed))
            withAnimation(.linear(duration: duration)) {
                progress = 1
            }
        }
    }
}

private struct CapturedSignatureReplayShape: Shape {
    let signature: CapturedSignature
    let stroke: CapturedSignatureStroke
    let sourceBounds: CGRect
    let drawingRect: CGRect
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let targetTime = signature.duration * min(max(progress, 0), 1)

        var path = Path()
        append(stroke: stroke, targetTime: targetTime, drawingRect: drawingRect, path: &path)
        return path
    }

    private func append(
        stroke: CapturedSignatureStroke,
        targetTime: TimeInterval,
        drawingRect: CGRect,
        path: inout Path
    ) {
        guard let first = stroke.points.first, first.timeOffset <= targetTime else {
            return
        }

        path.move(to: first.point(in: drawingRect, sourceBounds: sourceBounds))

        var previous = first
        for point in stroke.points.dropFirst() {
            if point.timeOffset <= targetTime {
                path.addLine(to: point.point(in: drawingRect, sourceBounds: sourceBounds))
                previous = point
                continue
            }

            let span = max(0.001, point.timeOffset - previous.timeOffset)
            let localProgress = min(max((targetTime - previous.timeOffset) / span, 0), 1)
            path.addLine(to: previous
                .interpolated(to: point, progress: localProgress)
                .point(in: drawingRect, sourceBounds: sourceBounds))
            return
        }
    }
}

private extension CapturedSignature {
    func aspectRatio(trimsWhitespace: Bool) -> CGFloat {
        guard canvasSize.height > 0 else { return 2.4 }

        let sourceBounds = sourceBounds(trimsWhitespace: trimsWhitespace)
        let canvasAspectRatio = CGFloat(canvasSize.width / canvasSize.height)
        let sourceWidth = max(0.001, sourceBounds.width)
        let sourceHeight = max(0.001, sourceBounds.height)
        return max(0.2, (sourceWidth * canvasAspectRatio) / sourceHeight)
    }

    func drawingRect(in rect: CGRect, sourceBounds: CGRect) -> CGRect {
        let ratio = aspectRatio(sourceBounds: sourceBounds)
        let width = min(rect.width, rect.height * ratio)
        let height = width / ratio
        return CGRect(
            x: rect.midX - width / 2,
            y: rect.midY - height / 2,
            width: width,
            height: height
        )
    }

    func drawingRect(in size: CGSize, sourceBounds: CGRect) -> CGRect {
        drawingRect(in: CGRect(origin: .zero, size: size), sourceBounds: sourceBounds)
    }

    func sourceBounds(trimsWhitespace: Bool) -> CGRect {
        guard trimsWhitespace else {
            return CGRect(x: 0, y: 0, width: 1, height: 1)
        }

        let points = strokes.flatMap(\.points)
        guard !points.isEmpty else {
            return CGRect(x: 0, y: 0, width: 1, height: 1)
        }

        let minX = points.map(\.x).min() ?? 0
        let maxX = points.map(\.x).max() ?? 1
        let minY = points.map(\.y).min() ?? 0
        let maxY = points.map(\.y).max() ?? 1
        let width = max(0.001, maxX - minX)
        let height = max(0.001, maxY - minY)
        let horizontalPadding = max(width * 0.14, 0.015)
        let verticalPadding = max(height * 0.18, 0.025)

        let paddedMinX = max(0, minX - horizontalPadding)
        let paddedMaxX = min(1, maxX + horizontalPadding)
        let paddedMinY = max(0, minY - verticalPadding)
        let paddedMaxY = min(1, maxY + verticalPadding)

        return CGRect(
            x: paddedMinX,
            y: paddedMinY,
            width: max(0.001, paddedMaxX - paddedMinX),
            height: max(0.001, paddedMaxY - paddedMinY)
        )
    }

    func aspectRatio(sourceBounds: CGRect) -> CGFloat {
        guard canvasSize.height > 0 else { return 2.4 }

        let canvasAspectRatio = CGFloat(canvasSize.width / canvasSize.height)
        let sourceWidth = max(0.001, sourceBounds.width)
        let sourceHeight = max(0.001, sourceBounds.height)
        return max(0.2, (sourceWidth * canvasAspectRatio) / sourceHeight)
    }
}

private extension CapturedSignaturePoint {
    func point(in rect: CGRect, sourceBounds: CGRect) -> CGPoint {
        let normalizedX = (x - Double(sourceBounds.minX)) / max(0.001, Double(sourceBounds.width))
        let normalizedY = (y - Double(sourceBounds.minY)) / max(0.001, Double(sourceBounds.height))

        return CGPoint(
            x: rect.minX + CGFloat(normalizedX) * rect.width,
            y: rect.minY + CGFloat(normalizedY) * rect.height
        )
    }

    func interpolated(to point: CapturedSignaturePoint, progress: Double) -> CapturedSignaturePoint {
        CapturedSignaturePoint(
            x: x + (point.x - x) * progress,
            y: y + (point.y - y) * progress,
            timeOffset: timeOffset + (point.timeOffset - timeOffset) * progress,
            force: force
        )
    }
}

#Preview("Captured Signature Replay") {
    CapturedSignatureReplayView(signature: .sample, animatesOnAppear: false)
        .frame(width: 260, height: 100)
        .padding()
}
