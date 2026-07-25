import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: EditorAppState
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            Divider()

            if let document = appState.selectedDocument {
                ZStack {
                    HSplitView {
                        CodeEditorView(
                            document: document,
                            appState: appState,
                            settings: settings
                        )
                        .frame(minWidth: 320)

                        if appState.showsPreview {
                            LivePreviewView(document: document)
                                .frame(minWidth: 300, idealWidth: 440)
                        }
                    }
                    if document.isLoading {
                        ProgressView(settings.text("loading"))
                            .padding()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            } else {
                ContentUnavailableView(settings.text("noFile"), systemImage: "doc")
            }

            if appState.showsFindBar {
                Divider()
                FindReplaceBar()
            }

            Divider()
            statusBar
        }
        .frame(minWidth: 720, minHeight: 480)
        .preferredColorScheme(settings.appearance.colorScheme)
        .environment(\.locale, settings.locale)
        .environment(\.layoutDirection, settings.layoutDirection)
        .task {
            await appState.start()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                if !Task.isCancelled {
                    await appState.autosaveAndPersist()
                }
            }
        }
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(appState.documents) { document in
                        Button {
                            appState.selectedDocumentID = document.id
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: document.isDirty ? "circle.fill" : "doc")
                                    .font(.system(size: document.isDirty ? 6 : 11))
                                Text(document.displayName)
                                    .lineLimit(1)
                                if appState.selectedDocumentID == document.id {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 9, weight: .bold))
                                        .onTapGesture { appState.closeSelected() }
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                appState.selectedDocumentID == document.id
                                    ? Color.accentColor.opacity(0.14)
                                    : Color.clear,
                                in: RoundedRectangle(cornerRadius: 6)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
            }

            Button(action: appState.togglePreview) {
                Image(systemName: appState.showsPreview ? "eye.fill" : "eye")
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .help(settings.text("showPreview"))

            Button(action: appState.newDocument) {
                Image(systemName: "plus")
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .help("\(settings.text("newFile")) ⌘N")
            .padding(.trailing, 6)
        }
        .background(.bar)
    }

    private var statusBar: some View {
        HStack(spacing: 14) {
            if let document = appState.selectedDocument {
                Text(document.encoding.rawValue)
                Text(document.lineEnding.rawValue)
                Text(byteCount(document.estimatedByteCount))
                Spacer()
                Picker("", selection: Binding(
                    get: { document.languageOverride ?? "__automatic__" },
                    set: { value in
                        document.languageOverride = value == "__automatic__" ? nil : value
                        Task { await appState.persistSession() }
                    }
                )) {
                    Text(settings.text("syntax.automatic")).tag("__automatic__")
                    Text(settings.text("syntax.plain")).tag("__plain__")
                    ForEach(SyntaxCatalog.shared.definitions, id: \.id) { definition in
                        if let fileExtension = definition.fileExtensions.first {
                            Text(definition.name).tag(fileExtension)
                        }
                    }
                }
                .labelsHidden()
                .help(settings.text("syntax.language"))
                .frame(width: 125)

                Picker("", selection: Binding(
                    get: { settings.editorTheme },
                    set: { settings.editorTheme = $0 }
                )) {
                    ForEach(EditorTheme.allCases) { theme in
                        Text(settings.text(theme.localizationKey)).tag(theme)
                    }
                }
                .labelsHidden()
                .help(settings.text("editorTheme"))
                .frame(width: 115)

                Picker("", selection: Binding(
                    get: { settings.appearance },
                    set: { settings.appearance = $0 }
                )) {
                    Text(settings.text("appearance.system")).tag(AppAppearance.system)
                    Text(settings.text("appearance.light")).tag(AppAppearance.light)
                    Text(settings.text("appearance.dark")).tag(AppAppearance.dark)
                }
                .labelsHidden()
                .frame(width: 95)

                Picker("", selection: Binding(
                    get: { settings.language },
                    set: { settings.language = $0 }
                )) {
                    Text(settings.text("language.system")).tag(AppLanguage.system)
                    Text(settings.text("language.ar")).tag(AppLanguage.arabic)
                    Text(settings.text("language.en")).tag(AppLanguage.english)
                    Text(settings.text("language.pt")).tag(AppLanguage.portuguese)
                }
                .labelsHidden()
                .frame(width: 130)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(.bar)
    }

    private func byteCount(_ count: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .file)
    }
}

private struct FindReplaceBar: View {
    @EnvironmentObject private var appState: EditorAppState
    @EnvironmentObject private var settings: AppSettings
    @FocusState private var focusesSearch: Bool

    var body: some View {
        HStack(spacing: 8) {
            TextField(settings.text("searchPlaceholder"), text: $appState.findText)
                .textFieldStyle(.roundedBorder)
                .focused($focusesSearch)
                .onSubmit(appState.findNext)
                .frame(minWidth: 160)

            if appState.showsReplace {
                TextField(settings.text("replacePlaceholder"), text: $appState.replacementText)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 160)
            }

            Button(settings.text("next"), action: appState.findNext)
            if appState.showsReplace {
                Button(settings.text("replace"), action: appState.replaceNext)
                Button(settings.text("replaceAll"), action: appState.replaceAll)
            }
            Spacer()
            Button {
                appState.showsFindBar = false
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.escape, modifiers: [])
        }
        .padding(8)
        .background(.bar)
        .onAppear { focusesSearch = true }
    }
}
