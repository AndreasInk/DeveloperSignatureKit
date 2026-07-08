import CoreTransferable
import DeveloperSignatureKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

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

    @State private var signatureText: String
    @State private var personalizationMessage: String
    @State private var capturedSignature: CapturedSignature?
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
        _capturedSignature = State(initialValue: capturedSignature)
        _style = State(initialValue: style)
    }

    var body: some View {
        NavigationStack {
            TabView {
                captureTab
                    .tabItem {
                        Label("Draw", systemImage: "pencil.tip")
                    }

                tuneTab
                    .tabItem {
                        Label("Tune", systemImage: "slider.horizontal.3")
                    }
            }
            .navigationTitle("Signature Studio")
        }
    }

    private var captureTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SignatureCaptureView(
                    signature: $capturedSignature,
                    ink: style.ink,
                    lineWidth: CGFloat(style.lineWidth),
                    replaySpeed: style.replaySpeed,
                    replayToken: signatureReplayToken
                )

                cardPreview

                if let capturedSignature {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Captured JSON")
                            .font(.headline)

                        Text(signatureJSON(for: capturedSignature))
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if #available(iOS 26.0, *) {
                signatureBottomToolbar(for: capturedSignature)
            } else {
                // Fallback on earlier versions
            }
        }
    }

    private var tuneTab: some View {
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
                    styleSlider("Line Width", value: binding(\.lineWidth), range: 1.8...6.0)
                    styleSlider("Slant", value: binding(\.slant), range: -0.12...0.48)
                    styleSlider("Spacing", value: binding(\.characterSpacing), range: -0.08...0.08)
                    styleSlider("Roundedness", value: binding(\.roundedness), range: 0...1)
                    styleSlider("Baseline", value: binding(\.baselineWobble), range: 0...1)
                    styleSlider("Scale Variance", value: binding(\.scaleVariance), range: 0...1)
                    styleSlider("Flourish", value: binding(\.flourishStrength), range: 0.75...1.35)
                    styleSlider("Uppercase", value: binding(\.uppercaseEmphasis), range: 0.75...1.25)
                    styleSlider("Replay Speed", value: binding(\.replaySpeed), range: 0.5...2.0)
                }

                cardPreview
            }
            .padding()
            .safeAreaPadding(.bottom, 72)
        }
    }

    private var cardPreview: some View {
        DeveloperSignatureCard(
            signature: Group {
                if let capturedSignature {
                    CapturedSignatureReplayView(
                        signature: capturedSignature,
                        ink: style.ink,
                        lineWidth: CGFloat(style.lineWidth),
                        replaySpeed: style.replaySpeed
                    )
                    .id(signatureReplayToken)
                } else {
                    ProgrammaticSignatureView(signatureText, style: style)
                }
            },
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

    @available(iOS 26.0, *)
    private func signatureBottomToolbar(for signature: CapturedSignature?) -> some View {
        VStack(spacing: 0) {

            HStack(spacing: 12) {
                Button {
                    signatureReplayToken += 1
                } label: {
                    Label("Replay", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.glass)
                .disabled(signature == nil)
                .accessibilityLabel("Replay animation")
                .accessibilityIdentifier("replay-signature-animation-button")

                Spacer(minLength: 0)

                if let signature {
                    ShareLink(
                        item: signatureExportFile(for: signature),
                        preview: SharePreview("DeveloperSignature.json")
                    ) {
                        Label("Export JSON", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.glassProminent)
                    .accessibilityIdentifier("export-signature-json-button")
                } else {
                    Button {} label: {
                        Label("Export JSON", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(true)
                    .accessibilityIdentifier("export-signature-json-button")
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
    }

    private func styleSlider(
        _ title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text(value.wrappedValue, format: .number.precision(.fractionLength(2)))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .font(.caption.weight(.semibold))

            Slider(value: value, in: range)
        }
    }

    private func binding(_ keyPath: WritableKeyPath<ProgrammaticSignatureStyle, Double>) -> Binding<Double> {
        Binding {
            style[keyPath: keyPath]
        } set: { newValue in
            style[keyPath: keyPath] = newValue
        }
    }

    private func signatureJSON(for signature: CapturedSignature) -> String {
        guard let string = String(data: signatureJSONData(for: signature), encoding: .utf8) else {
            return "{}"
        }

        return string
    }

    private func signatureExportFile(for signature: CapturedSignature) -> SignatureExportFile {
        SignatureExportFile(
            filename: "DeveloperSignature.json",
            data: signatureJSONData(for: signature)
        )
    }

    private func signatureJSONData(for signature: CapturedSignature) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        return (try? signature.jsonData(encoder: encoder)) ?? Data("{}".utf8)
    }
}

private struct SignatureExportFile: Transferable {
    let filename: String
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { exportFile in
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(exportFile.filename)
            try exportFile.data.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}

#Preview {
    ContentView()
}

#Preview("Captured Export") {
    ContentView(capturedSignature: .sample)
}
