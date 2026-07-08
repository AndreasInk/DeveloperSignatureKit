import Foundation

enum AndreasSignatureResource {
    static let signature: CapturedSignature? = loadSignature()

    private static func loadSignature() -> CapturedSignature? {
        guard
            let url = Bundle.module.url(forResource: "AndreasSignature", withExtension: "json"),
            let data = try? Data(contentsOf: url)
        else {
            return nil
        }

        return try? CapturedSignature(jsonData: data)
    }
}
