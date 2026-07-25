import SwiftUI

@main
struct MNDPadMacApp: App {
    @StateObject private var appState = EditorAppState()
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(settings)
                .onOpenURL { url in
                    guard url.isFileURL else { return }
                    appState.open(url)
                    if ["html", "htm", "xhtml"].contains(url.pathExtension.lowercased()) {
                        appState.showsPreview = true
                    }
                }
        }
        .windowStyle(.titleBar)
        .commands {
            NotepadCommands(appState: appState, settings: settings)
        }
    }
}

struct NotepadCommands: Commands {
    @ObservedObject var appState: EditorAppState
    @ObservedObject var settings: AppSettings

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button(settings.text("about", AppMetadata.name)) {
                AppMetadata.showAboutPanel()
            }
        }

        CommandGroup(replacing: .newItem) {
            Button(settings.text("newFile"), action: appState.newDocument)
                .keyboardShortcut("n")
            Button(settings.text("open"), action: appState.chooseAndOpenFiles)
                .keyboardShortcut("o")
            Divider()
            Button(settings.text("save"), action: { appState.saveSelected() })
                .keyboardShortcut("s")
            Button(settings.text("saveAs"), action: { appState.saveSelected(saveAs: true) })
                .keyboardShortcut("s", modifiers: [.command, .shift])
            Divider()
            Button(settings.text("closeTab"), action: appState.closeSelected)
                .keyboardShortcut("w")
        }

        CommandGroup(after: .textEditing) {
            Divider()
            Button(settings.text("find"), action: { appState.showFind() })
                .keyboardShortcut("f")
            Button(settings.text("findReplace"), action: { appState.showFind(replace: true) })
                .keyboardShortcut("f", modifiers: [.command, .option])
            Button(settings.text("findNext"), action: appState.findNext)
                .keyboardShortcut("g")
        }

        CommandMenu(settings.text("view")) {
            Toggle(
                settings.text("livePreview"),
                isOn: Binding(
                    get: { appState.showsPreview },
                    set: { appState.showsPreview = $0 }
                )
            )
            .keyboardShortcut("p", modifiers: [.command, .shift])
            Divider()
            Toggle(settings.text("wordWrap"), isOn: $settings.wordWrap)
                .keyboardShortcut("w", modifiers: [.command, .option])
            Divider()
            Button(settings.text("foldCurrent"), action: appState.foldCurrentBlock)
                .keyboardShortcut("[", modifiers: [.command, .option])
            Button(settings.text("foldAll"), action: appState.foldAllBlocks)
            Button(settings.text("unfoldAll"), action: appState.unfoldAllBlocks)
                .keyboardShortcut("]", modifiers: [.command, .option])
            Divider()
            Picker(
                settings.text("editorTheme"),
                selection: Binding(
                    get: { settings.editorTheme },
                    set: { settings.editorTheme = $0 }
                )
            ) {
                ForEach(EditorTheme.allCases) { theme in
                    Text(settings.text(theme.localizationKey)).tag(theme)
                }
            }
            Divider()
            Button(settings.text("zoomIn")) {
                settings.fontSize = min(40, settings.fontSize + 1)
            }
            .keyboardShortcut("+")
            Button(settings.text("zoomOut")) {
                settings.fontSize = max(8, settings.fontSize - 1)
            }
            .keyboardShortcut("-")
            Button(settings.text("defaultSize")) {
                settings.fontSize = 13
            }
            .keyboardShortcut("0")
        }
    }
}
