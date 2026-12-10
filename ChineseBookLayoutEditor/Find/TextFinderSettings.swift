//
//  TextFinderSettings.swift
//  Adapted from CotEditor (Apache License 2.0, © 2023-2026 1024jp)
//

import AppKit
import Foundation
import Observation

enum FindDefaultsKey {
    static let usesRegularExpression = "Find.usesRegularExpression"
    static let ignoresCase = "Find.ignoresCase"
    static let inSelection = "Find.inSelection"
    static let isWrap = "Find.isWrap"
    static let searchesIncrementally = "Find.searchesIncrementally"
    static let matchesFullWord = "Find.matchesFullWord"
    static let textIsLiteralSearch = "Find.textIsLiteralSearch"
    static let textIgnoresDiacriticMarks = "Find.textIgnoresDiacriticMarks"
    static let textIgnoresWidth = "Find.textIgnoresWidth"
    static let regexIsSingleline = "Find.regexIsSingleline"
    static let regexIsMultiline = "Find.regexIsMultiline"
    static let regexUsesUnicodeBoundaries = "Find.regexUsesUnicodeBoundaries"
    static let regexUnescapesReplacementString = "Find.regexUnescapesReplacementString"
    static let findHistory = "Find.findHistory"
    static let replaceHistory = "Find.replaceHistory"
    static let resultViewFontSize = "Find.resultViewFontSize"

    static func registerDefaults(_ defaults: UserDefaults = .standard) {
        defaults.register(defaults: [
            usesRegularExpression: false,
            ignoresCase: false,
            inSelection: false,
            isWrap: true,
            searchesIncrementally: true,
            matchesFullWord: false,
            textIsLiteralSearch: false,
            textIgnoresDiacriticMarks: false,
            textIgnoresWidth: false,
            regexIsSingleline: false,
            regexIsMultiline: true,
            regexUsesUnicodeBoundaries: false,
            regexUnescapesReplacementString: true,
            findHistory: [String](),
            replaceHistory: [String](),
            resultViewFontSize: 11.0,
        ])
    }
}

@MainActor
@Observable
final class TextFinderSettings {
    static let shared = TextFinderSettings()

    private static let maximumRecents = 20

    var findString: String {
        didSet {
            guard findString != oldValue else { return }
            shareFindString()
        }
    }

    var replacementString: String = ""

    private(set) var historyRevision: Int = 0

    private let defaults: UserDefaults
    private var appActivationObserver: (any NSObjectProtocol)?

    private init(defaults: UserDefaults = .standard) {
        FindDefaultsKey.registerDefaults(defaults)
        self.defaults = defaults
        self.findString = NSPasteboard(name: .find).string(forType: .string) ?? ""

        self.appActivationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self,
                      let pasted = NSPasteboard(name: .find).string(forType: .string),
                      pasted != self.findString
                else { return }
                self.findString = pasted
            }
        }
    }

    // MARK: Options

    var usesRegularExpression: Bool {
        get { defaults.bool(forKey: FindDefaultsKey.usesRegularExpression) }
        set { defaults.set(newValue, forKey: FindDefaultsKey.usesRegularExpression) }
    }

    var ignoresCase: Bool {
        get { defaults.bool(forKey: FindDefaultsKey.ignoresCase) }
        set { defaults.set(newValue, forKey: FindDefaultsKey.ignoresCase) }
    }

    var matchesFullWord: Bool {
        get { defaults.bool(forKey: FindDefaultsKey.matchesFullWord) }
        set { defaults.set(newValue, forKey: FindDefaultsKey.matchesFullWord) }
    }

    var inSelection: Bool {
        get { defaults.bool(forKey: FindDefaultsKey.inSelection) }
        set { defaults.set(newValue, forKey: FindDefaultsKey.inSelection) }
    }

    var isWrap: Bool {
        defaults.bool(forKey: FindDefaultsKey.isWrap)
    }

    var searchesIncrementally: Bool {
        defaults.bool(forKey: FindDefaultsKey.searchesIncrementally)
    }

    var mode: TextFind.Mode {
        makeMode(
            usesRegularExpression: defaults.bool(forKey: FindDefaultsKey.usesRegularExpression),
            ignoresCase: defaults.bool(forKey: FindDefaultsKey.ignoresCase),
            matchesFullWord: defaults.bool(forKey: FindDefaultsKey.matchesFullWord)
        )
    }

    func makeMode(
        usesRegularExpression: Bool,
        ignoresCase: Bool,
        matchesFullWord: Bool
    ) -> TextFind.Mode {
        if usesRegularExpression {
            var options: NSRegularExpression.Options = []
            if ignoresCase { options.insert(.caseInsensitive) }
            if defaults.bool(forKey: FindDefaultsKey.regexIsSingleline) { options.insert(.dotMatchesLineSeparators) }
            if defaults.bool(forKey: FindDefaultsKey.regexIsMultiline) { options.insert(.anchorsMatchLines) }
            if defaults.bool(forKey: FindDefaultsKey.regexUsesUnicodeBoundaries) { options.insert(.useUnicodeWordBoundaries) }
            let unescapes = defaults.bool(forKey: FindDefaultsKey.regexUnescapesReplacementString)
            return .regularExpression(options: options, unescapesReplacement: unescapes)
        } else {
            var options: String.CompareOptions = []
            if ignoresCase { options.insert(.caseInsensitive) }
            if defaults.bool(forKey: FindDefaultsKey.textIsLiteralSearch) { options.insert(.literal) }
            if defaults.bool(forKey: FindDefaultsKey.textIgnoresDiacriticMarks) { options.insert(.diacriticInsensitive) }
            if defaults.bool(forKey: FindDefaultsKey.textIgnoresWidth) { options.insert(.widthInsensitive) }
            return .textual(options: options, fullWord: matchesFullWord)
        }
    }

    var shouldSearchIncrementally: Bool {
        searchesIncrementally
            && !inSelection
            && !findString.isEmpty
            && (!usesRegularExpression || (try? TextFind.Pattern(findString: findString, mode: mode)) != nil)
    }

    // MARK: History

    var findHistory: [String] {
        _ = historyRevision
        return defaults.stringArray(forKey: FindDefaultsKey.findHistory) ?? []
    }

    var replaceHistory: [String] {
        _ = historyRevision
        return defaults.stringArray(forKey: FindDefaultsKey.replaceHistory) ?? []
    }

    func noteFindHistory(_ value: String? = nil) {
        appendHistory(value ?? findString, forKey: FindDefaultsKey.findHistory)
    }

    func noteReplaceHistory(find: String? = nil, replacement: String? = nil) {
        appendHistory(find ?? findString, forKey: FindDefaultsKey.findHistory)
        appendHistory(replacement ?? replacementString, forKey: FindDefaultsKey.replaceHistory)
    }

    func clearHistory(forKey key: String) {
        defaults.set([String](), forKey: key)
        historyRevision &+= 1
    }

    func history(forKey key: String) -> [String] {
        _ = historyRevision
        return defaults.stringArray(forKey: key) ?? []
    }

    // MARK: Private

    private func shareFindString() {
        let pasteboard = NSPasteboard(name: .find)
        pasteboard.clearContents()
        pasteboard.setString(findString, forType: .string)
    }

    private func appendHistory(_ value: String, forKey key: String) {
        guard !value.isEmpty else { return }
        var current = defaults.stringArray(forKey: key) ?? []
        current.appendUnique(value, maximum: Self.maximumRecents)
        defaults.set(current, forKey: key)
        historyRevision &+= 1
    }
}
