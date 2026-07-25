import AppKit

enum AppMetadata {
    static let name = "MNDPad Mac"
    static let version = "1.6.0"
    static let developer = "Montasar Kamal"
    static let copyright = "© 2026 Montasar Kamal. All rights reserved."

    @MainActor
    static func showAboutPanel() {
        let credits = NSAttributedString(
            string: """
            \(Localization.text("developer", developer))
            \(Localization.text("appDescription"))
            \(copyright)
            """,
            attributes: [
                .font: NSFont.systemFont(ofSize: 12),
                .foregroundColor: NSColor.labelColor
            ]
        )
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: name,
            .applicationVersion: version,
            .version: Localization.text("version", version),
            .credits: credits
        ])
    }
}
