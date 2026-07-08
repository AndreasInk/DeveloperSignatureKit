import SwiftUI

#if os(iOS)
import PencilKit
import UIKit

/// A compact iOS signature studio for recording Apple Pencil or touch input.
///
/// The view stores captured strokes in a normalized, codable
/// `CapturedSignature` value so the result can be saved by an app and replayed
/// later with `CapturedSignatureReplayView`.
@available(iOS 17.0, *)
public struct SignatureCaptureView: View {
    @Binding private var signature: CapturedSignature?

    private let ink: SignatureInk
    private let lineWidth: CGFloat
    private let replaySpeed: Double
    private let previewAnimates: Bool
    private let replayToken: Int
    private let renderModel: CapturedSignatureRenderModel?

    public init(
        signature: Binding<CapturedSignature?>,
        ink: SignatureInk = .developerBlue,
        lineWidth: CGFloat = 3.2,
        replaySpeed: Double = 1.0,
        previewAnimates: Bool = true,
        replayToken: Int = 0,
        renderModel: CapturedSignatureRenderModel? = nil
    ) {
        self._signature = signature
        self.ink = ink
        self.lineWidth = lineWidth
        self.replaySpeed = replaySpeed
        self.previewAnimates = previewAnimates
        self.replayToken = replayToken
        self.renderModel = renderModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SignatureCaptureCanvas(
                signature: $signature,
                ink: ink,
                lineWidth: lineWidth
            )
            .frame(height: 180)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08))
            }
            .accessibilityLabel("Signature drawing canvas")

            HStack(spacing: 10) {
                Button(role: .destructive) {
                    signature = nil
                } label: {
                    Label("Clear", systemImage: "xmark.circle")
                }
                .buttonStyle(.bordered)
                .disabled(signature == nil)

                Spacer(minLength: 0)

                Label(
                    signature == nil ? "No signature captured" : "Signature captured",
                    systemImage: signature == nil ? "pencil.tip.crop.circle" : "checkmark.circle.fill"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(signature == nil ? Color.secondary : Color.green)
            }

            if let signature {
                if let renderModel {
                    CapturedSignatureReplayView(
                        renderModel: renderModel,
                        ink: ink,
                        lineWidth: lineWidth,
                        animatesOnAppear: previewAnimates,
                        replaySpeed: replaySpeed
                    )
                    .id(replayToken)
                    .frame(height: 72)
                    .padding(.horizontal, 8)
                    .accessibilityLabel("Captured signature replay")
                } else {
                    CapturedSignatureReplayView(
                        signature: signature,
                        ink: ink,
                        lineWidth: lineWidth,
                        animatesOnAppear: previewAnimates,
                        replaySpeed: replaySpeed,
                        trimsWhitespace: true
                    )
                    .id(replayToken)
                    .frame(height: 72)
                    .padding(.horizontal, 8)
                    .accessibilityLabel("Captured signature replay")
                }
            }
        }
    }
}

@available(iOS 17.0, *)
private struct SignatureCaptureCanvas: UIViewRepresentable {
    @Binding var signature: CapturedSignature?

    let ink: SignatureInk
    let lineWidth: CGFloat

    func makeUIView(context: Context) -> PKCanvasView {
        let canvasView = PKCanvasView()
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.delegate = context.coordinator
        canvasView.drawingPolicy = .anyInput
        canvasView.alwaysBounceVertical = false
        canvasView.alwaysBounceHorizontal = false
        context.coordinator.updateToolIfNeeded(on: canvasView, ink: ink, lineWidth: lineWidth)
        return canvasView
    }

    func updateUIView(_ canvasView: PKCanvasView, context: Context) {
        context.coordinator.updateToolIfNeeded(on: canvasView, ink: ink, lineWidth: lineWidth)
        context.coordinator.signature = $signature

        if signature == nil, !canvasView.drawing.strokes.isEmpty {
            context.coordinator.cancelPendingSignatureUpdate()
            context.coordinator.isApplyingExternalChange = true
            canvasView.drawing = PKDrawing()
            context.coordinator.isApplyingExternalChange = false
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(signature: $signature)
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var signature: Binding<CapturedSignature?>
        var isApplyingExternalChange = false
        private var lastToolInk: SignatureInk?
        private var lastToolLineWidth: CGFloat?
        private var lastSignatureEmitTime: TimeInterval = 0
        private var pendingSignatureTask: Task<Void, Never>?
        private let minimumSignatureEmitInterval: TimeInterval = 0.18

        init(signature: Binding<CapturedSignature?>) {
            self.signature = signature
        }

        deinit {
            pendingSignatureTask?.cancel()
        }

        func updateToolIfNeeded(on canvasView: PKCanvasView, ink: SignatureInk, lineWidth: CGFloat) {
            guard lastToolInk != ink || lastToolLineWidth != lineWidth else {
                return
            }

            canvasView.tool = PKInkingTool(.pen, color: UIColor(signatureInk: ink), width: lineWidth)
            lastToolInk = ink
            lastToolLineWidth = lineWidth
        }

        func cancelPendingSignatureUpdate() {
            pendingSignatureTask?.cancel()
            pendingSignatureTask = nil
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            guard !isApplyingExternalChange else { return }

            if canvasView.drawing.strokes.isEmpty {
                cancelPendingSignatureUpdate()
                signature.wrappedValue = nil
                return
            }

            scheduleSignatureUpdate(from: canvasView)
        }

        private func scheduleSignatureUpdate(from canvasView: PKCanvasView) {
            guard pendingSignatureTask == nil else {
                return
            }

            let now = CACurrentMediaTime()
            let elapsed = now - lastSignatureEmitTime
            let delay = max(0, minimumSignatureEmitInterval - elapsed)

            guard delay > 0 else {
                publishSignature(from: canvasView)
                return
            }

            pendingSignatureTask = Task { @MainActor [weak self, weak canvasView] in
                let nanoseconds = UInt64(delay * 1_000_000_000)
                try? await Task.sleep(nanoseconds: nanoseconds)
                guard let self, let canvasView, !Task.isCancelled else { return }
                self.pendingSignatureTask = nil
                self.publishSignature(from: canvasView)
            }
        }

        private func publishSignature(from canvasView: PKCanvasView) {
            guard !canvasView.drawing.strokes.isEmpty else {
                signature.wrappedValue = nil
                return
            }

            lastSignatureEmitTime = CACurrentMediaTime()
            let capturedSignature = CapturedSignature(
                drawing: canvasView.drawing,
                canvasSize: canvasView.bounds.size
            )
            guard !capturedSignature.strokes.isEmpty else {
                signature.wrappedValue = nil
                return
            }

            signature.wrappedValue = capturedSignature
        }
    }
}

@available(iOS 17.0, *)
private extension CapturedSignature {
    init(drawing: PKDrawing, canvasSize: CGSize) {
        let safeWidth = max(1, Double(canvasSize.width))
        let safeHeight = max(1, Double(canvasSize.height))

        var strokeOffset: TimeInterval = 0
        let capturedStrokes = drawing.strokes.compactMap { stroke -> CapturedSignatureStroke? in
            var points: [CapturedSignaturePoint] = []

            for strokePoint in stroke.path {
                let normalizedX = min(max(Double(strokePoint.location.x) / safeWidth, 0), 1)
                let normalizedY = min(max(Double(strokePoint.location.y) / safeHeight, 0), 1)
                let timeOffset = strokeOffset + max(0, strokePoint.timeOffset)
                points.append(CapturedSignaturePoint(
                    x: normalizedX,
                    y: normalizedY,
                    timeOffset: timeOffset,
                    force: Double(strokePoint.force)
                ))
            }

            guard points.count > 1 else {
                return nil
            }

            strokeOffset = (points.last?.timeOffset ?? strokeOffset) + 0.08
            return CapturedSignatureStroke(
                points: points,
                ink: SignatureInk(strokeInk: stroke.ink)
            )
        }

        self.init(
            canvasSize: SignatureCanvasSize(width: safeWidth, height: safeHeight),
            strokes: capturedStrokes
        )
    }
}

private extension UIColor {
    convenience init(signatureInk: SignatureInk) {
        self.init(
            red: CGFloat(signatureInk.red),
            green: CGFloat(signatureInk.green),
            blue: CGFloat(signatureInk.blue),
            alpha: CGFloat(signatureInk.opacity)
        )
    }
}

@available(iOS 17.0, *)
private extension SignatureInk {
    init(strokeInk: PKInk) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        strokeInk.color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)

        self.init(
            red: Double(red),
            green: Double(green),
            blue: Double(blue),
            opacity: Double(alpha)
        )
    }
}

#Preview("Signature Capture") {
    @Previewable @State var signature: CapturedSignature? = .sample

    SignatureCaptureView(signature: $signature)
        .padding()
}
#endif
