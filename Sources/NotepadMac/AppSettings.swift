import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "تلقائي"
    case light = "فاتح"
    case dark = "داكن"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

@MainActor
final class AppSettings: ObservableObject {
    @AppStorage("appearance") var appearanceRaw = AppAppearance.system.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("wordWrap") var wordWrap = false {
        willSet { objectWillChange.send() }
    }
    @AppStorage("fontSize") var fontSize = 13.0 {
        willSet { objectWillChange.send() }
    }
    @AppStorage("appLanguage") var languageRaw = AppLanguage.system.rawValue {
        willSet { objectWillChange.send() }
    }
    @AppStorage("editorTheme") var editorThemeRaw = EditorTheme.graphite.rawValue {
        willSet { objectWillChange.send() }
    }

    var appearance: AppAppearance {
        get { AppAppearance(rawValue: appearanceRaw) ?? .system }
        set { appearanceRaw = newValue.rawValue }
    }

    var language: AppLanguage {
        get { AppLanguage(rawValue: languageRaw) ?? .system }
        set { languageRaw = newValue.rawValue }
    }

    var editorTheme: EditorTheme {
        get { EditorTheme(rawValue: editorThemeRaw) ?? .graphite }
        set { editorThemeRaw = newValue.rawValue }
    }

    var locale: Locale {
        Locale(identifier: Localization.resolvedLanguageCode)
    }

    var layoutDirection: LayoutDirection {
        Localization.resolvedLanguageCode == "ar" ? .rightToLeft : .leftToRight
    }

    func text(_ key: String, _ arguments: CVarArg...) -> String {
        Localization.formatted(key, arguments: arguments)
    }
}
