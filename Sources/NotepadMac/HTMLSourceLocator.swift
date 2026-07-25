import Foundation

struct HTMLSourceTarget {
    let tagName: String
    let identifier: String?
    let occurrence: Int
}

struct SourceRevealRequest: Identifiable {
    let id = UUID()
    let range: NSRange
}

enum HTMLSourceLocator {
    static func range(in source: String, target: HTMLSourceTarget) -> NSRange? {
        let escapedTag = NSRegularExpression.escapedPattern(
            for: target.tagName.lowercased()
        )
        guard let tagRegex = try? NSRegularExpression(
            pattern: #"<\s*"# + escapedTag + #"\b[^>]*>"#,
            options: [.caseInsensitive]
        ) else { return nil }

        let fullRange = NSRange(location: 0, length: (source as NSString).length)
        let matches = tagRegex.matches(in: source, range: fullRange)
        guard !matches.isEmpty else { return nil }

        if let identifier = target.identifier, !identifier.isEmpty {
            let escapedID = NSRegularExpression.escapedPattern(for: identifier)
            let idPattern = #"\bid\s*=\s*(['"])"# + escapedID + #"\1"#
            if let idRegex = try? NSRegularExpression(
                pattern: idPattern,
                options: [.caseInsensitive]
            ) {
                for match in matches {
                    let openingTag = (source as NSString).substring(with: match.range)
                    let tagRange = NSRange(
                        location: 0,
                        length: (openingTag as NSString).length
                    )
                    if idRegex.firstMatch(in: openingTag, range: tagRange) != nil {
                        return match.range
                    }
                }
            }
        }

        if matches.indices.contains(target.occurrence) {
            return matches[target.occurrence].range
        }
        return matches.first?.range
    }
}
