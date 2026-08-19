import Foundation

/// Validation helpers for the string-driven signature renderer.
public enum SignedSignatureAlphabet {
    /// Characters the built-in signed alphabet can render.
    public static let supportedCharacters: Set<Character> = Set(
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz -,'.’"
    )

    /// Returns true when every character in `text` can be rendered.
    public static func canRender(_ text: String) -> Bool {
        unsupportedCharacters(in: text).isEmpty
    }

    /// Returns unsupported characters in first-seen order, without duplicates.
    public static func unsupportedCharacters(in text: String) -> [Character] {
        var seen = Set<Character>()
        var unsupported: [Character] = []

        for character in text where glyphKey(for: character) == nil {
            if seen.insert(character).inserted {
                unsupported.append(character)
            }
        }

        return unsupported
    }

    public static func isSupported(_ character: Character) -> Bool {
        glyphKey(for: character) != nil
    }

    static func glyphKey(for character: Character) -> Character? {
        if character == "’" {
            return "'"
        }

        if character == " " {
            return " "
        }

        let normalized = String(character)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .uppercased()

        guard normalized.count == 1, let key = normalized.first else {
            return nil
        }

        return renderableKeys.contains(key) ? key : nil
    }

    static func rendersAsLowercase(_ character: Character) -> Bool {
        String(character).rangeOfCharacter(from: .lowercaseLetters) != nil
    }

    private static let renderableKeys: Set<Character> = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ-,'.")
}
