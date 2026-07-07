import SwiftUI

/// Animated vector rendering of Andreas Ink's handwritten signature.
public struct AndreasSignatureView: View {
    private let color: Color
    private let lineWidth: CGFloat
    private let animatesOnAppear: Bool
    private let animationDelay: TimeInterval

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var activeStrokeIndex: Int?
    @State private var activeStrokeProgress: CGFloat = 0
    @State private var completedStrokeCount = 0
    @State private var animationTask: Task<Void, Never>?

    public init(
        color: Color = Color(red: 0.0, green: 0.16, blue: 0.95),
        lineWidth: CGFloat = 3.6,
        animatesOnAppear: Bool = true,
        animationDelay: TimeInterval = 1.4
    ) {
        self.color = color
        self.lineWidth = lineWidth
        self.animatesOnAppear = animatesOnAppear
        self.animationDelay = animationDelay
    }

    public var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let stroke = StrokeStyle(
                lineWidth: scaledLineWidth(in: size),
                lineCap: .round,
                lineJoin: .round
            )

            ZStack {
                ForEach(AndreasSignatureStroke.allCases) { strokePath in
                    path(for: strokePath, in: size)
                        .trim(from: 0, to: trimEnd(for: strokePath))
                        .stroke(color.opacity(strokePath.opacity), style: stroke)
                }

                if activeStrokeIndex != nil, let penTip = penTipPoint(in: size) {
                    Circle()
                        .fill(color)
                        .frame(
                            width: scaledLineWidth(in: size) * 1.35,
                            height: scaledLineWidth(in: size) * 1.35
                        )
                        .position(penTip)
                        .opacity(0.85)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .aspectRatio(2.15, contentMode: .fit)
        .onAppear(perform: animateSignatureIfNeeded)
        .onDisappear {
            animationTask?.cancel()
        }
        .accessibilityLabel("Andreas Ink signature")
    }

    private func animateSignatureIfNeeded() {
        animationTask?.cancel()

        guard animatesOnAppear, !reduceMotion else {
            completedStrokeCount = AndreasSignatureStroke.allCases.count
            activeStrokeIndex = nil
            activeStrokeProgress = 1
            return
        }

        completedStrokeCount = 0
        activeStrokeIndex = nil
        activeStrokeProgress = 0

        animationTask = Task { @MainActor in
            let startDelay = animationDelay.isFinite ? max(0, animationDelay) : 0
            try? await Task.sleep(nanoseconds: UInt64(startDelay * 1_000_000_000))
            guard !Task.isCancelled else { return }

            for stroke in AndreasSignatureStroke.allCases {
                activeStrokeIndex = stroke.index
                activeStrokeProgress = 0

                withAnimation(.easeInOut(duration: stroke.duration)) {
                    activeStrokeProgress = 1
                }

                try? await Task.sleep(nanoseconds: UInt64(stroke.duration * 1_000_000_000))
                guard !Task.isCancelled else { return }
                completedStrokeCount = stroke.index + 1
            }

            activeStrokeIndex = nil
        }
    }

    private func penTipPoint(in size: CGSize) -> CGPoint? {
        guard
            let activeStrokeIndex,
            let stroke = AndreasSignatureStroke.allCases.first(where: { $0.index == activeStrokeIndex })
        else {
            return nil
        }

        return pointOnStroke(stroke, progress: activeStrokeProgress, in: size)
    }

    private func trimEnd(for stroke: AndreasSignatureStroke) -> CGFloat {
        if stroke.index < completedStrokeCount {
            return 1
        }

        if let activeStrokeIndex, stroke.index == activeStrokeIndex {
            return activeStrokeProgress
        }

        return 0
    }

    private func scaledLineWidth(in size: CGSize) -> CGFloat {
        let scale = min(size.width / 215, size.height / 100)
        return max(1.4, lineWidth * scale)
    }

    private func point(_ x: CGFloat, _ y: CGFloat, in size: CGSize) -> CGPoint {
        CGPoint(x: x * size.width, y: y * size.height)
    }

    private func pointOnStroke(_ stroke: AndreasSignatureStroke, progress: CGFloat, in size: CGSize) -> CGPoint {
        let t = min(max(progress, 0), 1)

        switch stroke {
        case .aSweep:
            if t < 0.62 {
                return cubicPoint(
                    point(0.06, 0.67, in: size),
                    point(0.17, 0.58, in: size),
                    point(0.30, 0.50, in: size),
                    point(0.42, 0.48, in: size),
                    progress: t / 0.62
                )
            }
            return cubicPoint(
                point(0.42, 0.48, in: size),
                point(0.47, 0.47, in: size),
                point(0.51, 0.46, in: size),
                point(0.55, 0.45, in: size),
                progress: (t - 0.62) / 0.38
            )
        case .aPeak:
            if t < 0.54 {
                return cubicPoint(
                    point(0.16, 0.82, in: size),
                    point(0.26, 0.65, in: size),
                    point(0.35, 0.34, in: size),
                    point(0.44, 0.13, in: size),
                    progress: t / 0.54
                )
            }
            return cubicPoint(
                point(0.44, 0.13, in: size),
                point(0.49, 0.05, in: size),
                point(0.42, 0.51, in: size),
                point(0.44, 0.79, in: size),
                progress: (t - 0.54) / 0.46
            )
        case .topFlourish:
            return cubicPoint(
                point(0.58, 0.28, in: size),
                point(0.68, 0.21, in: size),
                point(0.82, 0.17, in: size),
                point(0.91, 0.20, in: size),
                progress: t
            )
        case .iStem:
            return cubicPoint(
                point(0.76, 0.22, in: size),
                point(0.72, 0.38, in: size),
                point(0.67, 0.64, in: size),
                point(0.64, 0.84, in: size),
                progress: t
            )
        case .tail:
            return cubicPoint(
                point(0.62, 0.82, in: size),
                point(0.74, 0.72, in: size),
                point(0.88, 0.67, in: size),
                point(0.99, 0.56, in: size),
                progress: t
            )
        }
    }

    private func cubicPoint(
        _ start: CGPoint,
        _ control1: CGPoint,
        _ control2: CGPoint,
        _ end: CGPoint,
        progress: CGFloat
    ) -> CGPoint {
        let t = min(max(progress, 0), 1)
        let inverse = 1 - t
        let x = pow(inverse, 3) * start.x
            + 3 * pow(inverse, 2) * t * control1.x
            + 3 * inverse * pow(t, 2) * control2.x
            + pow(t, 3) * end.x
        let y = pow(inverse, 3) * start.y
            + 3 * pow(inverse, 2) * t * control1.y
            + 3 * inverse * pow(t, 2) * control2.y
            + pow(t, 3) * end.y
        return CGPoint(x: x, y: y)
    }

    private func path(for stroke: AndreasSignatureStroke, in size: CGSize) -> Path {
        Path { path in
            switch stroke {
            case .aSweep:
                path.move(to: point(0.06, 0.67, in: size))
                path.addCurve(
                    to: point(0.42, 0.48, in: size),
                    control1: point(0.17, 0.58, in: size),
                    control2: point(0.30, 0.50, in: size)
                )
                path.addCurve(
                    to: point(0.55, 0.45, in: size),
                    control1: point(0.47, 0.47, in: size),
                    control2: point(0.51, 0.46, in: size)
                )
            case .aPeak:
                path.move(to: point(0.16, 0.82, in: size))
                path.addCurve(
                    to: point(0.44, 0.13, in: size),
                    control1: point(0.26, 0.65, in: size),
                    control2: point(0.35, 0.34, in: size)
                )
                path.addCurve(
                    to: point(0.44, 0.79, in: size),
                    control1: point(0.49, 0.05, in: size),
                    control2: point(0.42, 0.51, in: size)
                )
            case .topFlourish:
                path.move(to: point(0.58, 0.28, in: size))
                path.addCurve(
                    to: point(0.91, 0.20, in: size),
                    control1: point(0.68, 0.21, in: size),
                    control2: point(0.82, 0.17, in: size)
                )
            case .iStem:
                path.move(to: point(0.76, 0.22, in: size))
                path.addCurve(
                    to: point(0.64, 0.84, in: size),
                    control1: point(0.72, 0.38, in: size),
                    control2: point(0.67, 0.64, in: size)
                )
            case .tail:
                path.move(to: point(0.62, 0.82, in: size))
                path.addCurve(
                    to: point(0.99, 0.56, in: size),
                    control1: point(0.74, 0.72, in: size),
                    control2: point(0.88, 0.67, in: size)
                )
            }
        }
    }
}

private enum AndreasSignatureStroke: CaseIterable, Identifiable {
    case aSweep
    case aPeak
    case topFlourish
    case iStem
    case tail

    var id: Self { self }

    var opacity: Double {
        switch self {
        case .topFlourish, .tail:
            return 0.86
        case .aSweep, .aPeak, .iStem:
            return 1
        }
    }

    var index: Int {
        switch self {
        case .aSweep:
            return 0
        case .aPeak:
            return 1
        case .topFlourish:
            return 2
        case .iStem:
            return 3
        case .tail:
            return 4
        }
    }

    var duration: TimeInterval {
        switch self {
        case .aSweep:
            return 0.26
        case .aPeak:
            return 0.38
        case .topFlourish:
            return 0.24
        case .iStem:
            return 0.24
        case .tail:
            return 0.30
        }
    }
}

#Preview {
    AndreasSignatureView(animationDelay: 0)
        .frame(width: 270, height: 126)
        .padding()
}
