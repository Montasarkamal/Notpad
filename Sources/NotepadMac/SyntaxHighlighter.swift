import AppKit

@MainActor
final class SyntaxHighlighter {
    private weak var textView: NSTextView?
    private let catalog: SyntaxCatalog
    private var pendingWork: DispatchWorkItem?
    private var fileExtension = ""
    private var palette = EditorTheme.system.palette(isDark: false)
    private var compiledRules: [(regex: NSRegularExpression, role: SyntaxColorRole)] = []

    init(textView: NSTextView, catalog: SyntaxCatalog = .shared) {
        self.textView = textView
        self.catalog = catalog
    }

    func updateLanguage(_ fileExtension: String) {
        let normalized = fileExtension.lowercased()
        guard self.fileExtension != normalized else { return }
        self.fileExtension = normalized
        compiledRules = catalog.definition(forFileExtension: normalized)?.rules.compactMap { rule in
            guard let regex = try? NSRegularExpression(
                pattern: rule.pattern,
                options: [.anchorsMatchLines]
            ) else {
                return nil
            }
            return (regex, rule.role)
        } ?? []
        schedule()
    }

    func updateTheme(_ palette: EditorThemePalette) {
        self.palette = palette
        schedule()
    }

    func schedule() {
        pendingWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.highlight() }
        pendingWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: work)
    }

    private func highlight() {
        guard let textView, let storage = textView.textStorage else { return }
        let fullLength = storage.length
        guard fullLength > 0 else { return }

        let targetRange: NSRange
        if fullLength > 2_000_000,
           let layout = textView.layoutManager,
           let textContainer = textView.textContainer {
            let visibleGlyphs = layout.glyphRange(
                forBoundingRect: textView.visibleRect.insetBy(dx: -200, dy: -1_000),
                in: textContainer
            )
            let visibleCharacters = layout.characterRange(
                forGlyphRange: visibleGlyphs,
                actualGlyphRange: nil
            )
            targetRange = NSIntersectionRange(
                NSRange(
                    location: max(0, visibleCharacters.location - 20_000),
                    length: visibleCharacters.length + 40_000
                ),
                NSRange(location: 0, length: fullLength)
            )
        } else {
            targetRange = NSRange(location: 0, length: fullLength)
        }

        storage.beginEditing()
        storage.addAttribute(.foregroundColor, value: palette.foreground, range: targetRange)
        let source = storage.string
        MixedTextDirection.apply(
            to: storage,
            source: source as NSString,
            range: targetRange
        )
        for rule in compiledRules {
            rule.regex.enumerateMatches(in: source, range: targetRange) { [weak self] match, _, _ in
                guard let self, let match else { return }
                storage.addAttribute(
                    .foregroundColor,
                    value: palette.color(for: rule.role),
                    range: match.range
                )
            }
        }
        storage.endEditing()
    }

}
