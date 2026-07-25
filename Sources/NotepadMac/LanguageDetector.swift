import Foundation

enum LanguageDetector {
    static func fileExtensionHint(for text: String) -> String {
        let sample = String(text.prefix(16_384))
        let trimmed = sample.trimmingCharacters(in: .whitespacesAndNewlines)
        let lowercase = trimmed.lowercased()

        if lowercase.hasPrefix("<!doctype html")
            || lowercase.hasPrefix("<html")
            || lowercase.contains("<head")
            || lowercase.contains("<body") {
            return "html"
        }

        if lowercase.hasPrefix("<?xml") {
            return "html"
        }

        if sample.contains("import SwiftUI")
            || sample.range(
                of: #"(?m)^\s*(?:actor|class|enum|extension|func|protocol|struct)\s+[A-Za-z_]"#,
                options: .regularExpression
            ) != nil {
            return "swift"
        }

        if lowercase.hasPrefix("#!")
            && lowercase.prefix(200).contains("python") {
            return "py"
        }

        if sample.range(
            of: #"(?m)^\s*(?:def|class|from|import)\s+[A-Za-z_]"#,
            options: .regularExpression
        ) != nil {
            return "py"
        }

        if sample.range(
            of: #"\b(?:const|let|var|function|async|await)\b|=>"#,
            options: .regularExpression
        ) != nil {
            return "js"
        }

        if sample.range(
            of: #"(?m)^\s*(?:[#.][A-Za-z_-][A-Za-z0-9_-]*|[A-Za-z][A-Za-z0-9_-]*)\s*\{[\s\S]*\b[A-Za-z-]+\s*:"#,
            options: .regularExpression
        ) != nil {
            return "css"
        }

        if (lowercase.hasPrefix("{") || lowercase.hasPrefix("["))
            && (try? JSONSerialization.jsonObject(with: Data(trimmed.utf8))) != nil {
            return "json"
        }

        if sample.range(
            of: #"(?m)^#{1,6}\s+\S|^\s*(?:[-*+] |\d+\. )\S"#,
            options: .regularExpression
        ) != nil {
            return "md"
        }

        return ""
    }
}
