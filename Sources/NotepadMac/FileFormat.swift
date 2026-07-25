import Foundation

enum TextEncoding: String, Codable, CaseIterable, Identifiable {
    case utf8 = "UTF-8"
    case utf16LittleEndian = "UTF-16 LE"
    case utf16BigEndian = "UTF-16 BE"
    case isoLatin1 = "ISO Latin 1"
    case macOSRoman = "Mac OS Roman"

    var id: String { rawValue }

    var foundationEncoding: String.Encoding {
        switch self {
        case .utf8: .utf8
        case .utf16LittleEndian: .utf16LittleEndian
        case .utf16BigEndian: .utf16BigEndian
        case .isoLatin1: .isoLatin1
        case .macOSRoman: .macOSRoman
        }
    }
}

enum LineEnding: String, Codable, CaseIterable, Identifiable {
    case lf = "LF"
    case crlf = "CRLF"
    case cr = "CR"

    var id: String { rawValue }

    var sequence: String {
        switch self {
        case .lf: "\n"
        case .crlf: "\r\n"
        case .cr: "\r"
        }
    }
}

struct DecodedText {
    let text: String
    let encoding: TextEncoding
    let lineEnding: LineEnding
}

enum TextFileCodec {
    static func decode(_ data: Data) throws -> DecodedText {
        let encoding: TextEncoding
        let payload: Data

        if data.starts(with: [0xEF, 0xBB, 0xBF]) {
            encoding = .utf8
            payload = data.dropFirst(3)
        } else if data.starts(with: [0xFF, 0xFE]) {
            encoding = .utf16LittleEndian
            payload = data.dropFirst(2)
        } else if data.starts(with: [0xFE, 0xFF]) {
            encoding = .utf16BigEndian
            payload = data.dropFirst(2)
        } else if String(data: data, encoding: .utf8) != nil {
            encoding = .utf8
            payload = data
        } else if String(data: data, encoding: .isoLatin1) != nil {
            encoding = .isoLatin1
            payload = data
        } else {
            encoding = .macOSRoman
            payload = data
        }

        guard let rawText = String(data: payload, encoding: encoding.foundationEncoding) else {
            throw CocoaError(.fileReadInapplicableStringEncoding)
        }

        let lineEnding = detectLineEnding(in: rawText)
        return DecodedText(
            text: normalizeLineEndings(rawText),
            encoding: encoding,
            lineEnding: lineEnding
        )
    }

    static func encode(
        _ text: String,
        encoding: TextEncoding,
        lineEnding: LineEnding
    ) throws -> Data {
        let externalText = text.replacingOccurrences(of: "\n", with: lineEnding.sequence)
        guard let data = externalText.data(
            using: encoding.foundationEncoding,
            allowLossyConversion: false
        ) else {
            throw CocoaError(.fileWriteInapplicableStringEncoding)
        }
        return data
    }

    static func detectLineEnding(in text: String) -> LineEnding {
        var crlf = 0
        var lf = 0
        var cr = 0
        let scalars = Array(text.unicodeScalars)
        var index = 0

        while index < scalars.count {
            if scalars[index] == "\r" {
                if index + 1 < scalars.count, scalars[index + 1] == "\n" {
                    crlf += 1
                    index += 2
                } else {
                    cr += 1
                    index += 1
                }
            } else if scalars[index] == "\n" {
                lf += 1
                index += 1
            } else {
                index += 1
            }
        }

        if crlf >= lf, crlf >= cr, crlf > 0 { return .crlf }
        if cr > lf, cr > 0 { return .cr }
        return .lf
    }

    static func normalizeLineEndings(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
    }
}
