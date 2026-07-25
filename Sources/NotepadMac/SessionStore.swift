import Foundation

struct SessionDocument: Codable {
    let id: UUID
    let url: URL?
    let recoveryText: String?
    let encoding: TextEncoding
    let lineEnding: LineEnding
    let wasDirty: Bool
    let languageOverride: String?
}

struct EditorSession: Codable {
    let documents: [SessionDocument]
    let selectedDocumentID: UUID?
}

actor SessionStore {
    static let shared = SessionStore()

    private var sessionURL: URL {
        let base = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first!
        return base
            .appendingPathComponent("MNDPad Mac", isDirectory: true)
            .appendingPathComponent("session.json")
    }

    func save(_ session: EditorSession) throws {
        let url = sessionURL
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let data = try JSONEncoder().encode(session)
        try data.write(to: url, options: .atomic)
    }

    func load() throws -> EditorSession? {
        guard FileManager.default.fileExists(atPath: sessionURL.path) else {
            return nil
        }
        return try JSONDecoder().decode(
            EditorSession.self,
            from: Data(contentsOf: sessionURL)
        )
    }
}
