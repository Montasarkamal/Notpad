@preconcurrency import AppKit
import SwiftUI

struct CodeEditorView: NSViewRepresentable {
    @ObservedObject var document: EditorDocument
    @ObservedObject var appState: EditorAppState
    @ObservedObject var settings: AppSettings

    func makeCoordinator() -> Coordinator {
        Coordinator(document: document)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else {
            return scrollView
        }
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = !settings.wordWrap
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.contentView.postsBoundsChangedNotifications = true
        guard let textContainer = textView.textContainer else {
            return scrollView
        }
        textContainer.containerSize = NSSize(
            width: settings.wordWrap
                ? max(scrollView.contentSize.width, 640)
                : CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        textContainer.widthTracksTextView = settings.wordWrap
        textContainer.heightTracksTextView = false
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.allowsUndo = document.estimatedByteCount < 20_000_000
        textView.usesFindBar = false
        textView.alignment = .natural
        textView.baseWritingDirection = .natural
        textView.defaultParagraphStyle = MixedTextDirection.naturalParagraphStyle
        textView.font = NSFont.monospacedSystemFont(
            ofSize: settings.fontSize,
            weight: NSFont.Weight.regular
        )
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.minSize = NSSize(
            width: 0,
            height: max(scrollView.contentSize.height, 480)
        )
        textView.maxSize = NSSize(
            width: CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = !settings.wordWrap
        textView.autoresizingMask = settings.wordWrap
            ? NSView.AutoresizingMask.width
            : NSView.AutoresizingMask()
        textView.string = document.text

        let ruler = LineNumberRulerView(textView: textView)
        scrollView.verticalRulerView = ruler
        scrollView.hasVerticalRuler = true
        scrollView.rulersVisible = true
        scrollView.tile()

        context.coordinator.connect(
            textView: textView,
            scrollView: scrollView,
            ruler: ruler
        )
        context.coordinator.applyTheme(
            isDark: context.environment.colorScheme == .dark,
            editorTheme: settings.editorTheme
        )
        ruler.rebuildLineIndex()
        context.coordinator.updateLanguageIfNeeded()
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = context.coordinator.textView else { return }
        context.coordinator.document = document
        context.coordinator.updateDocumentDiffIfNeeded()
        context.coordinator.applyTheme(
            isDark: context.environment.colorScheme == .dark,
            editorTheme: settings.editorTheme
        )
        let viewport = scrollView.contentSize
        if viewport.width > 0, viewport.height > 0 {
            var frame = textView.frame
            frame.size.width = max(frame.width, viewport.width)
            frame.size.height = max(frame.height, viewport.height)
            textView.frame = frame
            textView.minSize = viewport
        }

        if textView.string != document.text {
            let selectedRange = textView.selectedRange()
            textView.string = document.text
            context.coordinator.didReplaceEntireText()
            textView.setSelectedRange(NSIntersectionRange(
                selectedRange,
                NSRange(location: 0, length: (document.text as NSString).length)
            ))
        }

        textView.font = NSFont.monospacedSystemFont(
            ofSize: settings.fontSize,
            weight: NSFont.Weight.regular
        )
        textView.isHorizontallyResizable = !settings.wordWrap
        textView.textContainer?.widthTracksTextView = settings.wordWrap
        textView.textContainer?.containerSize = NSSize(
            width: settings.wordWrap
                ? scrollView.contentSize.width
                : CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        scrollView.hasHorizontalScroller = !settings.wordWrap

        context.coordinator.updateLanguageIfNeeded()
        if let request = document.revealRequest,
           request.id != context.coordinator.lastRevealRequestID {
            context.coordinator.lastRevealRequestID = request.id
            context.coordinator.reveal(request.range)
        }
        if context.coordinator.lastFindGeneration != appState.findGeneration {
            context.coordinator.lastFindGeneration = appState.findGeneration
            context.coordinator.find(appState.findText)
        }
        if context.coordinator.lastReplaceGeneration != appState.replaceGeneration {
            context.coordinator.lastReplaceGeneration = appState.replaceGeneration
            context.coordinator.replaceNext(
                appState.findText,
                with: appState.replacementText
            )
        }
        if context.coordinator.lastReplaceAllGeneration != appState.replaceAllGeneration {
            context.coordinator.lastReplaceAllGeneration = appState.replaceAllGeneration
            context.coordinator.replaceAll(
                appState.findText,
                with: appState.replacementText
            )
        }
        if context.coordinator.lastFoldCurrentGeneration != appState.foldCurrentGeneration {
            context.coordinator.lastFoldCurrentGeneration = appState.foldCurrentGeneration
            context.coordinator.foldCurrentBlock()
        }
        if context.coordinator.lastFoldAllGeneration != appState.foldAllGeneration {
            context.coordinator.lastFoldAllGeneration = appState.foldAllGeneration
            context.coordinator.foldAllBlocks()
        }
        if context.coordinator.lastUnfoldAllGeneration != appState.unfoldAllGeneration {
            context.coordinator.lastUnfoldAllGeneration = appState.unfoldAllGeneration
            context.coordinator.unfoldAllBlocks()
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate, @preconcurrency NSLayoutManagerDelegate {
        var document: EditorDocument
        weak var textView: NSTextView?
        weak var ruler: LineNumberRulerView?
        var highlighter: SyntaxHighlighter?
        var boundsObserver: NSObjectProtocol?
        var lastFindGeneration = 0
        var lastReplaceGeneration = 0
        var lastReplaceAllGeneration = 0
        var lastFoldCurrentGeneration = 0
        var lastFoldAllGeneration = 0
        var lastUnfoldAllGeneration = 0
        var lastRevealRequestID: UUID?
        private var lastDiffGeneration = -1
        private var lastLanguageHint: String?
        private var lastThemeKey: String?
        private var pendingTextEdit: (range: NSRange, replacement: String)?
        private var foldingTask: Task<Void, Never>?
        private var foldingGeneration = 0
        private var foldRegions: [FoldRegion] = []
        private var foldedRegionKeys: Set<String> = []

        init(document: EditorDocument) {
            self.document = document
        }

        deinit {
            if let boundsObserver {
                NotificationCenter.default.removeObserver(boundsObserver)
            }
        }

        func connect(
            textView: NSTextView,
            scrollView: NSScrollView,
            ruler: LineNumberRulerView
        ) {
            self.textView = textView
            self.ruler = ruler
            self.highlighter = SyntaxHighlighter(textView: textView)
            textView.layoutManager?.delegate = self
            ruler.onToggleFold = { [weak self] line in
                self?.toggleFold(startingAt: line)
            }
            updateDocumentDiffIfNeeded()
            scheduleFoldingAnalysis()
            boundsObserver = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification,
                object: scrollView.contentView,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.ruler?.needsDisplay = true
                    self?.highlighter?.schedule()
                }
            }
        }

        func applyTheme(isDark: Bool, editorTheme: EditorTheme) {
            let themeKey = "\(editorTheme.rawValue)-\(isDark)"
            guard lastThemeKey != themeKey, let textView else { return }
            lastThemeKey = themeKey
            let palette = editorTheme.palette(isDark: isDark)

            textView.drawsBackground = true
            textView.backgroundColor = palette.background
            textView.textColor = palette.foreground
            textView.insertionPointColor = palette.insertionPoint
            textView.selectedTextAttributes = [
                .backgroundColor: palette.selection
            ]
            if let storage = textView.textStorage, storage.length > 0 {
                storage.addAttribute(
                    .foregroundColor,
                    value: palette.foreground,
                    range: NSRange(location: 0, length: storage.length)
                )
            }
            ruler?.updateTheme(palette)
            highlighter?.updateTheme(palette)
        }

        func textDidChange(_ notification: Notification) {
            guard let textView else { return }
            document.replaceTextFromEditor(textView.string)
            updateDocumentDiffIfNeeded()
            if let pendingTextEdit {
                ruler?.updateLineIndex(
                    replacing: pendingTextEdit.range,
                    with: pendingTextEdit.replacement
                )
            } else {
                ruler?.rebuildLineIndex()
            }
            pendingTextEdit = nil
            highlighter?.schedule()
            foldedRegionKeys.removeAll()
            scheduleFoldingAnalysis()
        }

        func textView(
            _ textView: NSTextView,
            shouldChangeTextIn affectedCharRange: NSRange,
            replacementString: String?
        ) -> Bool {
            pendingTextEdit = (
                range: affectedCharRange,
                replacement: replacementString ?? ""
            )
            return true
        }

        func didReplaceEntireText() {
            pendingTextEdit = nil
            ruler?.rebuildLineIndex()
            highlighter?.schedule()
            updateDocumentDiffIfNeeded()
            foldedRegionKeys.removeAll()
            scheduleFoldingAnalysis()
        }

        func updateDocumentDiffIfNeeded() {
            guard lastDiffGeneration != document.diffGeneration else { return }
            lastDiffGeneration = document.diffGeneration
            ruler?.updateDiff(
                baseline: document.savedText,
                current: document.text
            )
        }

        func updateLanguageIfNeeded() {
            let language = document.languageHint
            guard lastLanguageHint != language else { return }
            lastLanguageHint = language
            highlighter?.updateLanguage(language)
            foldedRegionKeys.removeAll()
            scheduleFoldingAnalysis()
        }

        func scheduleFoldingAnalysis() {
            guard let textView else { return }
            foldingTask?.cancel()
            foldingGeneration += 1
            let generation = foldingGeneration
            let text = textView.string
            let language = document.languageHint

            foldingTask = Task {
                try? await Task.sleep(for: .milliseconds(220))
                guard !Task.isCancelled else { return }
                let regions = await Task.detached(priority: .utility) {
                    CodeFoldingAnalyzer.regions(
                        in: text,
                        languageHint: language
                    )
                }.value
                guard generation == self.foldingGeneration else { return }
                self.foldRegions = regions
                let availableKeys = Set(regions.map(\.key))
                self.foldedRegionKeys.formIntersection(availableKeys)
                self.applyFoldState()
            }
        }

        func toggleFold(startingAt line: Int) {
            guard let region = foldRegions
                .filter({ $0.startLine == line })
                .max(by: { $0.endLine < $1.endLine })
            else { return }
            if foldedRegionKeys.contains(region.key) {
                foldedRegionKeys.remove(region.key)
            } else {
                foldedRegionKeys.insert(region.key)
            }
            applyFoldState()
        }

        func foldCurrentBlock() {
            guard let textView else { return }
            let location = textView.selectedRange().location
            guard let region = foldRegions
                .filter({ NSLocationInRange(location, $0.fullRange) })
                .min(by: { $0.fullRange.length < $1.fullRange.length })
            else { return }
            foldedRegionKeys.insert(region.key)
            applyFoldState()
        }

        func foldAllBlocks() {
            foldedRegionKeys = Set(foldRegions.map(\.key))
            applyFoldState()
        }

        func unfoldAllBlocks() {
            foldedRegionKeys.removeAll()
            applyFoldState()
        }

        private func applyFoldState() {
            guard let textView, let layoutManager = textView.layoutManager else { return }
            let foldedStarts = Set(
                foldRegions
                    .filter { foldedRegionKeys.contains($0.key) }
                    .map(\.startLine)
            )
            ruler?.updateFoldRegions(
                foldRegions,
                foldedStartLines: foldedStarts
            )
            let fullRange = NSRange(
                location: 0,
                length: (textView.string as NSString).length
            )
            layoutManager.invalidateGlyphs(
                forCharacterRange: fullRange,
                changeInLength: 0,
                actualCharacterRange: nil
            )
            layoutManager.invalidateLayout(
                forCharacterRange: fullRange,
                actualCharacterRange: nil
            )
            textView.needsDisplay = true
        }

        private func isFolded(characterIndex: Int) -> Bool {
            foldRegions.contains {
                foldedRegionKeys.contains($0.key)
                    && NSLocationInRange(characterIndex, $0.hiddenRange)
            }
        }

        func layoutManager(
            _ layoutManager: NSLayoutManager,
            shouldGenerateGlyphs glyphs: UnsafePointer<CGGlyph>,
            properties props: UnsafePointer<NSLayoutManager.GlyphProperty>,
            characterIndexes charIndexes: UnsafePointer<Int>,
            font aFont: NSFont,
            forGlyphRange glyphRange: NSRange
        ) -> Int {
            var properties = Array(
                UnsafeBufferPointer(start: props, count: glyphRange.length)
            )
            var changed = false
            for index in properties.indices where isFolded(
                characterIndex: charIndexes[index]
            ) {
                properties[index].insert(.null)
                changed = true
            }
            guard changed else { return 0 }

            properties.withUnsafeBufferPointer { propertiesBuffer in
                layoutManager.setGlyphs(
                    glyphs,
                    properties: propertiesBuffer.baseAddress!,
                    characterIndexes: charIndexes,
                    font: aFont,
                    forGlyphRange: glyphRange
                )
            }
            return glyphRange.length
        }

        func find(_ query: String) {
            guard let textView, !query.isEmpty else { return }
            let source = textView.string as NSString
            let start = NSMaxRange(textView.selectedRange())
            let tail = NSRange(location: min(start, source.length), length: max(0, source.length - start))
            var found = source.range(of: query, options: .caseInsensitive, range: tail)
            if found.location == NSNotFound {
                found = source.range(
                    of: query,
                    options: .caseInsensitive,
                    range: NSRange(location: 0, length: source.length)
                )
            }
            guard found.location != NSNotFound else {
                NSSound.beep()
                return
            }
            textView.setSelectedRange(found)
            textView.scrollRangeToVisible(found)
            textView.window?.makeFirstResponder(textView)
        }

        func reveal(_ range: NSRange) {
            guard let textView else { return }
            let validRange = NSIntersectionRange(
                range,
                NSRange(location: 0, length: (textView.string as NSString).length)
            )
            guard validRange.length > 0 else { return }
            textView.setSelectedRange(validRange)
            textView.scrollRangeToVisible(validRange)
            textView.showFindIndicator(for: validRange)
            textView.window?.makeFirstResponder(textView)
        }

        func replaceNext(_ query: String, with replacement: String) {
            guard let textView, !query.isEmpty else { return }
            let selection = textView.selectedRange()
            let source = textView.string as NSString
            if selection.length > 0,
               source.substring(with: selection).caseInsensitiveCompare(query) == .orderedSame {
                textView.insertText(replacement, replacementRange: selection)
            }
            find(query)
        }

        func replaceAll(_ query: String, with replacement: String) {
            guard let textView, !query.isEmpty else { return }
            let updated = textView.string.replacingOccurrences(
                of: query,
                with: replacement,
                options: .caseInsensitive
            )
            guard updated != textView.string else {
                NSSound.beep()
                return
            }
            textView.string = updated
            document.replaceTextFromEditor(updated)
            updateDocumentDiffIfNeeded()
            ruler?.needsDisplay = true
            ruler?.rebuildLineIndex()
            highlighter?.schedule()
        }
    }
}
