import Foundation

struct FoldRegion: Hashable, Sendable {
    let startLine: Int
    let endLine: Int
    let fullRange: NSRange
    let hiddenRange: NSRange

    var key: String {
        "\(startLine):\(endLine)"
    }
}

enum CodeFoldingAnalyzer {
    static func regions(in text: String, languageHint: String) -> [FoldRegion] {
        let source = text as NSString
        let lineStarts = makeLineStarts(text)
        var regions = braceRegions(
            in: source,
            lineStarts: lineStarts
        )
        if ["html", "htm", "xhtml", "xml"].contains(languageHint) {
            regions.append(contentsOf: htmlRegions(
                in: source,
                lineStarts: lineStarts
            ))
        }
        return Array(Set(regions)).sorted {
            $0.startLine == $1.startLine
                ? $0.endLine > $1.endLine
                : $0.startLine < $1.startLine
        }
    }

    private static func braceRegions(
        in source: NSString,
        lineStarts: [Int]
    ) -> [FoldRegion] {
        var stack: [Int] = []
        var regions: [FoldRegion] = []
        var index = 0
        var quote: unichar?
        var escaped = false
        var lineComment = false
        var blockComment = false

        while index < source.length {
            let unit = source.character(at: index)
            let next = index + 1 < source.length
                ? source.character(at: index + 1)
                : 0

            if lineComment {
                if unit == 10 { lineComment = false }
                index += 1
                continue
            }
            if blockComment {
                if unit == 42, next == 47 {
                    blockComment = false
                    index += 2
                } else {
                    index += 1
                }
                continue
            }
            if let activeQuote = quote {
                if escaped {
                    escaped = false
                } else if unit == 92 {
                    escaped = true
                } else if unit == activeQuote {
                    quote = nil
                }
                index += 1
                continue
            }

            if unit == 47, next == 47 {
                lineComment = true
                index += 2
                continue
            }
            if unit == 47, next == 42 {
                blockComment = true
                index += 2
                continue
            }
            if unit == 34 || unit == 39 || unit == 96 {
                quote = unit
            } else if unit == 123 {
                stack.append(index)
            } else if unit == 125, let opening = stack.popLast(),
                      let region = makeRegion(
                        opening: opening,
                        closing: index,
                        sourceLength: source.length,
                        lineStarts: lineStarts
                      ) {
                regions.append(region)
            }
            index += 1
        }
        return regions
    }

    private static func htmlRegions(
        in source: NSString,
        lineStarts: [Int]
    ) -> [FoldRegion] {
        let pattern = #"<\s*(/?)\s*([A-Za-z][A-Za-z0-9:-]*)\b[^>]*?>"#
        guard let regex = try? NSRegularExpression(
            pattern: pattern,
            options: [.caseInsensitive]
        ) else { return [] }

        let voidTags: Set<String> = [
            "area", "base", "br", "col", "embed", "hr", "img",
            "input", "link", "meta", "param", "source", "track", "wbr"
        ]
        var stack: [(name: String, offset: Int)] = []
        var regions: [FoldRegion] = []

        for match in regex.matches(
            in: source as String,
            range: NSRange(location: 0, length: source.length)
        ) {
            let whole = source.substring(with: match.range)
            let isClosing = match.range(at: 1).length > 0
            let name = source.substring(with: match.range(at: 2)).lowercased()
            if voidTags.contains(name) || whole.hasSuffix("/>") {
                continue
            }
            if isClosing {
                guard let stackIndex = stack.lastIndex(where: { $0.name == name }) else {
                    continue
                }
                let opening = stack.remove(at: stackIndex)
                if let region = makeRegion(
                    opening: opening.offset,
                    closing: match.range.location,
                    sourceLength: source.length,
                    lineStarts: lineStarts
                ) {
                    regions.append(region)
                }
            } else {
                stack.append((name, match.range.location))
            }
        }
        return regions
    }

    private static func makeRegion(
        opening: Int,
        closing: Int,
        sourceLength: Int,
        lineStarts: [Int]
    ) -> FoldRegion? {
        let startLine = lineIndex(for: opening, starts: lineStarts)
        let endLine = lineIndex(for: closing, starts: lineStarts)
        guard endLine > startLine,
              startLine + 1 < lineStarts.count
        else { return nil }

        let hiddenStart = lineStarts[startLine + 1]
        let hiddenEnd = lineStarts[endLine]
        guard hiddenEnd > hiddenStart,
              hiddenEnd <= sourceLength
        else { return nil }
        return FoldRegion(
            startLine: startLine,
            endLine: endLine,
            fullRange: NSRange(
                location: opening,
                length: closing - opening + 1
            ),
            hiddenRange: NSRange(
                location: hiddenStart,
                length: hiddenEnd - hiddenStart
            )
        )
    }

    private static func makeLineStarts(_ text: String) -> [Int] {
        var starts = [0]
        for (offset, unit) in text.utf16.enumerated() where unit == 10 {
            starts.append(offset + 1)
        }
        return starts
    }

    private static func lineIndex(for offset: Int, starts: [Int]) -> Int {
        var lower = 0
        var upper = starts.count
        while lower < upper {
            let middle = (lower + upper) / 2
            if starts[middle] <= offset {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        return max(0, lower - 1)
    }
}
