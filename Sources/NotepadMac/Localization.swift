import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case arabic = "ar"
    case english = "en"
    case portuguese = "pt"

    var id: String { rawValue }
}

enum Localization {
    private static let values: [String: [String: String]] = [
        "ar": [
            "language.system": "لغة النظام", "language.ar": "العربية",
            "language.en": "الإنجليزية", "language.pt": "البرتغالية",
            "appearance.system": "تلقائي", "appearance.light": "فاتح",
            "appearance.dark": "داكن", "untitled": "بدون عنوان",
            "editorTheme": "ألوان المحرر",
            "editorTheme.system": "ألوان النظام",
            "editorTheme.graphite": "جرافيت",
            "editorTheme.midnight": "منتصف الليل",
            "editorTheme.solarized": "سولارايزد",
            "editorTheme.paper": "ورقي",
            "loading": "جارٍ فتح الملف…", "noFile": "لا يوجد ملف مفتوح",
            "newFile": "ملف جديد", "open": "فتح…", "save": "حفظ",
            "saveAs": "حفظ باسم…", "closeTab": "إغلاق التبويب",
            "find": "بحث…", "findReplace": "بحث واستبدال…",
            "findNext": "بحث عن التالي", "searchPlaceholder": "بحث",
            "replacePlaceholder": "استبدال بـ", "next": "التالي",
            "replace": "استبدال", "replaceAll": "استبدال الكل",
            "view": "عرض", "livePreview": "المعاينة الحيّة",
            "wordWrap": "التفاف الأسطر", "zoomIn": "تكبير الخط",
            "syntax.language": "لغة الكود", "syntax.automatic": "اكتشاف تلقائي",
            "syntax.plain": "نص عادي", "foldCurrent": "طيّ الكتلة الحالية",
            "foldAll": "طيّ جميع الكتل", "unfoldAll": "فتح جميع الكتل",
            "zoomOut": "تصغير الخط", "defaultSize": "الحجم الافتراضي",
            "preview": "معاينة %@", "preview.html": "HTML",
            "preview.markdown": "Markdown", "preview.text": "النص",
            "autoUpdates": "تُحدّث تلقائيًا", "showPreview": "إظهار المعاينة ⇧⌘P",
            "inspectSource": "فحص العنصر في الكود",
            "about": "حول %@…", "developer": "المطوّر: %@",
            "appDescription": "محرّر نصوص وأكواد أصلي لنظام macOS",
            "version": "الإصدار %@", "saveChanges": "هل تريد حفظ التغييرات؟",
            "cancel": "إلغاء", "dontSave": "عدم الحفظ"
        ],
        "en": [
            "language.system": "System Language", "language.ar": "Arabic",
            "language.en": "English", "language.pt": "Portuguese",
            "appearance.system": "Automatic", "appearance.light": "Light",
            "appearance.dark": "Dark", "untitled": "Untitled",
            "editorTheme": "Editor Colors",
            "editorTheme.system": "System Colors",
            "editorTheme.graphite": "Graphite",
            "editorTheme.midnight": "Midnight",
            "editorTheme.solarized": "Solarized",
            "editorTheme.paper": "Paper",
            "loading": "Opening file…", "noFile": "No file is open",
            "newFile": "New File", "open": "Open…", "save": "Save",
            "saveAs": "Save As…", "closeTab": "Close Tab",
            "find": "Find…", "findReplace": "Find and Replace…",
            "findNext": "Find Next", "searchPlaceholder": "Find",
            "replacePlaceholder": "Replace with", "next": "Next",
            "replace": "Replace", "replaceAll": "Replace All",
            "view": "View", "livePreview": "Live Preview",
            "wordWrap": "Word Wrap", "zoomIn": "Increase Font Size",
            "syntax.language": "Code Language", "syntax.automatic": "Auto Detect",
            "syntax.plain": "Plain Text", "foldCurrent": "Fold Current Block",
            "foldAll": "Fold All Blocks", "unfoldAll": "Unfold All Blocks",
            "zoomOut": "Decrease Font Size", "defaultSize": "Default Size",
            "preview": "%@ Preview", "preview.html": "HTML",
            "preview.markdown": "Markdown", "preview.text": "Text",
            "autoUpdates": "Updates automatically", "showPreview": "Show Preview ⇧⌘P",
            "inspectSource": "Inspect Element in Source",
            "about": "About %@…", "developer": "Developer: %@",
            "appDescription": "A native text and code editor for macOS",
            "version": "Version %@", "saveChanges": "Do you want to save your changes?",
            "cancel": "Cancel", "dontSave": "Don’t Save"
        ],
        "pt": [
            "language.system": "Idioma do sistema", "language.ar": "Árabe",
            "language.en": "Inglês", "language.pt": "Português",
            "appearance.system": "Automático", "appearance.light": "Claro",
            "appearance.dark": "Escuro", "untitled": "Sem título",
            "editorTheme": "Cores do editor",
            "editorTheme.system": "Cores do sistema",
            "editorTheme.graphite": "Grafite",
            "editorTheme.midnight": "Meia-noite",
            "editorTheme.solarized": "Solarized",
            "editorTheme.paper": "Papel",
            "loading": "Abrindo arquivo…", "noFile": "Nenhum arquivo aberto",
            "newFile": "Novo arquivo", "open": "Abrir…", "save": "Salvar",
            "saveAs": "Salvar como…", "closeTab": "Fechar aba",
            "find": "Localizar…", "findReplace": "Localizar e substituir…",
            "findNext": "Localizar próximo", "searchPlaceholder": "Localizar",
            "replacePlaceholder": "Substituir por", "next": "Próximo",
            "replace": "Substituir", "replaceAll": "Substituir tudo",
            "view": "Visualizar", "livePreview": "Pré-visualização ao vivo",
            "wordWrap": "Quebra de linha", "zoomIn": "Aumentar fonte",
            "syntax.language": "Linguagem do código", "syntax.automatic": "Detectar automaticamente",
            "syntax.plain": "Texto simples", "foldCurrent": "Recolher bloco atual",
            "foldAll": "Recolher todos os blocos", "unfoldAll": "Expandir todos os blocos",
            "zoomOut": "Diminuir fonte", "defaultSize": "Tamanho padrão",
            "preview": "Pré-visualização de %@", "preview.html": "HTML",
            "preview.markdown": "Markdown", "preview.text": "texto",
            "autoUpdates": "Atualiza automaticamente", "showPreview": "Mostrar prévia ⇧⌘P",
            "inspectSource": "Inspecionar Elemento no Código",
            "about": "Sobre %@…", "developer": "Desenvolvedor: %@",
            "appDescription": "Um editor nativo de texto e código para macOS",
            "version": "Versão %@", "saveChanges": "Deseja salvar as alterações?",
            "cancel": "Cancelar", "dontSave": "Não salvar"
        ]
    ]

    static var resolvedLanguageCode: String {
        let saved = UserDefaults.standard.string(forKey: "appLanguage") ?? AppLanguage.system.rawValue
        if saved != AppLanguage.system.rawValue { return saved }
        let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
        if preferred.hasPrefix("ar") { return "ar" }
        if preferred.hasPrefix("pt") { return "pt" }
        return "en"
    }

    static func text(_ key: String, _ arguments: CVarArg...) -> String {
        formatted(key, arguments: arguments)
    }

    static func formatted(_ key: String, arguments: [CVarArg]) -> String {
        let value = values[resolvedLanguageCode]?[key]
            ?? values["en"]?[key]
            ?? key
        guard !arguments.isEmpty else { return value }
        return String(format: value, locale: Locale.current, arguments: arguments)
    }
}
