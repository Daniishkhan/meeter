import Foundation

public enum MeetingLinkExtractor {
    private static let meetingHostMarkers = [
        "zoom.us",
        "meet.google.com",
        "teams.microsoft.com",
        "webex.com",
        "bluejeans.com",
        "whereby.com",
        "gotomeeting.com",
        "ringcentral.com",
        "chime.aws",
        "discord.com"
    ]

    private static let urlRegex = try! NSRegularExpression(
        pattern: #"https://[^\s<>"']+"#,
        options: [.caseInsensitive]
    )

    public static func extract(explicitURL: URL?, location: String?, notes: String?) -> URL? {
        if let explicitURL, isWebURL(explicitURL) {
            return explicitURL
        }

        let candidates = [location, notes]
            .compactMap { $0 }
            .flatMap { links(in: $0) }

        return candidates.first(where: isLikelyMeetingURL) ?? candidates.first
    }

    public static func links(in text: String) -> [URL] {
        let range = NSRange(text.startIndex..<text.endIndex, in: text)

        return urlRegex
            .matches(in: text, options: [], range: range)
            .compactMap { match in
                guard let matchRange = Range(match.range, in: text) else {
                    return nil
                }

                let rawURL = String(text[matchRange])
                let trimmed = rawURL.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:)]}>\"'"))
                return URL(string: trimmed)
            }
            .filter(isWebURL)
    }

    public static func isLikelyMeetingURL(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else {
            return false
        }

        return meetingHostMarkers.contains { host == $0 || host.hasSuffix(".\($0)") || host.contains($0) }
    }

    private static func isWebURL(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased() else {
            return false
        }

        return scheme == "https" || scheme == "http"
    }
}
