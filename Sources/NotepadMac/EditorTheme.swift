import AppKit

enum EditorTheme: String, CaseIterable, Identifiable {
    case system
    case graphite
    case midnight
    case solarized
    case paper

    var id: String { rawValue }

    var localizationKey: String {
        "editorTheme.\(rawValue)"
    }

    func palette(isDark: Bool) -> EditorThemePalette {
        switch self {
        case .system:
            EditorThemePalette(
                background: isDark ? .hex(0x191919) : .hex(0xFFFFFF),
                foreground: isDark ? .hex(0xEBEBEB) : .hex(0x1A1A1A),
                gutterBackground: isDark ? .hex(0x161616) : .hex(0xF5F5F5),
                gutterText: isDark ? .hex(0x8E8E93) : .hex(0x6E6E73),
                separator: isDark ? .hex(0x343434) : .hex(0xD1D1D6),
                selection: isDark ? .hex(0x264F78) : .hex(0xB5D5FF),
                insertionPoint: isDark ? .white : .black,
                comment: .systemGreen,
                string: .systemRed,
                number: .systemOrange,
                keyword: .systemPurple,
                type: .systemBlue,
                tag: .systemPink,
                property: .systemTeal,
                heading: .systemPurple,
                constant: .systemOrange
            )
        case .graphite:
            EditorThemePalette(
                background: .hex(0x2D3945),
                foreground: .hex(0xD8DEE9),
                gutterBackground: .hex(0x34424F),
                gutterText: .hex(0xA7B0BA),
                separator: .hex(0x526170),
                selection: .hex(0x4C6073),
                insertionPoint: .hex(0xFFB454),
                comment: .hex(0x9AA7B4),
                string: .hex(0x8BD49C),
                number: .hex(0xF6C177),
                keyword: .hex(0xDDA0DD),
                type: .hex(0x82AAFF),
                tag: .hex(0xFF667A),
                property: .hex(0x74D3C7),
                heading: .hex(0xDDA0DD),
                constant: .hex(0xFFB86C)
            )
        case .midnight:
            EditorThemePalette(
                background: .hex(0x0F172A),
                foreground: .hex(0xE2E8F0),
                gutterBackground: .hex(0x111C33),
                gutterText: .hex(0x718096),
                separator: .hex(0x26344D),
                selection: .hex(0x29456B),
                insertionPoint: .hex(0xF59E0B),
                comment: .hex(0x6B8E7A),
                string: .hex(0xA7F3D0),
                number: .hex(0xFBBF24),
                keyword: .hex(0xC084FC),
                type: .hex(0x60A5FA),
                tag: .hex(0xFB7185),
                property: .hex(0x2DD4BF),
                heading: .hex(0xE879F9),
                constant: .hex(0xF59E0B)
            )
        case .solarized:
            EditorThemePalette(
                background: .hex(0x002B36),
                foreground: .hex(0x839496),
                gutterBackground: .hex(0x073642),
                gutterText: .hex(0x657B83),
                separator: .hex(0x28505A),
                selection: .hex(0x0B4A5A),
                insertionPoint: .hex(0xB58900),
                comment: .hex(0x586E75),
                string: .hex(0x2AA198),
                number: .hex(0xD33682),
                keyword: .hex(0x859900),
                type: .hex(0x268BD2),
                tag: .hex(0xDC322F),
                property: .hex(0xB58900),
                heading: .hex(0x6C71C4),
                constant: .hex(0xCB4B16)
            )
        case .paper:
            EditorThemePalette(
                background: .hex(0xFAF8F2),
                foreground: .hex(0x2E3440),
                gutterBackground: .hex(0xF0EDE5),
                gutterText: .hex(0x7A7F87),
                separator: .hex(0xD8D3C8),
                selection: .hex(0xC9DDF4),
                insertionPoint: .hex(0xB45309),
                comment: .hex(0x6A8759),
                string: .hex(0xA31515),
                number: .hex(0xB45309),
                keyword: .hex(0x7C3AED),
                type: .hex(0x1D4ED8),
                tag: .hex(0xC0263D),
                property: .hex(0x0F766E),
                heading: .hex(0x6D28D9),
                constant: .hex(0xC2410C)
            )
        }
    }
}

struct EditorThemePalette {
    let background: NSColor
    let foreground: NSColor
    let gutterBackground: NSColor
    let gutterText: NSColor
    let separator: NSColor
    let selection: NSColor
    let insertionPoint: NSColor
    let comment: NSColor
    let string: NSColor
    let number: NSColor
    let keyword: NSColor
    let type: NSColor
    let tag: NSColor
    let property: NSColor
    let heading: NSColor
    let constant: NSColor

    func color(for role: SyntaxColorRole) -> NSColor {
        switch role {
        case .comment: comment
        case .string: string
        case .number: number
        case .keyword: keyword
        case .type: type
        case .tag: tag
        case .property: property
        case .heading: heading
        case .constant: constant
        }
    }
}

private extension NSColor {
    static func hex(_ value: UInt32) -> NSColor {
        NSColor(
            srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }
}
