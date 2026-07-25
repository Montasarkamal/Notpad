import Foundation

enum LineChangeKind: Sendable, Equatable {
    case added
    case modified
}

struct LineDiffResult: Sendable, Equatable {
    var changes: [Int: LineChangeKind]
    var deletionsBefore: Set<Int>

    static let empty = LineDiffResult(changes: [:], deletionsBefore: [])
}

enum LineDiffCalculator {
    static func calculate(baseline: String, current: String) -> LineDiffResult {
        guard baseline != current else { return .empty }

        let oldLines = baseline.components(separatedBy: "\n")
        let newLines = current.components(separatedBy: "\n")
        let difference = newLines.difference(from: oldLines)
        var insertions = Set<Int>()
        var removals = Set<Int>()

        for change in difference {
            switch change {
            case let .insert(offset, _, _):
                insertions.insert(offset)
            case let .remove(offset, _, _):
                removals.insert(offset)
            }
        }

        var result = LineDiffResult.empty
        let modifiedOffsets = insertions.intersection(removals)
        for offset in modifiedOffsets where offset < newLines.count {
            result.changes[offset] = .modified
        }

        for offset in insertions.subtracting(modifiedOffsets) where offset < newLines.count {
            result.changes[offset] = .added
        }

        for offset in removals.subtracting(modifiedOffsets) {
            result.deletionsBefore.insert(min(max(0, offset), max(0, newLines.count - 1)))
        }
        return result
    }
}
