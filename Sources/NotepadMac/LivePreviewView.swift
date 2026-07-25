import SwiftUI
@preconcurrency import AppKit
@preconcurrency import WebKit

struct LivePreviewView: View {
    @ObservedObject var document: EditorDocument
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: previewIcon)
                Text(settings.text("preview", previewKind))
                    .font(.caption.weight(.medium))
                Spacer()
                Text(settings.text("autoUpdates"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(.bar)

            Divider()

            switch document.languageHint {
            case "html", "htm", "xhtml":
                HTMLPreview(
                    html: document.text,
                    baseURL: document.url?.deletingLastPathComponent(),
                    onInspectSource: document.revealHTMLSource
                )
            case "md", "markdown":
                MarkdownPreview(source: document.text)
            default:
                PlainTextPreview(source: document.text)
            }
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    private var previewKind: String {
        switch document.languageHint {
        case "html", "htm", "xhtml": settings.text("preview.html")
        case "md", "markdown": settings.text("preview.markdown")
        default: settings.text("preview.text")
        }
    }

    private var previewIcon: String {
        switch document.languageHint {
        case "html", "htm", "xhtml": "globe"
        case "md", "markdown": "text.document"
        default: "doc.text.magnifyingglass"
        }
    }
}

private struct MarkdownPreview: View {
    let source: String

    var body: some View {
        ScrollView {
            Text(renderedMarkdown)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
        }
    }

    private var renderedMarkdown: AttributedString {
        (try? AttributedString(
            markdown: source,
            options: .init(interpretedSyntax: .full)
        )) ?? AttributedString(source)
    }
}

private struct PlainTextPreview: View {
    let source: String

    var body: some View {
        ScrollView([.vertical, .horizontal]) {
            Text(source)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
        }
    }
}

private struct HTMLPreview: NSViewRepresentable {
    let html: String
    let baseURL: URL?
    let onInspectSource: (HTMLSourceTarget) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> SourceInspectableWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        let webView = SourceInspectableWebView(
            frame: .zero,
            configuration: configuration
        )
        webView.onInspectSource = onInspectSource
        context.coordinator.schedule(html: html, baseURL: baseURL, in: webView, immediately: true)
        return webView
    }

    func updateNSView(_ webView: SourceInspectableWebView, context: Context) {
        webView.onInspectSource = onInspectSource
        context.coordinator.schedule(html: html, baseURL: baseURL, in: webView)
    }

    @MainActor
    final class Coordinator {
        private var pendingUpdate: Task<Void, Never>?
        private var lastHTML = ""
        private var lastBaseURL: URL?

        func schedule(
            html: String,
            baseURL: URL?,
            in webView: WKWebView,
            immediately: Bool = false
        ) {
            guard html != lastHTML || baseURL != lastBaseURL else { return }
            lastHTML = html
            lastBaseURL = baseURL
            pendingUpdate?.cancel()

            pendingUpdate = Task { [weak webView] in
                if !immediately {
                    try? await Task.sleep(for: .milliseconds(250))
                }
                guard !Task.isCancelled else { return }
                webView?.loadHTMLString(html, baseURL: baseURL)
            }
        }
    }
}

@MainActor
private final class SourceInspectableWebView: WKWebView {
    var onInspectSource: ((HTMLSourceTarget) -> Void)?
    private var contextPoint = NSPoint.zero
    private var expectsContextMenu = false
    nonisolated(unsafe) private var rightClickMonitor: Any?
    private let inspectItemIdentifier = NSUserInterfaceItemIdentifier(
        "MNDPadInspectElementInSource"
    )

    override init(frame: CGRect, configuration: WKWebViewConfiguration) {
        super.init(frame: frame, configuration: configuration)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(menuDidBeginTracking(_:)),
            name: NSMenu.didBeginTrackingNotification,
            object: nil
        )
        rightClickMonitor = NSEvent.addLocalMonitorForEvents(
            matching: .rightMouseDown
        ) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self,
                      event.window === self.window
                else { return }
                let point = self.convert(event.locationInWindow, from: nil)
                guard self.bounds.contains(point) else { return }
                self.contextPoint = point
                self.expectsContextMenu = true
            }
            return event
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        if let rightClickMonitor {
            NSEvent.removeMonitor(rightClickMonitor)
        }
    }

    @objc private func menuDidBeginTracking(_ notification: Notification) {
        guard expectsContextMenu,
              let menu = notification.object as? NSMenu
        else { return }
        expectsContextMenu = false
        guard !menu.items.contains(where: {
            $0.identifier == inspectItemIdentifier
        }) else { return }

        if !menu.items.isEmpty, menu.items.last?.isSeparatorItem == false {
            menu.addItem(.separator())
        }
        let inspectItem = NSMenuItem(
            title: Localization.text("inspectSource"),
            action: #selector(inspectElementInSource(_:)),
            keyEquivalent: ""
        )
        inspectItem.identifier = inspectItemIdentifier
        inspectItem.target = self
        menu.addItem(inspectItem)
    }

    @objc private func inspectElementInSource(_ sender: Any?) {
        let x = contextPoint.x
        let y = isFlipped ? contextPoint.y : bounds.height - contextPoint.y
        let script = """
        (() => {
          const element = document.elementFromPoint(\(x), \(y));
          if (!element || !element.tagName) return null;
          const tagName = element.tagName.toLowerCase();
          const matching = Array.from(document.getElementsByTagName(tagName));
          return {
            tagName,
            identifier: element.id || "",
            occurrence: matching.indexOf(element)
          };
        })()
        """

        evaluateJavaScript(script) { [weak self] result, _ in
            guard let values = result as? [String: Any],
                  let tagName = values["tagName"] as? String,
                  let occurrence = values["occurrence"] as? Int
            else {
                NSSound.beep()
                return
            }
            let identifier = (values["identifier"] as? String).flatMap {
                $0.isEmpty ? nil : $0
            }
            let target = HTMLSourceTarget(
                tagName: tagName,
                identifier: identifier,
                occurrence: occurrence
            )
            Task { @MainActor in
                self?.onInspectSource?(target)
            }
        }
    }
}
