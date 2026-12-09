import Foundation

struct CtexCompletionItem: Codable, Hashable, Sendable, Identifiable {
    let label: String
    let kind: String
    let detail: String
    let insertText: String
    let selectionOffset: Int
    let selectionLength: Int

    var id: String { "\(kind):\(label):\(insertText)" }
}

struct CtexCompletionResult: Codable, Hashable, Sendable {
    let from: Int
    let to: Int
    let items: [CtexCompletionItem]

    var replacementRange: NSRange {
        NSRange(location: max(0, from), length: max(0, to - from))
    }
}

struct CtexHoverInfo: Codable, Hashable, Sendable {
    let from: Int
    let to: Int
    let kind: String
    let syntax: String
    let body: String

    var tokenRange: NSRange {
        NSRange(location: max(0, from), length: max(0, to - from))
    }
}
