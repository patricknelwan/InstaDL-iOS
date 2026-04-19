import Foundation

enum InstagramURLParser {
    private static let patterns = [
        #"instagram\.com/(?:p|reel|reels|tv)/([A-Za-z0-9_-]+)"#,
        #"instagr\.am/(?:p|reel|reels|tv)/([A-Za-z0-9_-]+)"#
    ]

    static func extractShortcode(from input: String) -> String? {
        let normalized = input.trimmingCharacters(in: .whitespacesAndNewlines)

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                continue
            }

            let range = NSRange(normalized.startIndex..., in: normalized)
            if let match = regex.firstMatch(in: normalized, options: [], range: range),
               let codeRange = Range(match.range(at: 1), in: normalized) {
                return String(normalized[codeRange])
            }
        }

        return nil
    }

    static func isReelURL(_ input: String) -> Bool {
        let lowered = input.lowercased()
        return lowered.contains("/reel/") || lowered.contains("/reels/")
    }
}
