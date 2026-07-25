import Foundation
import AppKit
import Testing
@testable import MNDPadMac

@Test func detectsCommonLineEndings() {
    #expect(TextFileCodec.detectLineEnding(in: "a\nb\n") == .lf)
    #expect(TextFileCodec.detectLineEnding(in: "a\r\nb\r\n") == .crlf)
    #expect(TextFileCodec.detectLineEnding(in: "a\rb\r") == .cr)
}

@Test func normalizesAndRestoresCRLF() throws {
    let decoded = try TextFileCodec.decode(Data("a\r\nb\r\n".utf8))
    #expect(decoded.text == "a\nb\n")
    #expect(decoded.lineEnding == .crlf)

    let encoded = try TextFileCodec.encode(
        decoded.text,
        encoding: .utf8,
        lineEnding: .crlf
    )
    #expect(String(data: encoded, encoding: .utf8) == "a\r\nb\r\n")
}

@Test func detectsUTF16BOM() throws {
    var data = Data([0xFF, 0xFE])
    data.append("Hello".data(using: .utf16LittleEndian)!)
    let decoded = try TextFileCodec.decode(data)
    #expect(decoded.text == "Hello")
    #expect(decoded.encoding == .utf16LittleEndian)
}

@Test func readsUTF8HTML() throws {
    let html = "<!doctype html><html><body><h1>مرحبًا</h1></body></html>"
    let decoded = try TextFileCodec.decode(Data(html.utf8))
    #expect(decoded.text == html)
    #expect(decoded.encoding == .utf8)
}

@Test func locatesHTMLSourceByIDAndOccurrence() {
    let source = #"<div class="first"></div><div id="target"></div><div></div>"#
    let byID = HTMLSourceLocator.range(
        in: source,
        target: HTMLSourceTarget(tagName: "div", identifier: "target", occurrence: 1)
    )
    #expect(byID.map { (source as NSString).substring(with: $0) } == #"<div id="target">"#)

    let byOccurrence = HTMLSourceLocator.range(
        in: source,
        target: HTMLSourceTarget(tagName: "div", identifier: nil, occurrence: 2)
    )
    #expect(byOccurrence.map { (source as NSString).substring(with: $0) } == "<div>")
}

@MainActor
@Test func loadsExtensibleSyntaxCatalog() {
    let catalog = SyntaxCatalog.shared
    #expect(catalog.definitions.count >= 7)
    #expect(catalog.languageIdentifier(forFileExtension: "HTML") == "html")
    #expect(catalog.languageIdentifier(forFileExtension: "tsx") == "javascript")
    #expect(catalog.languageIdentifier(forFileExtension: "swift") == "swift")
}

@MainActor
@Test func decodesCustomSyntaxDefinition() {
    let data = Data("""
    [{
      "id": "demo",
      "name": "Demo",
      "fileExtensions": ["demo"],
      "source": null,
      "rules": [{"pattern": "\\\\bhello\\\\b", "role": "keyword"}]
    }]
    """.utf8)
    let catalog = SyntaxCatalog(data: data)
    #expect(catalog.definition(forFileExtension: "demo")?.name == "Demo")
}

@MainActor
@Test func compilesEveryBundledSyntaxRule() throws {
    for definition in SyntaxCatalog.shared.definitions {
        for rule in definition.rules {
            _ = try NSRegularExpression(
                pattern: rule.pattern,
                options: [.anchorsMatchLines]
            )
        }
    }
}

@Test func detectsMixedTextBaseDirection() {
    #expect(MixedTextDirection.baseDirection(in: "مرحباً MNDPad") == .rightToLeft)
    #expect(MixedTextDirection.baseDirection(in: "MNDPad محرر") == .leftToRight)
    #expect(MixedTextDirection.baseDirection(in: "123 — العربية English") == .rightToLeft)
    #expect(MixedTextDirection.baseDirection(in: "123 :)") == .natural)
}

@MainActor
@Test func appliesDirectionIndependentlyToEachParagraph() {
    let value = "العربية MNDPad\nMNDPad العربية"
    let storage = NSTextStorage(string: value)
    MixedTextDirection.apply(
        to: storage,
        source: value as NSString,
        range: NSRange(location: 0, length: (value as NSString).length)
    )

    let firstStyle = storage.attribute(.paragraphStyle, at: 0, effectiveRange: nil)
        as? NSParagraphStyle
    let secondLineLocation = (value as NSString).range(of: "MNDPad العربية").location
    let secondStyle = storage.attribute(
        .paragraphStyle,
        at: secondLineLocation,
        effectiveRange: nil
    ) as? NSParagraphStyle

    #expect(firstStyle?.baseWritingDirection == .rightToLeft)
    #expect(secondStyle?.baseWritingDirection == .leftToRight)
}

@Test func providesDistinctEditorThemes() {
    #expect(EditorTheme.allCases.count == 5)

    for theme in EditorTheme.allCases {
        let palette = theme.palette(isDark: true)
        #expect(palette.background != palette.foreground)
        #expect(palette.selection != palette.background)
    }

    let graphite = EditorTheme.graphite.palette(isDark: true)
    #expect(graphite.background != EditorTheme.paper.palette(isDark: false).background)
}

@Test func detectsLanguagesForUnsavedDocuments() {
    #expect(LanguageDetector.fileExtensionHint(
        for: "<!DOCTYPE html><html><body>Hello</body></html>"
    ) == "html")
    #expect(LanguageDetector.fileExtensionHint(
        for: "const greeting = 'مرحباً';"
    ) == "js")
    #expect(LanguageDetector.fileExtensionHint(
        for: "import SwiftUI\nstruct ContentView: View {}"
    ) == "swift")
    #expect(LanguageDetector.fileExtensionHint(
        for: "def greet(name):\n    return name"
    ) == "py")
    #expect(LanguageDetector.fileExtensionHint(
        for: "{\"name\":\"MNDPad\",\"version\":16}"
    ) == "json")
}

@MainActor
@Test func unsavedHTMLDocumentReceivesLanguageHint() {
    let document = EditorDocument(text: "<html><script>const value = 1;</script></html>")
    #expect(document.languageHint == "html")
}

@MainActor
@Test func manuallyOverridesAndDisablesSyntaxLanguage() {
    let document = EditorDocument(
        text: "<html></html>",
        url: URL(fileURLWithPath: "/tmp/example.html")
    )
    #expect(document.languageHint == "html")

    document.languageOverride = "py"
    #expect(document.languageHint == "py")

    document.languageOverride = "__plain__"
    #expect(document.languageHint.isEmpty)

    document.languageOverride = nil
    #expect(document.languageHint == "html")
}

@Test func detectsBraceAndHTMLFoldRegions() {
    let javascript = """
    function greet() {
      if (true) {
        return "hello";
      }
    }
    """
    let braceRegions = CodeFoldingAnalyzer.regions(
        in: javascript,
        languageHint: "js"
    )
    #expect(braceRegions.contains { $0.startLine == 0 && $0.endLine == 4 })
    #expect(braceRegions.contains { $0.startLine == 1 && $0.endLine == 3 })

    let html = """
    <main>
      <section>
        <p>Hello</p>
      </section>
    </main>
    """
    let htmlRegions = CodeFoldingAnalyzer.regions(
        in: html,
        languageHint: "html"
    )
    #expect(htmlRegions.contains { $0.startLine == 0 && $0.endLine == 4 })
    #expect(htmlRegions.contains { $0.startLine == 1 && $0.endLine == 3 })
}

@Test func ignoresBracesInsideStringsAndCommentsWhenFolding() {
    let source = """
    const text = "{";
    // }
    function run() {
      return true;
    }
    """
    let regions = CodeFoldingAnalyzer.regions(in: source, languageHint: "js")
    #expect(regions.count == 1)
    #expect(regions.first?.startLine == 2)
}

@Test func calculatesAddedModifiedAndDeletedLineIndicators() {
    let changed = LineDiffCalculator.calculate(
        baseline: "alpha\nbeta\ngamma",
        current: "alpha\nBETA\ngamma\ndelta"
    )
    #expect(changed.changes[1] == .modified)
    #expect(changed.changes[3] == .added)

    let deleted = LineDiffCalculator.calculate(
        baseline: "alpha\nbeta\ngamma",
        current: "alpha\ngamma"
    )
    #expect(deleted.deletionsBefore.contains(1))
}

@Test func calculatesLogicalLineNumbersFromCharacterOffsets() {
    let lineStarts = [0, 6, 12, 20]
    #expect(LineNumberRulerView.lineNumber(in: lineStarts, for: 0) == 1)
    #expect(LineNumberRulerView.lineNumber(in: lineStarts, for: 5) == 1)
    #expect(LineNumberRulerView.lineNumber(in: lineStarts, for: 6) == 2)
    #expect(LineNumberRulerView.lineNumber(in: lineStarts, for: 19) == 3)
    #expect(LineNumberRulerView.lineNumber(in: lineStarts, for: 20) == 4)
}

@Test func incrementallyUpdatesLineStarts() {
    let original = "one\ntwo\nthree"
    let originalStarts = [0, 4, 8]

    let inserted = "one\nnew\ntwo\nthree"
    let afterInsert = LineNumberRulerView.updatedLineStarts(
        originalStarts,
        oldTextLength: (original as NSString).length,
        replacing: NSRange(location: 4, length: 0),
        with: "new\n",
        in: inserted
    )
    #expect(afterInsert == [0, 4, 8, 12])

    let deleted = "one\nthree"
    let afterDelete = LineNumberRulerView.updatedLineStarts(
        originalStarts,
        oldTextLength: (original as NSString).length,
        replacing: NSRange(location: 4, length: 4),
        with: "",
        in: deleted
    )
    #expect(afterDelete == [0, 4])

    let sameLine = "ONE\ntwo\nthree"
    let afterSameLineEdit = LineNumberRulerView.updatedLineStarts(
        originalStarts,
        oldTextLength: (original as NSString).length,
        replacing: NSRange(location: 0, length: 3),
        with: "ONE",
        in: sameLine
    )
    #expect(afterSameLineEdit == originalStarts)
}

@Test func incrementalLineIndexMatchesFullRebuild() {
    let cases: [(String, NSRange, String)] = [
        ("a\nb\nc", NSRange(location: 1, length: 1), ""),
        ("a\nb\nc", NSRange(location: 2, length: 0), "x\ny\n"),
        ("alpha\nbeta\ngamma", NSRange(location: 3, length: 9), "—\n"),
        ("مرحبا\nMNDPad", NSRange(location: 0, length: 5), "أهلاً"),
        ("emoji 😀\nnext", NSRange(location: 6, length: 2), "🚀"),
        ("one line", NSRange(location: 8, length: 0), "\n"),
        ("first\nsecond", NSRange(location: 0, length: 12), "")
    ]

    func starts(in text: String) -> [Int] {
        var result = [0]
        for (offset, unit) in text.utf16.enumerated() where unit == 10 {
            result.append(offset + 1)
        }
        return result
    }

    for (original, range, replacement) in cases {
        let updatedText = (original as NSString).replacingCharacters(
            in: range,
            with: replacement
        )
        let incremental = LineNumberRulerView.updatedLineStarts(
            starts(in: original),
            oldTextLength: (original as NSString).length,
            replacing: range,
            with: replacement,
            in: updatedText
        )
        #expect(incremental == starts(in: updatedText))
    }
}
