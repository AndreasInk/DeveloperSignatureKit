import SwiftUI

#Preview("Signed Signature Alphabet") {
    VStack(alignment: .leading, spacing: 14) {
        Text("A-Z validation: \(SignedSignatureAlphabet.canRender("ABCDEFGHIJKLMNOPQRSTUVWXYZ") ? "valid" : "missing characters")")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 42), spacing: 8)], spacing: 8) {
            ForEach(Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ").map(String.init), id: \.self) { letter in
                VStack(spacing: 4) {
                    SignedSignatureView(letter, animatesOnAppear: true)
                        .frame(width: 40, height: 32)
                    Text(letter)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
    .padding()
    .frame(width: 420)
}

#Preview("Signed Signature Samples") {
    VStack(alignment: .leading, spacing: 20) {
        SignedSignatureView("Andreas Ink", animatesOnAppear: true)
            .frame(height: 58)

        SignedSignatureView("Anne-Marie O'Neil", animatesOnAppear: true)
            .frame(height: 58)

        SignedSignatureView("José Alvarez", animatesOnAppear: true)
            .frame(height: 58)

        Text("Unsupported in \"Ava 2.0!\": \(String(SignedSignatureAlphabet.unsupportedCharacters(in: "Ava 2.0!")))")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
    .padding()
}

#Preview("Signed Signature Initials") {
    SignedSignatureView("AI", animatesOnAppear: true)
        .frame(width: 360, height: 240)
        .padding()
}

#Preview("Signed Signature Card") {
    DeveloperSignatureCard(
        signature: SignedSignatureView("Your Name", animatesOnAppear: true),
        personalizationMessage: "Thanks for supporting the app.",
        developerName: "Your Name",
        role: "Developer",
        profileImage: Image(systemName: "person.crop.circle.fill"),
        appIconImage: Image(systemName: "app.fill")
    )
    .padding()
    .frame(width: 360)
}
