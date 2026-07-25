import Foundation

struct SyntaxDefinition: Decodable, Equatable {
    let id: String
    let name: String
    let fileExtensions: [String]
    let source: String?
    let rules: [SyntaxRule]
}

struct SyntaxRule: Decodable, Equatable {
    let pattern: String
    let role: SyntaxColorRole
}

enum SyntaxColorRole: String, Decodable {
    case comment
    case string
    case number
    case keyword
    case type
    case tag
    case property
    case heading
    case constant
}

@MainActor
final class SyntaxCatalog {
    static let shared = SyntaxCatalog()

    private(set) var definitions: [SyntaxDefinition]
    private var definitionsByExtension: [String: SyntaxDefinition] = [:]

    init(data: Data? = nil) {
        let sourceData = data ?? Self.bundledDefinitionsData()
        definitions = (try? JSONDecoder().decode([SyntaxDefinition].self, from: sourceData ?? Data()))
            ?? []

        for definition in definitions {
            for fileExtension in definition.fileExtensions {
                definitionsByExtension[fileExtension.lowercased()] = definition
            }
        }
    }

    func definition(forFileExtension fileExtension: String) -> SyntaxDefinition? {
        definitionsByExtension[fileExtension.lowercased()]
    }

    func languageIdentifier(forFileExtension fileExtension: String) -> String {
        definition(forFileExtension: fileExtension)?.id
            ?? fileExtension.lowercased()
    }

    private static func bundledDefinitionsData() -> Data? {
        let url = Bundle.main.url(
            forResource: "languages",
            withExtension: "json",
            subdirectory: "SyntaxDefinitions"
        ) ?? Bundle.main.url(
            forResource: "languages",
            withExtension: "json"
        ) ?? Bundle.module.url(
            forResource: "languages",
            withExtension: "json",
            subdirectory: "SyntaxDefinitions"
        ) ?? Bundle.module.url(
            forResource: "languages",
            withExtension: "json"
        )
        guard let url else {
            return nil
        }
        return try? Data(contentsOf: url)
    }
}
