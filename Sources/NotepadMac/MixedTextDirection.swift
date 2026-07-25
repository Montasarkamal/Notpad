import AppKit
import Foundation

enum MixedTextDirection {
    static func baseDirection(in text: String) -> NSWritingDirection {
        for scalar in text.unicodeScalars {
            if isRightToLeft(scalar.value) {
                return .rightToLeft
            }
            if scalar.properties.isAlphabetic {
                return .leftToRight
            }
        }
        return .natural
    }

    static func apply(
        to storage: NSTextStorage,
        source: NSString,
        range: NSRange
    ) {
        let validRange = NSIntersectionRange(
            range,
            NSRange(location: 0, length: source.length)
        )
        guard validRange.length > 0 else { return }

        let paragraphsRange = source.paragraphRange(for: validRange)
        var location = paragraphsRange.location
        let upperBound = NSMaxRange(paragraphsRange)

        while location < upperBound {
            let paragraphRange = source.paragraphRange(
                for: NSRange(location: location, length: 0)
            )
            let paragraph = source.substring(with: paragraphRange)
            storage.setBaseWritingDirection(
                baseDirection(in: paragraph),
                range: paragraphRange
            )

            let nextLocation = NSMaxRange(paragraphRange)
            guard nextLocation > location else { break }
            location = nextLocation
        }
    }

    static var naturalParagraphStyle: NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.alignment = .natural
        style.baseWritingDirection = .natural
        return style
    }

    private static func isRightToLeft(_ value: UInt32) -> Bool {
        switch value {
        case 0x0590...0x05FF, // Hebrew
             0x0600...0x06FF, // Arabic
             0x0700...0x074F, // Syriac
             0x0750...0x077F, // Arabic Supplement
             0x0780...0x07BF, // Thaana
             0x07C0...0x07FF, // NKo
             0x08A0...0x08FF, // Arabic Extended-A
             0xFB1D...0xFDFF, // Presentation Forms
             0xFE70...0xFEFF: // Arabic Presentation Forms-B
            true
        default:
            false
        }
    }
}
