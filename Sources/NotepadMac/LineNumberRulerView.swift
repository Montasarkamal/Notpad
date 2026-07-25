import AppKit

final class LineNumberRulerView: NSRulerView {
    private weak var textView: NSTextView?
    private var lineStarts = [0]
    private var indexedTextLength = 0
    private var indexGeneration = 0
    private var indexingTask: Task<Void, Never>?
    private var diffTask: Task<Void, Never>?
    private var diffGeneration = 0
    private var lineDiff = LineDiffResult.empty
    private var foldRegionsByStartLine: [Int: FoldRegion] = [:]
    private var foldedStartLines: Set<Int> = []
    private var foldHitRects: [Int: NSRect] = [:]
    var onToggleFold: ((Int) -> Void)?
    private var gutterBackgroundColor = NSColor.windowBackgroundColor
    private var gutterTextColor = NSColor.secondaryLabelColor
    private var separatorColor = NSColor.separatorColor

    init(textView: NSTextView) {
        self.textView = textView
        super.init(scrollView: textView.enclosingScrollView, orientation: .verticalRuler)
        clientView = textView
        ruleThickness = 48
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func updateTheme(_ palette: EditorThemePalette) {
        gutterBackgroundColor = palette.gutterBackground
        gutterTextColor = palette.gutterText
        separatorColor = palette.separator
        needsDisplay = true
    }

    func rebuildLineIndex() {
        guard let textView else { return }
        indexGeneration += 1
        let generation = indexGeneration
        let text = textView.string
        indexingTask?.cancel()

        indexingTask = Task {
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            let starts = await Task.detached(priority: .utility) {
                var result = [0]
                result.reserveCapacity(max(1, text.utf16.count / 40))
                for (index, character) in text.utf16.enumerated() where character == 10 {
                    result.append(index + 1)
                }
                return result
            }.value
            guard generation == self.indexGeneration else { return }
            self.lineStarts = starts
            self.indexedTextLength = text.utf16.count
            self.needsDisplay = true
        }
    }

    func updateLineIndex(
        replacing oldRange: NSRange,
        with replacement: String
    ) {
        guard let textView else { return }
        indexingTask?.cancel()
        indexGeneration += 1

        guard let updated = Self.updatedLineStarts(
            lineStarts,
            oldTextLength: indexedTextLength,
            replacing: oldRange,
            with: replacement,
            in: textView.string
        ) else {
            rebuildLineIndex()
            return
        }

        lineStarts = updated
        indexedTextLength = (textView.string as NSString).length
        needsDisplay = true
    }

    func updateDiff(baseline: String, current: String) {
        diffTask?.cancel()
        diffGeneration += 1
        let generation = diffGeneration

        diffTask = Task {
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled else { return }
            let result = await Task.detached(priority: .utility) {
                LineDiffCalculator.calculate(
                    baseline: baseline,
                    current: current
                )
            }.value
            guard generation == self.diffGeneration else { return }
            self.lineDiff = result
            self.needsDisplay = true
        }
    }

    func updateFoldRegions(
        _ regions: [FoldRegion],
        foldedStartLines: Set<Int>
    ) {
        var byStartLine: [Int: FoldRegion] = [:]
        for region in regions {
            if let existing = byStartLine[region.startLine],
               existing.endLine >= region.endLine {
                continue
            }
            byStartLine[region.startLine] = region
        }
        foldRegionsByStartLine = byStartLine
        self.foldedStartLines = foldedStartLines
        needsDisplay = true
    }

    override func drawHashMarksAndLabels(in rect: NSRect) {
        guard let textView,
              let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer
        else { return }

        let gutterWidth = min(ruleThickness, bounds.width)
        let gutterRect = NSRect(
            x: bounds.minX,
            y: rect.minY,
            width: gutterWidth,
            height: rect.height
        )
        NSGraphicsContext.saveGraphicsState()
        foldHitRects.removeAll(keepingCapacity: true)
        NSBezierPath(rect: gutterRect).addClip()
        gutterBackgroundColor.setFill()
        gutterRect.fill()

        let visibleRect = textView.enclosingScrollView?.contentView.bounds ?? textView.visibleRect
        let textContainerOrigin = textView.textContainerOrigin
        let visibleContainerRect = visibleRect.offsetBy(
            dx: -textContainerOrigin.x,
            dy: -textContainerOrigin.y
        )
        let glyphRange = layoutManager.glyphRange(
            forBoundingRect: visibleContainerRect,
            in: textContainer
        )
        let string = textView.string as NSString

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular),
            .foregroundColor: gutterTextColor
        ]

        layoutManager.enumerateLineFragments(forGlyphRange: glyphRange) {
            [weak self] _, usedRect, _, glyphRange, _ in
            guard let self else { return }
            let charIndex = layoutManager.characterIndexForGlyph(at: glyphRange.location)
            if charIndex == 0 || string.character(at: max(0, charIndex - 1)) == 10 {
                let lineNumber = Self.lineNumber(
                    in: self.lineStarts,
                    for: charIndex
                )
                let lineIndex = lineNumber - 1
                let label = "\(lineNumber)" as NSString
                let size = label.size(withAttributes: attributes)
                let lineOriginInRuler = self.convert(
                    NSPoint(
                        x: textContainerOrigin.x,
                        y: usedRect.minY + textContainerOrigin.y
                    ),
                    from: textView
                )
                let point = NSPoint(
                    x: self.ruleThickness - size.width - 8,
                    y: lineOriginInRuler.y + (usedRect.height - size.height) / 2
                )
                if let change = self.lineDiff.changes[lineIndex] {
                    (change == .added ? NSColor.systemGreen : NSColor.systemOrange).setFill()
                    NSRect(
                        x: 1,
                        y: lineOriginInRuler.y,
                        width: 3,
                        height: max(2, usedRect.height)
                    ).fill()
                }
                if self.lineDiff.deletionsBefore.contains(lineIndex) {
                    NSColor.systemRed.setFill()
                    let marker = NSBezierPath()
                    marker.move(to: NSPoint(x: 5, y: lineOriginInRuler.y + 2))
                    marker.line(to: NSPoint(x: 11, y: lineOriginInRuler.y + 5))
                    marker.line(to: NSPoint(x: 5, y: lineOriginInRuler.y + 8))
                    marker.close()
                    marker.fill()
                }
                if self.foldRegionsByStartLine[lineIndex] != nil {
                    let centerY = lineOriginInRuler.y + usedRect.height / 2
                    let triangle = NSBezierPath()
                    if self.foldedStartLines.contains(lineIndex) {
                        triangle.move(to: NSPoint(x: 10, y: centerY - 4))
                        triangle.line(to: NSPoint(x: 10, y: centerY + 4))
                        triangle.line(to: NSPoint(x: 15, y: centerY))
                    } else {
                        triangle.move(to: NSPoint(x: 8, y: centerY - 2))
                        triangle.line(to: NSPoint(x: 16, y: centerY - 2))
                        triangle.line(to: NSPoint(x: 12, y: centerY + 3))
                    }
                    triangle.close()
                    self.gutterTextColor.setFill()
                    triangle.fill()
                    self.foldHitRects[lineIndex] = NSRect(
                        x: 5,
                        y: centerY - 8,
                        width: 14,
                        height: 16
                    )
                }
                label.draw(at: point, withAttributes: attributes)
            }
        }

        separatorColor.setFill()
        NSRect(
            x: gutterWidth - 1,
            y: rect.minY,
            width: 1,
            height: rect.height
        ).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if let line = foldHitRects.first(where: { $0.value.contains(point) })?.key {
            onToggleFold?(line)
            return
        }
        super.mouseDown(with: event)
    }

    nonisolated static func lineNumber(in values: [Int], for characterIndex: Int) -> Int {
        var lower = 0
        var upper = values.count
        while lower < upper {
            let middle = (lower + upper) / 2
            if values[middle] <= characterIndex {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        return max(1, lower)
    }

    nonisolated static func updatedLineStarts(
        _ values: [Int],
        oldTextLength: Int,
        replacing oldRange: NSRange,
        with replacement: String,
        in newText: String
    ) -> [Int]? {
        guard !values.isEmpty,
              oldRange.location >= 0,
              NSMaxRange(oldRange) <= oldTextLength
        else {
            return nil
        }

        let replacementLength = (replacement as NSString).length
        let delta = replacementLength - oldRange.length
        let source = newText as NSString
        guard source.length == oldTextLength + delta else {
            return nil
        }

        let containingLineIndex = max(
            0,
            upperBoundIndex(in: values, for: oldRange.location) - 1
        )
        let scanStart = values[containingLineIndex]
        let oldEditEnd = NSMaxRange(oldRange)
        let boundaryIndex = values.firstIndex { $0 > oldEditEnd }
        let oldScanEnd = boundaryIndex.map { values[$0] } ?? oldTextLength
        let newScanEnd = min(source.length, max(scanStart, oldScanEnd + delta))

        var updated = Array(values[..<containingLineIndex])
        updated.append(scanStart)

        if newScanEnd > scanStart {
            let fragment = source.substring(
                with: NSRange(
                    location: scanStart,
                    length: newScanEnd - scanStart
                )
            )
            for (offset, unit) in fragment.utf16.enumerated() where unit == 10 {
                let lineStart = scanStart + offset + 1
                if updated.last != lineStart {
                    updated.append(lineStart)
                }
            }
        }

        if let boundaryIndex {
            for oldStart in values.dropFirst(boundaryIndex + 1) {
                let shifted = oldStart + delta
                if shifted >= 0,
                   shifted <= source.length,
                   updated.last != shifted {
                    updated.append(shifted)
                }
            }
        }

        return updated
    }

    nonisolated private static func upperBoundIndex(
        in values: [Int],
        for target: Int
    ) -> Int {
        var lower = 0
        var upper = values.count
        while lower < upper {
            let middle = (lower + upper) / 2
            if values[middle] <= target {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        return lower
    }
}
