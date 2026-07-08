import SwiftUI
import XCTest
@testable import DeveloperSignatureKit

#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

final class DeveloperSignatureKitPerformanceTests: XCTestCase {
    @MainActor
    func testProgrammaticSignatureRenderSmokePerformance() throws {
        measureRenderPerformance {
            ProgrammaticSignatureView(
                "Andreas Ink Developer Signature",
                style: ProgrammaticSignatureStyle(
                    lineWidth: 3.8,
                    slant: 0.34,
                    characterSpacing: -0.04,
                    baselineWobble: 0.75,
                    scaleVariance: 0.8,
                    flourishStrength: 1.16,
                    uppercaseEmphasis: 1.04,
                    replaySpeed: 1.15,
                    seed: 42
                ),
                animatesOnAppear: false
            )
            .frame(width: 320, height: 88)
        }
    }

    @MainActor
    func testDeveloperSignatureCardRenderSmokePerformance() throws {
        measureRenderPerformance {
            DeveloperSignatureCard(
                signature: ProgrammaticSignatureView("Andreas Ink", animatesOnAppear: false),
                personalizationMessage: "Thanks for supporting the app and helping keep this footer fast.",
                developerName: "Andreas Ink",
                role: "Developer",
                profileImage: Image(systemName: "person.crop.circle.fill"),
                appIconImage: Image(systemName: "app.fill")
            )
            .frame(width: 360)
            .padding()
        }
    }

    @MainActor
    func testCapturedSignatureReplayRenderSmokePerformance() throws {
        let renderModel = CapturedSignatureRenderModel(signature: .performanceSample)

        measureRenderPerformance {
            CapturedSignatureReplayView(
                renderModel: renderModel,
                animatesOnAppear: false,
                animationDelay: 0
            )
            .frame(width: 320, height: 120)
        }
    }

    @MainActor
    private func measureRenderPerformance<V: View>(
        file: StaticString = #filePath,
        line: UInt = #line,
        @ViewBuilder view: @escaping () -> V
    ) {
        let options = XCTMeasureOptions()
        options.iterationCount = 5

        measure(
            metrics: [
                XCTClockMetric(),
                XCTCPUMetric(),
                XCTMemoryMetric()
            ],
            options: options
        ) {
            render(view())
        }
    }

    @MainActor
    private func render<V: View>(_ view: V) {
        #if canImport(AppKit)
        let hostingView = NSHostingView(rootView: AnyView(view))
        hostingView.frame = CGRect(x: 0, y: 0, width: 390, height: 260)
        hostingView.layoutSubtreeIfNeeded()
        _ = hostingView.fittingSize
        #elseif canImport(UIKit)
        let controller = UIHostingController(rootView: view)
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 260)
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        #endif
    }
}

private extension CapturedSignature {
    static var performanceSample: CapturedSignature {
        CapturedSignature(
            canvasSize: SignatureCanvasSize(width: 360, height: 140),
            strokes: performanceStrokes,
            duration: 2.3,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }

    private static var performanceStrokes: [CapturedSignatureStroke] {
        (0..<12).map { strokeIndex in
            CapturedSignatureStroke(
                points: performancePoints(for: strokeIndex),
                ink: .developerBlue,
                lineWidth: 3.2
            )
        }
    }

    private static func performancePoints(for strokeIndex: Int) -> [CapturedSignaturePoint] {
        (0..<18).map { pointIndex in
            CapturedSignaturePoint(
                x: Double(pointIndex) / 18.0,
                y: 0.18 + Double((strokeIndex + pointIndex) % 7) * 0.09,
                timeOffset: Double(strokeIndex) * 0.18 + Double(pointIndex) * 0.006
            )
        }
    }
}
