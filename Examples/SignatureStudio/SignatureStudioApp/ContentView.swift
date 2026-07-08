import DeveloperSignatureKit
import Foundation
import SwiftUI
import UIKit

struct ContentView: View {
    private static let defaultStyle = ProgrammaticSignatureStyle(
        lineWidth: 3.2,
        slant: 0.24,
        roundedness: 1.0,
        baselineWobble: 0.25,
        scaleVariance: 0.25,
        flourishStrength: 1.0,
        uppercaseEmphasis: 1.0,
        replaySpeed: 1.0,
        seed: 42
    )

    @State private var selectedTab: SignatureStudioTab = .draw
    @State private var signatureText: String
    @State private var personalizationMessage: String
    @State private var capturedSignatureState: CapturedSignatureState
    @State private var style: ProgrammaticSignatureStyle
    @State private var signatureReplayToken = 0

    init(
        signatureText: String = "Your Name",
        personalizationMessage: String = "Thanks for supporting the app.",
        capturedSignature: CapturedSignature? = nil,
        style: ProgrammaticSignatureStyle = ContentView.defaultStyle
    ) {
        _signatureText = State(initialValue: signatureText)
        _personalizationMessage = State(initialValue: personalizationMessage)
        _capturedSignatureState = State(initialValue: CapturedSignatureState(signature: capturedSignature))
        _style = State(initialValue: style)
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $selectedTab) {
                CaptureTab(
                    capturedSignature: capturedSignatureBinding,
                    capturedSignatureRenderModel: capturedSignatureState.renderModel,
                    capturedSignatureRevision: capturedSignatureState.revision,
                    style: style,
                    signatureText: signatureText,
                    personalizationMessage: personalizationMessage,
                    signatureReplayToken: $signatureReplayToken
                )
                .tabItem {
                    Label("Draw", systemImage: "pencil.tip")
                }
                .tag(SignatureStudioTab.draw)

                TuneTab(
                    signatureText: $signatureText,
                    personalizationMessage: $personalizationMessage,
                    style: $style,
                    capturedSignatureRenderModel: capturedSignatureState.renderModel,
                    signatureReplayToken: signatureReplayToken,
                    cardPreviewAnimates: selectedTab == .tune
                )
                .tabItem {
                    Label("Tune", systemImage: "slider.horizontal.3")
                }
                .tag(SignatureStudioTab.tune)
            }
            .navigationTitle("Signature Studio")
        }
    }

    private var capturedSignatureBinding: Binding<CapturedSignature?> {
        Binding {
            capturedSignatureState.signature
        } set: { newValue in
            capturedSignatureState = CapturedSignatureState(
                signature: newValue,
                revision: capturedSignatureState.revision + 1
            )
        }
    }

}

private enum SignatureStudioTab: Hashable {
    case draw
    case tune
}

private struct CapturedSignatureState {
    let signature: CapturedSignature?
    let renderModel: CapturedSignatureRenderModel?
    let revision: Int

    init(signature: CapturedSignature?, revision: Int = 0) {
        self.signature = signature
        self.renderModel = signature.map { CapturedSignatureRenderModel(signature: $0, trimsWhitespace: true) }
        self.revision = revision
    }
}

private struct CaptureTab: View {
    @Binding var capturedSignature: CapturedSignature?
    let capturedSignatureRenderModel: CapturedSignatureRenderModel?
    let capturedSignatureRevision: Int
    let style: ProgrammaticSignatureStyle
    let signatureText: String
    let personalizationMessage: String
    @Binding var signatureReplayToken: Int
    @State private var cardPreviewAnimates = false
    @State private var exportPhase: SignatureExportPhase = .idle
    @State private var exportTask: Task<Void, Never>?
    @State private var exportGeneration = 0
    @State private var shareFile: SignatureShareFile?
    @State private var showsExportError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SignatureCaptureView(
                    signature: $capturedSignature,
                    ink: style.ink,
                    lineWidth: CGFloat(style.lineWidth),
                    replaySpeed: style.replaySpeed,
                    previewAnimates: false,
                    renderModel: capturedSignatureRenderModel
                )

                CardPreview(
                    capturedSignatureRenderModel: capturedSignatureRenderModel,
                    signatureText: signatureText,
                    personalizationMessage: personalizationMessage,
                    style: style,
                    signatureReplayToken: signatureReplayToken,
                    capturedSignatureAnimates: cardPreviewAnimates
                )
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SignatureBottomToolbar(
                hasSignature: capturedSignature != nil,
                isExporting: exportPhase == .exporting
            ) {
                cardPreviewAnimates = true
                signatureReplayToken += 1
            } exportJSON: {
                exportJSON()
            }
        }
        .sheet(item: $shareFile) { shareFile in
            ShareSheet(activityItems: [shareFile.url])
        }
        .alert("Export Failed", isPresented: $showsExportError) {
            Button("OK", role: .cancel) {}
        }
        .onChange(of: capturedSignatureRevision) { _, _ in
            cardPreviewAnimates = false
            cancelExport()
            shareFile = nil
            showsExportError = false
        }
        .onDisappear {
            cancelExport()
        }
    }

    private func exportJSON() {
        guard let capturedSignature, exportPhase != .exporting else {
            return
        }

        exportTask?.cancel()
        exportGeneration += 1
        let currentExportGeneration = exportGeneration
        exportPhase = .exporting

        exportTask = Task { @MainActor in
            defer {
                finishExportIfCurrent(currentExportGeneration)
            }

            do {
                let url = try await SignatureExport.writeFile(for: capturedSignature)
                guard !Task.isCancelled else { return }

                shareFile = SignatureShareFile(url: url)
            } catch {
                guard !Task.isCancelled else { return }

                showsExportError = true
            }
        }
    }

    private func cancelExport() {
        exportGeneration += 1
        exportTask?.cancel()
        exportPhase = .idle
        exportTask = nil
    }

    private func finishExportIfCurrent(_ generation: Int) {
        guard exportGeneration == generation else {
            return
        }

        exportPhase = .idle
        exportTask = nil
    }
}

private struct TuneTab: View {
    @Binding var signatureText: String
    @Binding var personalizationMessage: String
    @Binding var style: ProgrammaticSignatureStyle
    let capturedSignatureRenderModel: CapturedSignatureRenderModel?
    let signatureReplayToken: Int
    let cardPreviewAnimates: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                TextField("Signature text", text: $signatureText)
                    .textFieldStyle(.roundedBorder)

                TextField("Personal message", text: $personalizationMessage, axis: .vertical)
                    .textFieldStyle(.roundedBorder)

                ProgrammaticSignatureView(signatureText, style: style, animatesOnAppear: false)
                    .frame(height: 82)
                    .padding(.vertical, 6)

                VStack(spacing: 14) {
                    StyleSlider("Line Width", value: binding(\.lineWidth), range: 1.8...6.0)
                    StyleSlider("Slant", value: binding(\.slant), range: -0.12...0.48)
                    StyleSlider("Spacing", value: binding(\.characterSpacing), range: -0.08...0.08)
                    StyleSlider("Roundedness", value: binding(\.roundedness), range: 0...1)
                    StyleSlider("Baseline", value: binding(\.baselineWobble), range: 0...1)
                    StyleSlider("Scale Variance", value: binding(\.scaleVariance), range: 0...1)
                    StyleSlider("Flourish", value: binding(\.flourishStrength), range: 0.75...1.35)
                    StyleSlider("Uppercase", value: binding(\.uppercaseEmphasis), range: 0.75...1.25)
                    StyleSlider("Replay Speed", value: binding(\.replaySpeed), range: 0.5...2.0)
                }

                CardPreview(
                    capturedSignatureRenderModel: capturedSignatureRenderModel,
                    signatureText: signatureText,
                    personalizationMessage: personalizationMessage,
                    style: style,
                    signatureReplayToken: signatureReplayToken,
                    capturedSignatureAnimates: cardPreviewAnimates
                )
            }
            .padding()
            .safeAreaPadding(.bottom, 72)
        }
    }

    private func binding(_ keyPath: WritableKeyPath<ProgrammaticSignatureStyle, Double>) -> Binding<Double> {
        Binding {
            style[keyPath: keyPath]
        } set: { newValue in
            style[keyPath: keyPath] = newValue
        }
    }
}

private struct CardPreview: View {
    let capturedSignatureRenderModel: CapturedSignatureRenderModel?
    let signatureText: String
    let personalizationMessage: String
    let style: ProgrammaticSignatureStyle
    let signatureReplayToken: Int
    let capturedSignatureAnimates: Bool

    var body: some View {
        DeveloperSignatureCard(
            signature: signatureContent,
            personalizationMessage: personalizationMessage,
            developerName: signatureText,
            role: "Developer",
            profileImage: Image(systemName: "person.crop.circle.fill"),
            appIconImage: Image(systemName: "app.fill")
        )
        .padding()
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 6)
    }

    @ViewBuilder
    private var signatureContent: some View {
        if let capturedSignatureRenderModel {
            CapturedSignatureReplayView(
                renderModel: capturedSignatureRenderModel,
                ink: style.ink,
                lineWidth: CGFloat(style.lineWidth),
                animatesOnAppear: capturedSignatureAnimates,
                replaySpeed: style.replaySpeed
            )
            .id(signatureReplayToken)
        } else {
            ProgrammaticSignatureView(signatureText, style: style)
        }
    }
}

private struct SignatureBottomToolbar: View {
    let hasSignature: Bool
    let isExporting: Bool
    let replay: () -> Void
    let exportJSON: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                replayButton

                Spacer(minLength: 0)

                exportButton
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
    }

    @ViewBuilder
    private var replayButton: some View {
        let button = Button(action: replay) {
            Label("Replay", systemImage: "arrow.clockwise")
        }
        .disabled(!hasSignature)
        .accessibilityLabel("Replay animation")
        .accessibilityIdentifier("replay-signature-animation-button")

        if #available(iOS 26.0, *) {
            button.buttonStyle(.glass)
        } else {
            button.buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    private var exportButton: some View {
        let button = Button(action: exportJSON) {
            Label(
                isExporting ? "Preparing" : "Export JSON",
                systemImage: isExporting ? "hourglass" : "square.and.arrow.up"
            )
        }
        .disabled(!hasSignature || isExporting)
        .accessibilityIdentifier("export-signature-json-button")

        if #available(iOS 26.0, *) {
            button.buttonStyle(.glassProminent)
        } else {
            button.buttonStyle(.borderedProminent)
        }
    }
}

private struct StyleSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    init(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) {
        self.title = title
        self._value = value
        self.range = range
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text(value, format: .number.precision(.fractionLength(2)))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .font(.caption.weight(.semibold))

            Slider(value: $value, in: range)
        }
    }
}

private enum SignatureExportPhase {
    case idle
    case exporting
}

private struct SignatureShareFile: Identifiable {
    let id = UUID()
    let url: URL
}

private struct SignatureExport {
    static func writeFile(for signature: CapturedSignature) async throws -> URL {
        try await Task.detached(priority: .utility) {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

            let data = try signature.jsonData(encoder: encoder)
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let url = directory.appendingPathComponent("DeveloperSignature.json")
            try data.write(to: url, options: .atomic)
            return url
        }.value
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
    }
}

#Preview {
    ContentView()
}

#Preview("Captured Export") {
    ContentView(capturedSignature: .sample)
}
