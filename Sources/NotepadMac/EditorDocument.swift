import AppKit
import Foundation

@MainActor
final class EditorDocument: ObservableObject, Identifiable {
    let id: UUID
    @Published var text: String
    @Published var url: URL?
    @Published var encoding: TextEncoding
    @Published var lineEnding: LineEnding
    @Published var isDirty: Bool
    @Published var languageOverride: String?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var revealRequest: SourceRevealRequest?
    private(set) var savedText: String
    private(set) var diffGeneration = 0

    init(
        id: UUID = UUID(),
        text: String = "",
        url: URL? = nil,
        encoding: TextEncoding = .utf8,
        lineEnding: LineEnding = .lf,
        isDirty: Bool = false,
        languageOverride: String? = nil,
        savedText: String? = nil
    ) {
        self.id = id
        self.text = text
        self.url = url
        self.encoding = encoding
        self.lineEnding = lineEnding
        self.isDirty = isDirty
        self.languageOverride = languageOverride
        self.savedText = savedText ?? (isDirty ? "" : text)
    }

    var displayName: String {
        url?.lastPathComponent ?? Localization.text("untitled")
    }

    var languageHint: String {
        if languageOverride == "__plain__" {
            return ""
        }
        if let languageOverride, !languageOverride.isEmpty {
            return languageOverride
        }
        let fileExtension = url?.pathExtension.lowercased() ?? ""
        if !fileExtension.isEmpty {
            return fileExtension
        }
        return LanguageDetector.fileExtensionHint(for: text)
    }

    var estimatedByteCount: Int {
        text.utf8.count
    }

    func replaceTextFromEditor(_ newText: String) {
        guard text != newText else { return }
        text = newText
        isDirty = true
        diffGeneration += 1
    }

    func markSaved() {
        savedText = text
        isDirty = false
        diffGeneration += 1
    }

    func revealHTMLSource(for target: HTMLSourceTarget) {
        guard let range = HTMLSourceLocator.range(in: text, target: target) else {
            NSSound.beep()
            return
        }
        revealRequest = SourceRevealRequest(range: range)
    }
}
