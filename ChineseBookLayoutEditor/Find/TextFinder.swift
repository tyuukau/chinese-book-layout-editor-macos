//
//  TextFinder.swift
//  Adapted from CotEditor (Apache License 2.0, © 2015-2026 1024jp)
//

import AppKit
import SwiftUI

@MainActor
@objc protocol TextFinderClient: AnyObject {
    func performEditorTextFinderAction(_ sender: Any?)
    func matchNext(_ sender: Any?)
    func matchPrevious(_ sender: Any?)
    func incrementalSearch(_ sender: Any?)
}

struct FindResult: Sendable {
    var action: TextFind.Action
    var count: Int
    var currentMatchIndex: Int?
    var matchedRange: NSRange?

    var message: String {
        switch action {
        case .find:
            count == 1 ? "1 match" : "\(count) matches"
        case .replace:
            "\(count) replaced"
        }
    }

    var positionMessage: String? {
        guard let index = currentMatchIndex else { return nil }
        switch action {
        case .find:
            return "\(index)/\(count)"
        case .replace:
            return nil
        }
    }
}

struct FindAllMatch: Identifiable, Sendable {
    let id = UUID()
    var range: NSRange
    var lineNumber: Int
    var inlineLocation: Int
    var lineString: String
    var highlights: [ValueRange<NSColor>] = []
}

struct FindMatchesCache {
    struct FindOptions: Equatable {
        var textVersion: Int
        var findString: String
        var mode: TextFind.Mode
        var inSelection: Bool
        var selectedRanges: [NSRange]

        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.textVersion == rhs.textVersion
                && lhs.findString.compare(rhs.findString, options: .literal) == .orderedSame
                && lhs.mode == rhs.mode
                && lhs.inSelection == rhs.inSelection
                && lhs.selectedRanges == rhs.selectedRanges
        }
    }

    var options: FindOptions
    var matches: [NSRange]
}

extension Notification.Name {
    static let textFinderDidFind = Notification.Name("Woodblock.TextFinder.didFind")
    static let textFinderDidFindAll = Notification.Name("Woodblock.TextFinder.didFindAll")
    static let textFinderClearFindAllHighlights = Notification.Name("Woodblock.TextFinder.clearFindAllHighlights")
}

struct TextFinderDidFindPayload {
    let result: FindResult
    let clientIdentifier: ObjectIdentifier
}

struct TextFinderDidFindAllPayload {
    let findString: String
    let matches: [FindAllMatch]
    weak var client: NSTextView?
}

@MainActor
final class TextFinder {
    enum Action: Int {
        // NSTextFinder.Action compatible raw values
        case showFindInterface = 1
        case nextMatch = 2
        case previousMatch = 3
        case replaceAll = 4
        case replace = 5
        case replaceAndFind = 6
        case setSearchString = 7
        case selectAll = 9

        // Extended TextFinder actions
        case findAll = 101
        case setReplaceString = 102
        case highlight = 103
        case unhighlight = 104
    }

    let settings: TextFinderSettings = .shared

    weak var client: NSTextView? {
        didSet { observeClientTextChanges() }
    }

    private(set) var findMatchesCache: FindMatchesCache?
    private var cachedPattern: TextFind.Pattern?
    private var textVersion = 0

    private nonisolated(unsafe) var findTask: Task<Void, any Error>?
    private nonisolated(unsafe) var batchTask: Task<Void, Never>?
    private nonisolated(unsafe) var highlightResignObserver: (any NSObjectProtocol)?
    private nonisolated(unsafe) var findAllHighlightObserver: (any NSObjectProtocol)?
    private nonisolated(unsafe) var textChangeObserver: (any NSObjectProtocol)?

    deinit {
        findTask?.cancel()
        batchTask?.cancel()
        if let highlightResignObserver {
            NotificationCenter.default.removeObserver(highlightResignObserver)
        }
        if let findAllHighlightObserver {
            NotificationCenter.default.removeObserver(findAllHighlightObserver)
        }
        if let textChangeObserver {
            NotificationCenter.default.removeObserver(textChangeObserver)
        }
    }

    // MARK: Public API

    func incrementalSearch() {
        findTask?.cancel()
        findTask = Task {
            try await Task.sleep(for: .milliseconds(200))
            try await find(forward: true, isIncremental: true)
        }
    }

    func validateAction(_ action: Action) -> Bool {
        guard let client else { return action == .showFindInterface }

        switch action {
        case .showFindInterface, .highlight, .unhighlight:
            return true
        case .nextMatch, .previousMatch, .setSearchString, .selectAll, .findAll, .setReplaceString:
            return client.isSelectable
        case .replaceAll, .replace, .replaceAndFind:
            return client.isEditable
        }
    }

    func performAction(_ action: Action) {
        guard validateAction(action) else { return }

        switch action {
        case .showFindInterface:
            FindPanelController.shared.showWindow(nil)
        case .nextMatch:
            findTask?.cancel()
            findTask = Task { try await find(forward: true) }
        case .previousMatch:
            findTask?.cancel()
            findTask = Task { try await find(forward: false) }
        case .replaceAll:
            startBatchOperation { [weak self] in
                await self?.replaceAll()
            }
        case .replace:
            replace()
        case .replaceAndFind:
            replaceAndFind()
        case .setSearchString:
            setSearchString()
        case .selectAll:
            findTask?.cancel()
            findTask = Task { try await selectAllMatches() }
        case .findAll:
            startBatchOperation { [weak self] in
                await self?.findAll(showsList: true, actionTitle: "Find All")
            }
        case .setReplaceString:
            setReplaceString()
        case .highlight:
            startBatchOperation { [weak self] in
                await self?.findAll(showsList: false, actionTitle: "Highlight All")
            }
        case .unhighlight:
            unhighlight()
        }
    }

    private func startBatchOperation(_ operation: @escaping @MainActor () async -> Void) {
        guard batchTask == nil else {
            NSSound.beep()
            return
        }
        findTask?.cancel()
        batchTask = Task { @MainActor [weak self] in
            defer { self?.batchTask = nil }
            await operation()
        }
    }

    func clearTemporaryHighlights() {
        removeHighlightResignObserver()
        if let client {
            clearFindAllHighlights(in: client)
            client.unhighlight(nil)
        }
    }

    // MARK: Private Actions

    private func unhighlight() {
        clearTemporaryHighlights()
    }

    private func replace() {
        if replaceSelected() {
            client?.centerSelectionInVisibleArea(self)
        } else {
            NSSound.beep()
        }
        settings.noteReplaceHistory()
    }

    private func replaceAndFind() {
        replaceSelected()
        findTask?.cancel()
        findTask = Task {
            try await find(forward: true)
        }
        settings.noteReplaceHistory()
    }

    private func setSearchString() {
        guard let client else { return }
        settings.findString = client.selectedString
        settings.usesRegularExpression = false
    }

    private func setReplaceString() {
        guard let client else { return }
        settings.replacementString = client.selectedString
    }

    // MARK: Core Operations

    private func clearFindAllHighlights(in client: NSTextView) {
        if let textStorage = client.textStorage {
            NotificationCenter.default.post(name: .textFinderClearFindAllHighlights, object: textStorage)
        }
        if let findAllHighlightObserver {
            NotificationCenter.default.removeObserver(findAllHighlightObserver)
            self.findAllHighlightObserver = nil
        }
    }

    private func removeHighlightResignObserver() {
        if let highlightResignObserver {
            NotificationCenter.default.removeObserver(highlightResignObserver)
            self.highlightResignObserver = nil
        }
    }

    private func observeClientTextChanges() {
        if let textChangeObserver {
            NotificationCenter.default.removeObserver(textChangeObserver)
            self.textChangeObserver = nil
        }
        guard let textStorage = client?.textStorage else { return }

        textChangeObserver = NotificationCenter.default.addObserver(
            forName: NSTextStorage.didProcessEditingNotification,
            object: textStorage,
            queue: .main
        ) { [weak self] notification in
            guard let storage = notification.object as? NSTextStorage,
                  storage.editedMask.contains(.editedCharacters)
            else { return }
            MainActor.assumeIsolated {
                self?.findTask?.cancel()
                self?.invalidateFindMatchesCache()
            }
        }
    }

    private func invalidateFindMatchesCache() {
        findMatchesCache = nil
        textVersion &+= 1
    }

    private func pattern(findString: String, mode: TextFind.Mode) throws(TextFind.Error) -> TextFind.Pattern {
        if let cachedPattern,
           cachedPattern.findString.compare(findString, options: .literal) == .orderedSame,
           cachedPattern.mode == mode
        {
            return cachedPattern
        }
        let compiled = try TextFind.Pattern(findString: findString, mode: mode)
        cachedPattern = compiled
        return compiled
    }

    private func findString(for client: NSTextView) -> String {
        let lineEnding = FindLineEnding.detect(in: client.string)
        return settings.findString.replacingLineEndings(with: lineEnding)
    }

    private func currentFindOptions(for client: NSTextView) -> FindMatchesCache.FindOptions {
        let inSelection = settings.inSelection
        return FindMatchesCache.FindOptions(
            textVersion: textVersion,
            findString: findString(for: client),
            mode: settings.mode,
            inSelection: inSelection,
            selectedRanges: inSelection ? client.selectedRanges.map(\.rangeValue) : []
        )
    }

    private func findOptions(for textFind: TextFind) -> FindMatchesCache.FindOptions {
        FindMatchesCache.FindOptions(
            textVersion: textVersion,
            findString: textFind.findString,
            mode: textFind.mode,
            inSelection: textFind.inSelection,
            selectedRanges: textFind.inSelection ? textFind.selectedRanges : []
        )
    }

    private func prepareTextFind(presentsError: Bool = true) -> (textFind: TextFind, client: NSTextView)? {
        guard let client else { return nil }

        FindPanelController.shared.window?.attachedSheet?.close()

        let query = findString(for: client)
        let mode = settings.mode
        let inSelection = settings.inSelection
        let snapshot = String(client.string)
        let lineEnding = FindLineEnding.detect(in: snapshot)
        let selectedRanges = client.selectedRanges.map(\.rangeValue)

        do {
            let compiled = try pattern(findString: query, mode: mode)
            let textFind = try TextFind(
                for: snapshot,
                pattern: compiled,
                lineEnding: lineEnding,
                inSelection: inSelection,
                selectedRanges: selectedRanges
            )
            return (textFind, client)
        } catch {
            guard presentsError else { return nil }

            switch error {
            case .regularExpression, .emptyInSelectionSearch:
                FindPanelController.shared.showWindow(self)
                if let panelWindow = FindPanelController.shared.window {
                    FindPanelController.shared.presentError(
                        error,
                        modalFor: panelWindow,
                        delegate: nil,
                        didPresent: nil,
                        contextInfo: nil
                    )
                }
            case .emptyFindString:
                break
            }
            NSSound.beep()
            return nil
        }
    }

    private func findMatches(for textFind: TextFind, in client: NSTextView) async throws(CancellationError) -> [NSRange] {
        let options = findOptions(for: textFind)

        if let cache = findMatchesCache, cache.options == options {
            return cache.matches
        }

        let matches = try await Self.computeMatchesOffMain(for: textFind)

        guard !Task.isCancelled else { throw CancellationError() }
        guard let currentClient = self.client,
              currentClient === client,
              currentFindOptions(for: client) == options
        else {
            throw CancellationError()
        }

        findMatchesCache = FindMatchesCache(options: options, matches: matches)
        return matches
    }

    private nonisolated static func computeMatchesOffMain(for textFind: TextFind) async throws(CancellationError) -> [NSRange] {
        guard !Task.isCancelled else { throw CancellationError() }
        do {
            return try textFind.matches
        } catch {
            throw CancellationError()
        }
    }

    static func selectAndReveal(_ range: NSRange, in client: NSTextView) {
        if let editorTextView = client as? EditorTextView {
            editorTextView.onSelectMatchRange?(range)
        }
        client.setSelectedRange(range)
        client.scrollRangeToVisible(range)
        client.showFindIndicator(for: range)
    }

    private func find(forward: Bool, isIncremental: Bool = false) async throws(CancellationError) {
        guard let (textFind, client) = prepareTextFind(presentsError: !isIncremental) else { return }

        let wraps = settings.isWrap
        let matches = try await findMatches(for: textFind, in: client)
        let result = textFind.find(in: matches, forward: forward, includingSelection: isIncremental, wraps: wraps)
        let matchedRange = isIncremental ? nil : result?.range

        let currentMatchIndex: Int?
        if let matchedRange {
            let index = matches.partitioningIndex { $0.lowerBound >= matchedRange.lowerBound }
            currentMatchIndex = (index < matches.endIndex && matches[index] == matchedRange) ? index + 1 : nil
        } else {
            currentMatchIndex = nil
        }

        if isIncremental {
            clearFindAllHighlights(in: client)
            client.updateBackgroundColor(.unemphasizedSelectedTextBackgroundColor, ranges: matches)

            removeHighlightResignObserver()
            highlightResignObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didResignKeyNotification,
                object: nil,
                queue: .main
            ) { [weak self, weak client] _ in
                MainActor.assumeIsolated {
                    client?.unhighlight(nil)
                    self?.removeHighlightResignObserver()
                }
            }
        }

        if let result {
            Self.selectAndReveal(result.range, in: client)
        } else if !isIncremental {
            NSSound.beep()
        }

        let findResult = FindResult(
            action: .find,
            count: matches.count,
            currentMatchIndex: currentMatchIndex,
            matchedRange: matchedRange
        )
        notify(findResult, for: client)

        if !isIncremental {
            settings.noteFindHistory()
        }
    }

    private func selectAllMatches() async throws(CancellationError) {
        guard let (textFind, client) = prepareTextFind() else { return }

        let matchedRanges = try await findMatches(for: textFind, in: client)
        if matchedRanges.isEmpty {
            NSSound.beep()
        } else {
            if let editorTextView = client as? EditorTextView, let first = matchedRanges.first {
                editorTextView.onSelectMatchRange?(first)
            }
            client.selectedRanges = matchedRanges as [NSValue]
            if let first = matchedRanges.first {
                client.scrollRangeToVisible(first)
            }
        }

        notify(FindResult(action: .find, count: matchedRanges.count), for: client)
        settings.noteFindHistory()
    }

    @discardableResult
    private func replaceSelected() -> Bool {
        guard let (textFind, client) = prepareTextFind() else { return false }

        let replacement = settings.replacementString
        guard let result = textFind.replace(with: replacement) else { return false }

        let didReplace = client.replace(
            with: result.value,
            range: result.range,
            selectedRange: NSRange(location: result.range.location, length: result.value.utf16Length),
            actionName: "Replace"
        )
        if didReplace {
            invalidateFindMatchesCache()
        }
        return didReplace
    }

    private func findAll(showsList: Bool, actionTitle: String) async {
        guard let (textFind, client) = prepareTextFind() else { return }

        let wasEditable = client.isEditable
        client.isEditable = false
        defer { client.isEditable = wasEditable }

        let progress = FindProgress(scope: textFind.scopeRange)
        let sheetWindow = presentProgressSheet(title: actionTitle, progress: progress, action: .find, on: client.window)

        let result = await progress.perform { () throws(CancellationError) in
            try Self.computeFindAll(for: textFind, showsList: showsList, progress: progress)
        }

        dismissProgressSheet(sheetWindow, from: client.window)

        guard case .success(let (highlights, matches)) = result, progress.state != .cancelled else {
            progress.cancel()
            return
        }

        removeHighlightResignObserver()
        clearFindAllHighlights(in: client)
        client.updateBackgroundColors(highlights)

        if highlights.isEmpty {
            NSSound.beep()
        }

        progress.finish()
        notify(FindResult(action: .find, count: matches.count), for: client)

        if showsList {
            if let textStorage = client.textStorage {
                if let findAllHighlightObserver {
                    NotificationCenter.default.removeObserver(findAllHighlightObserver)
                }
                findAllHighlightObserver = NotificationCenter.default.addObserver(
                    forName: .textFinderClearFindAllHighlights,
                    object: textStorage,
                    queue: .main
                ) { [weak self, weak client] _ in
                    MainActor.assumeIsolated {
                        client?.unhighlight(nil)
                        if let obs = self?.findAllHighlightObserver {
                            NotificationCenter.default.removeObserver(obs)
                            self?.findAllHighlightObserver = nil
                        }
                    }
                }
            }

            let payload = TextFinderDidFindAllPayload(
                findString: textFind.findString,
                matches: matches,
                client: client
            )
            NotificationCenter.default.post(name: .textFinderDidFindAll, object: payload)
        }

        settings.noteFindHistory()
    }

    private func replaceAll() async {
        guard let (textFind, client) = prepareTextFind() else { return }

        let wasEditable = client.isEditable
        let expectedTextVersion = textVersion
        client.isEditable = false
        defer { client.isEditable = wasEditable }

        let replacement = settings.replacementString
        let progress = FindProgress(scope: textFind.scopeRange)
        let sheetWindow = presentProgressSheet(title: "Replace All", progress: progress, action: .replace, on: client.window)

        let result = await progress.perform { () throws(CancellationError) in
            try Self.computeReplaceAll(for: textFind, with: replacement, progress: progress)
        }

        dismissProgressSheet(sheetWindow, from: client.window)

        guard case .success(let (replacementItems, selectedRanges)) = result,
              progress.state != .cancelled,
              self.client === client,
              textVersion == expectedTextVersion,
              wasEditable else {
            progress.cancel()
            return
        }

        client.isEditable = wasEditable

        if !replacementItems.isEmpty {
            client.replace(
                with: replacementItems.map(\.value),
                ranges: replacementItems.map(\.range),
                selectedRanges: selectedRanges,
                actionName: "Replace All"
            )
            invalidateFindMatchesCache()
        } else {
            NSSound.beep()
        }

        progress.finish()
        notify(FindResult(action: .replace, count: progress.count), for: client)
        settings.noteReplaceHistory()
    }

    private func presentProgressSheet(
        title: String,
        progress: FindProgress,
        action: TextFind.Action,
        on hostWindow: NSWindow?
    ) -> NSWindow? {
        guard let hostWindow, (client?.string.utf16Length ?? 0) > 80_000 else { return nil }
        let view = FindProgressView(title: title, progress: progress, action: action)
            .padding(20)
        let hosting = NSHostingController(rootView: view)
        let sheet = NSWindow(contentViewController: hosting)
        sheet.styleMask = [.titled]
        hostWindow.beginSheet(sheet)
        return sheet
    }

    private func dismissProgressSheet(_ sheet: NSWindow?, from hostWindow: NSWindow?) {
        guard let sheet, let hostWindow else { return }
        hostWindow.endSheet(sheet)
    }

    private func notify(_ result: FindResult, for client: NSTextView) {
        let payload = TextFinderDidFindPayload(
            result: result,
            clientIdentifier: ObjectIdentifier(client)
        )
        NotificationCenter.default.post(name: .textFinderDidFind, object: payload)
    }

    private nonisolated static func computeFindAll(
        for textFind: TextFind,
        showsList: Bool,
        progress: FindProgress
    ) throws(CancellationError) -> (highlights: [ValueRange<NSColor>], matches: [FindAllMatch]) {
        let highlightColors = NSColor.findHighlighterColor.decompose(into: textFind.numberOfCaptureGroups + 1)
        let lineCounter = LineCounter(string: textFind.string)
        let nsString = textFind.string as NSString

        var highlights: [ValueRange<NSColor>] = []
        var resultMatches: [FindAllMatch] = []

        try textFind.findAll { matches, stop in
            guard progress.state != .cancelled else {
                stop = true
                return
            }

            for (offset, range) in matches.enumerated() where !range.isEmpty {
                highlights.append(ValueRange(value: highlightColors[offset], range: range))
            }

            if showsList, let matchedRange = matches.first {
                let lineFragmentRange = lineCounter.lineContentsRange(for: matchedRange)
                    .clamped(around: matchedRange, maxLength: 1024)
                let lineString = nsString.substring(with: lineFragmentRange)
                let lineStringRange = NSRange(location: 0, length: (lineString as NSString).length)

                var lineHighlights: [ValueRange<NSColor>] = []
                for (color, range) in zip(highlightColors, matches) where !range.isEmpty {
                    let shifted = range.shifted(by: -lineFragmentRange.location)
                    if let inlineRange = shifted.intersection(lineStringRange), !inlineRange.isEmpty {
                        lineHighlights.append(ValueRange(value: color, range: inlineRange))
                    }
                }

                let lineNumber = lineCounter.lineNumber(at: matchedRange.location)
                let inlineLocation = max(0, matchedRange.location - lineFragmentRange.location)

                resultMatches.append(
                    FindAllMatch(
                        range: matchedRange,
                        lineNumber: lineNumber,
                        inlineLocation: inlineLocation,
                        lineString: lineString,
                        highlights: lineHighlights
                    )
                )
            }

            if let first = matches.first {
                progress.updateCompletedUnit(to: first.upperBound)
            }
            progress.incrementCount()
        }

        return (highlights, resultMatches)
    }

    private nonisolated static func computeReplaceAll(
        for textFind: TextFind,
        with replacementString: String,
        progress: FindProgress
    ) throws(CancellationError) -> (replacementItems: [TextFind.ReplacementItem], selectedRanges: [NSRange]?) {
        try textFind.replaceAll(with: replacementString) { range, stop in
            guard progress.state != .cancelled else {
                stop = true
                return
            }
            progress.updateCompletedUnit(to: range.upperBound)
            progress.incrementCount()
        }
    }
}
