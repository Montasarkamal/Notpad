import AppKit
import Foundation

@MainActor
final class EditorAppState: ObservableObject {
    @Published var documents: [EditorDocument] = []
    @Published var selectedDocumentID: UUID?
    @Published var showsFindBar = false
    @Published var showsReplace = false
    @Published var findText = ""
    @Published var replacementText = ""
    @Published var findGeneration = 0
    @Published var replaceGeneration = 0
    @Published var replaceAllGeneration = 0
    @Published var statusMessage: String?
    @Published var showsPreview = false
    @Published var foldCurrentGeneration = 0
    @Published var foldAllGeneration = 0
    @Published var unfoldAllGeneration = 0
    private var didStart = false

    var selectedDocument: EditorDocument? {
        documents.first { $0.id == selectedDocumentID }
    }

    func start() async {
        guard !didStart else { return }
        didStart = true
        await restoreSession()
        if documents.isEmpty {
            newDocument()
        }
    }

    func newDocument() {
        let document = EditorDocument()
        documents.append(document)
        selectedDocumentID = document.id
    }

    func chooseAndOpenFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            open(url)
        }
    }

    func open(_ url: URL) {
        if let existing = documents.first(where: { $0.url == url }) {
            selectedDocumentID = existing.id
            return
        }

        let document = EditorDocument(url: url)
        document.isLoading = true
        documents.append(document)
        selectedDocumentID = document.id

        Task {
            do {
                let decoded = try await Task.detached(priority: .userInitiated) {
                    try TextFileCodec.decode(Data(contentsOf: url, options: .mappedIfSafe))
                }.value
                document.text = decoded.text
                document.encoding = decoded.encoding
                document.lineEnding = decoded.lineEnding
                document.markSaved()
                document.isLoading = false
                if ["html", "htm", "xhtml"].contains(url.pathExtension.lowercased()) {
                    showsPreview = true
                }
                statusMessage = "تم فتح \(url.lastPathComponent)"
            } catch {
                document.isLoading = false
                document.errorMessage = error.localizedDescription
                statusMessage = "تعذّر فتح الملف"
            }
        }
    }

    func saveSelected(saveAs: Bool = false) {
        guard let document = selectedDocument else { return }
        Task { await save(document, saveAs: saveAs) }
    }

    func save(_ document: EditorDocument, saveAs: Bool = false) async {
        var targetURL = document.url
        if saveAs || targetURL == nil {
            let panel = NSSavePanel()
            panel.nameFieldStringValue = document.url?.lastPathComponent ?? "Untitled.txt"
            guard panel.runModal() == .OK else { return }
            targetURL = panel.url
        }
        guard let targetURL else { return }

        let text = document.text
        let encoding = document.encoding
        let lineEnding = document.lineEnding

        do {
            try await Task.detached(priority: .userInitiated) {
                let data = try TextFileCodec.encode(
                    text,
                    encoding: encoding,
                    lineEnding: lineEnding
                )
                try data.write(to: targetURL, options: .atomic)
            }.value
            document.url = targetURL
            document.markSaved()
            statusMessage = "تم حفظ \(targetURL.lastPathComponent)"
            await persistSession()
        } catch {
            document.errorMessage = error.localizedDescription
            statusMessage = "تعذّر حفظ الملف"
        }
    }

    func closeSelected() {
        guard let document = selectedDocument,
              let index = documents.firstIndex(where: { $0.id == document.id })
        else { return }

        if document.isDirty {
            let alert = NSAlert()
            alert.messageText = Localization.text("saveChanges")
            alert.informativeText = document.displayName
            alert.addButton(withTitle: Localization.text("save"))
            alert.addButton(withTitle: Localization.text("cancel"))
            alert.addButton(withTitle: Localization.text("dontSave"))
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                Task {
                    await save(document)
                    if !document.isDirty { removeDocument(at: index) }
                }
                return
            }
            if response == .alertSecondButtonReturn { return }
        }
        removeDocument(at: index)
    }

    func showFind(replace: Bool = false) {
        showsFindBar = true
        showsReplace = replace
    }

    func togglePreview() {
        showsPreview.toggle()
    }

    func findNext() {
        guard !findText.isEmpty else { return }
        findGeneration += 1
    }

    func replaceNext() {
        guard !findText.isEmpty else { return }
        replaceGeneration += 1
    }

    func replaceAll() {
        guard !findText.isEmpty else { return }
        replaceAllGeneration += 1
    }

    func autosaveAndPersist() async {
        for document in documents where document.isDirty && document.url != nil {
            await save(document)
        }
        await persistSession()
    }

    func persistSession() async {
        let snapshot = EditorSession(
            documents: documents.map {
                SessionDocument(
                    id: $0.id,
                    url: $0.url,
                    recoveryText: $0.isDirty ? $0.text : nil,
                    encoding: $0.encoding,
                    lineEnding: $0.lineEnding,
                    wasDirty: $0.isDirty,
                    languageOverride: $0.languageOverride
                )
            },
            selectedDocumentID: selectedDocumentID
        )
        do {
            try await SessionStore.shared.save(snapshot)
        } catch {
            statusMessage = "تعذّر حفظ الجلسة"
        }
    }

    private func restoreSession() async {
        do {
            guard let session = try await SessionStore.shared.load() else { return }
            for item in session.documents {
                if let recoveryText = item.recoveryText {
                    var baseline = ""
                    if let url = item.url,
                       FileManager.default.fileExists(atPath: url.path),
                       let decoded = try? await Task.detached(priority: .utility, operation: {
                           try TextFileCodec.decode(
                               Data(contentsOf: url, options: .mappedIfSafe)
                           )
                       }).value {
                        baseline = decoded.text
                    }
                    documents.append(EditorDocument(
                        id: item.id,
                        text: recoveryText,
                        url: item.url,
                        encoding: item.encoding,
                        lineEnding: item.lineEnding,
                        isDirty: item.wasDirty,
                        languageOverride: item.languageOverride,
                        savedText: baseline
                    ))
                } else if let url = item.url,
                          FileManager.default.fileExists(atPath: url.path) {
                    let decoded = try await Task.detached(priority: .userInitiated) {
                        try TextFileCodec.decode(
                            Data(contentsOf: url, options: .mappedIfSafe)
                        )
                    }.value
                    documents.append(EditorDocument(
                        id: item.id,
                        text: decoded.text,
                        url: url,
                        encoding: decoded.encoding,
                        lineEnding: decoded.lineEnding,
                        languageOverride: item.languageOverride
                    ))
                }
            }
            selectedDocumentID = documents.contains(where: {
                $0.id == session.selectedDocumentID
            }) ? session.selectedDocumentID : documents.first?.id
        } catch {
            statusMessage = "تعذّرت استعادة الجلسة السابقة"
        }
    }

    private func removeDocument(at index: Int) {
        documents.remove(at: index)
        selectedDocumentID = documents.indices.contains(index)
            ? documents[index].id
            : documents.last?.id
        if documents.isEmpty { newDocument() }
        Task { await persistSession() }
    }

    func foldCurrentBlock() {
        foldCurrentGeneration += 1
    }

    func foldAllBlocks() {
        foldAllGeneration += 1
    }

    func unfoldAllBlocks() {
        unfoldAllGeneration += 1
    }
}
