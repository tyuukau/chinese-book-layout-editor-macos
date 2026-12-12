import AppKit
import Foundation

@MainActor
final class SyntaxController {
    private let textStorage: NSTextStorage
    private let parser: RegexHighlightParser
    private let isEnabledProvider: () -> Bool
    private var parseTask: Task<Void, Never>?

    var theme: Theme? {
        didSet {
            guard let theme else { return }
            for layoutManager in textStorage.layoutManagers {
                layoutManager.invalidateHighlight(theme: theme)
            }
        }
    }

    init(
        textStorage: NSTextStorage,
        parser: RegexHighlightParser = CtexSyntax.parser,
        theme: Theme? = nil,
        isEnabledProvider: @escaping () -> Bool = { true }
    ) {
        self.textStorage = textStorage
        self.parser = parser
        self.theme = theme
        self.isEnabledProvider = isEnabledProvider
    }

    deinit {
        parseTask?.cancel()
    }

    func highlightAll() {
        parseTask?.cancel()
        let content = textStorage.string
        let fullRange = NSRange(location: 0, length: (content as NSString).length)
        guard fullRange.length > 0 else { return }

        guard isEnabledProvider() else {
            textStorage.apply(highlights: [], theme: theme, in: fullRange)
            return
        }

        let highlights = parser.parseHighlights(in: content, range: fullRange)
        textStorage.apply(highlights: highlights, theme: theme, in: fullRange)
    }

    func scheduleHighlight() {
        parseTask?.cancel()
        let content = textStorage.string
        let fullRange = NSRange(location: 0, length: (content as NSString).length)
        guard fullRange.length > 0, isEnabledProvider() else {
            textStorage.apply(highlights: [], theme: theme, in: fullRange)
            return
        }

        let parser = self.parser
        parseTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(30))
            guard !Task.isCancelled else { return }

            let highlights = await Self.parseOffMain(parser: parser, content: content, range: fullRange)

            guard !Task.isCancelled, let self else { return }
            guard self.textStorage.string == content else { return }

            self.textStorage.apply(highlights: highlights, theme: self.theme, in: fullRange)
        }
    }

    /// Structured nonisolated async hop so cancelling `parseTask` propagates `Task.isCancelled` into `parseHighlights`.
    private nonisolated static func parseOffMain(
        parser: RegexHighlightParser,
        content: String,
        range: NSRange
    ) async -> [Highlight] {
        parser.parseHighlights(in: content, range: range)
    }
}
