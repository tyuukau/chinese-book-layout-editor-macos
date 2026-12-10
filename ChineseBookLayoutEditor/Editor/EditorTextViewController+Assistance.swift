import AppKit

/// Font Setup, Autocomplete, Hover Documentation, and Project Context helpers for `EditorTextViewController`.
extension EditorTextViewController {
    // MARK: - Font Setup

    func configuredInstalledFonts() async -> [String: String] {
        var merged: [String: String] = [:]
        if document.state.isActiveFileCtex {
            if let activeConfigured = try? await WoodblockJSEngine.shared.configuredInstalledFonts(in: textView.string) {
                for (ps, alias) in activeConfigured {
                    merged[ps] = alias
                }
            }
        }
        let activeURL = document.state.fileURL?.standardizedFileURL
        let openContents = document.state.openBufferContentsByCanonicalURL()
        for url in document.state.projectCtexFileURLs() {
            if url.standardizedFileURL == activeURL { continue }
            let canonical = ProjectFileService.canonicalURL(url)
            guard let content = openContents[canonical] ?? (try? String(contentsOf: url, encoding: .utf8)),
                  let configured = try? await WoodblockJSEngine.shared.configuredInstalledFonts(in: content) else {
                continue
            }
            for (ps, alias) in configured where merged[ps] == nil {
                merged[ps] = alias
            }
        }
        return merged
    }

    func applyFontSetupSelection(_ font: InstalledCJKFont) {
        let fontInfo = FontSetupFontInfo(
            postscriptName: font.postscriptName,
            chineseName: font.chineseName,
            englishName: font.englishName
        )

        Task { @MainActor [weak self] in
            guard let self else { return }
            let targetURL = await self.resolveFontSetupTargetURL()
            if let targetURL,
               targetURL.standardizedFileURL != self.document.state.fileURL?.standardizedFileURL {
                do {
                    try self.document.switchToProjectFile(at: targetURL)
                } catch {
                    NSApp.presentError(error)
                    return
                }
            }

            let expectedBufferID = self.document.state.activeBufferID
            let currentText = self.document.state.text
            guard let result = try? await WoodblockJSEngine.shared.upsertFontSetupEntry(
                sourceText: currentText,
                fontInfo: fontInfo
            ) else {
                return
            }

            guard self.document.state.activeBufferID == expectedBufferID,
                  self.textView.string == currentText else {
                return
            }

            let fullRange = NSRange(location: 0, length: (currentText as NSString).length)
            if self.textView.shouldChangeText(in: fullRange, replacementString: result.nextText) {
                self.textView.replaceCharacters(in: fullRange, with: result.nextText)
                self.textView.didChangeText()
                let aliasRange = NSRange(
                    location: result.aliasFrom,
                    length: max(0, result.aliasTo - result.aliasFrom)
                )
                self.selectAndRevealRange(aliasRange)
            }
        }
    }

    private func resolveFontSetupTargetURL() async -> URL? {
        let candidates = document.state.projectCtexFileURLs()
        let activeURL = document.state.fileURL?.standardizedFileURL
        let openContents = document.state.openBufferContentsByCanonicalURL()

        for url in candidates {
            let content: String
            if url.standardizedFileURL == activeURL {
                content = textView.string
            } else {
                let canonical = ProjectFileService.canonicalURL(url)
                content = openContents[canonical] ?? (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            }
            if (try? await WoodblockJSEngine.shared.hasFontSetupBlock(in: content)) == true {
                return url
            }
        }

        if let mainURL = candidates.first(where: { $0.lastPathComponent == "main.ctex" }) {
            return mainURL
        }
        if document.state.isActiveFileCtex, let activeURL {
            return activeURL
        }
        return candidates.first
    }

    // MARK: - Autocomplete & Hover

    func wireCompletionAndHover() {
        completionController.onCommit = { [weak self] item, result in
            guard let self else { return }
            self.isApplyingCompletion = true
            _ = self.textView.applyCompletion(item, replacing: result.replacementRange)
            self.isApplyingCompletion = false
            self.updateCursorPosition()
        }

        textView.onCompleteRequested = { [weak self] in
            guard let self, self.document.state.isActiveFileCtex else { return }
            self.hoverDwellTask?.cancel()
            self.hoverController.dismiss()
            self.requestCompletions(explicit: true)
        }

        textView.onInterceptCommand = { [weak self] selector in
            guard let self else { return false }
            if self.completionController.isVisible {
                switch selector {
                case #selector(NSResponder.moveDown(_:)):
                    self.completionController.moveSelection(by: 1)
                    return true
                case #selector(NSResponder.moveUp(_:)):
                    self.completionController.moveSelection(by: -1)
                    return true
                case #selector(NSResponder.insertNewline(_:)),
                     #selector(NSResponder.insertTab(_:)):
                    return self.completionController.commitSelected()
                case #selector(NSResponder.cancelOperation(_:)):
                    self.completionController.dismiss()
                    return true
                default:
                    return false
                }
            }
            if self.hoverController.isVisible && selector == #selector(NSResponder.cancelOperation(_:)) {
                self.hoverController.dismiss()
                return true
            }
            return false
        }

        textView.onMouseMovedAtPoint = { [weak self] point in
            self?.handleMouseMoved(at: point)
        }

        textView.onMouseExitedView = { [weak self] in
            guard let self else { return }
            self.hoverDwellTask?.cancel()
            if self.hoverController.isVisible && !self.hoverController.isMouseInsidePanel {
                self.hoverController.dismiss()
            }
        }

        textView.onWillLoseFocusOrMouseDown = { [weak self] in
            self?.dismissEditorPopovers()
        }

        scrollBoundsObserver = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification,
            object: scrollView.contentView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.captureActiveBufferViewState()
                self?.dismissEditorPopovers()
            }
        }
    }

    func dismissEditorPopovers() {
        completionTask?.cancel()
        hoverDwellTask?.cancel()
        completionController.dismiss()
        hoverController.dismiss()
    }

    func maybeTriggerAutoCompletion() {
        guard document.state.isActiveFileCtex else {
            completionController.dismiss()
            return
        }
        let sel = textView.selectedRange()
        guard sel.length == 0 else {
            completionController.dismiss()
            return
        }
        let nsText = textView.string as NSString
        guard sel.location > 0, sel.location <= nsText.length else {
            completionController.dismiss()
            return
        }

        let prevScalar = nsText.character(at: sel.location - 1)
        let triggerChars: Set<unichar> = [
            0x5C, // \
            0x5B, // [
            0x2E, // .
            0x3A, // :
            0x2C, // ,
            0x7B, // {
        ]
        let isTrigger = triggerChars.contains(prevScalar)
        let isIdentifierChar = CharacterSet.alphanumerics.contains(UnicodeScalar(prevScalar) ?? UnicodeScalar(0x20)!)
            || prevScalar == 0x2D // -
            || prevScalar == 0x5F // _
            || prevScalar == 0x2F // /

        if isTrigger {
            let explicit = prevScalar == 0x5B || prevScalar == 0x3A || prevScalar == 0x2C || prevScalar == 0x7B
            requestCompletions(explicit: explicit)
        } else if completionController.isVisible && isIdentifierChar {
            requestCompletions(explicit: false)
        } else if isIdentifierChar && isTypingCommandPrefix(in: nsText, before: sel.location) {
            requestCompletions(explicit: false)
        } else {
            completionController.dismiss()
        }
    }

    private func isTypingCommandPrefix(in nsText: NSString, before location: Int) -> Bool {
        var idx = location
        while idx > 0 {
            let ch = nsText.character(at: idx - 1)
            if (ch >= 0x41 && ch <= 0x5A) || (ch >= 0x61 && ch <= 0x7A) {
                idx -= 1
            } else {
                return ch == 0x5C // '\'
            }
        }
        return false
    }

    private func requestCompletions(explicit: Bool) {
        guard let window = view.window else { return }
        let docText = textView.string
        let pos = textView.selectedRange().location
        let snapshot = snapshotProjectContext()

        completionRequestID &+= 1
        let requestID = completionRequestID
        completionTask?.cancel()

        completionTask = Task { [weak self] in
            let extraSources = await Task.detached(priority: .userInitiated) {
                Self.loadExtraSources(from: snapshot)
            }.value
            guard !Task.isCancelled else { return }
            let result = try? await WoodblockJSEngine.shared.completions(
                docText: docText,
                pos: pos,
                explicit: explicit,
                extraSources: extraSources,
                projectFiles: snapshot.projectFiles
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self,
                      self.completionRequestID == requestID,
                      self.textView.string == docText,
                      self.textView.selectedRange().location == pos else {
                    return
                }
                guard let result, !result.items.isEmpty else {
                    self.completionController.dismiss()
                    return
                }
                let anchorRange = NSRange(location: min(result.from, (docText as NSString).length), length: 0)
                let anchorRect = self.textView.firstRect(forCharacterRange: anchorRange, actualRange: nil)
                self.completionController.show(
                    result: result,
                    anchorRectInScreen: anchorRect,
                    in: window,
                    theme: self.textView.theme ?? Theme()
                )
            }
        }
    }

    private func handleMouseMoved(at viewPoint: NSPoint) {
        guard document.state.isActiveFileCtex, !completionController.isVisible else {
            hoverDwellTask?.cancel()
            hoverController.dismiss()
            return
        }

        guard let charIndex = textView.characterIndexUnderMouse(at: viewPoint) else {
            hoverDwellTask?.cancel()
            if hoverController.isVisible && !hoverController.isMouseInsidePanel {
                hoverController.dismiss()
            }
            return
        }

        if let current = hoverController.currentInfo,
           hoverController.isVisible,
           charIndex >= current.from,
           charIndex < current.to {
            return
        }

        hoverDwellTask?.cancel()
        hoverRequestID &+= 1
        let requestID = hoverRequestID
        let docText = textView.string

        hoverDwellTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            let snapshot = await MainActor.run { self?.snapshotProjectContext() }
            let extraSources: [String]
            if let snapshot {
                extraSources = await Task.detached(priority: .utility) {
                    Self.loadExtraSources(from: snapshot)
                }.value
            } else {
                extraSources = []
            }
            guard !Task.isCancelled else { return }
            let info = try? await WoodblockJSEngine.shared.hoverInfo(
                docText: docText,
                pos: charIndex,
                extraSources: extraSources
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self,
                      self.hoverRequestID == requestID,
                      !self.completionController.isVisible,
                      self.textView.string == docText,
                      let window = self.view.window else {
                    return
                }
                guard let info else {
                    if !self.hoverController.isMouseInsidePanel {
                        self.hoverController.dismiss()
                    }
                    return
                }
                let nsLen = (docText as NSString).length
                let safeLoc = max(0, min(nsLen, info.from))
                let safeLen = max(1, min(nsLen - safeLoc, max(1, info.to - info.from)))
                let anchorRect = self.textView.firstRect(
                    forCharacterRange: NSRange(location: safeLoc, length: safeLen),
                    actualRange: nil
                )
                self.hoverController.show(
                    info: info,
                    anchorRectInScreen: anchorRect,
                    in: window,
                    theme: self.textView.theme ?? Theme()
                )
            }
        }
    }

    private struct ProjectContextSnapshot: Sendable {
        let ctexURLs: [URL]
        let openContents: [URL: String]
        let projectFiles: [String]
    }

    private func snapshotProjectContext() -> ProjectContextSnapshot {
        guard let root = document.state.projectRootURL?.standardizedFileURL else {
            return ProjectContextSnapshot(ctexURLs: [], openContents: [:], projectFiles: [])
        }
        let activePath = document.state.fileURL?.standardizedFileURL.path
        let rootPrefix = root.path.hasSuffix("/") ? root.path : root.path + "/"

        var relativePaths: [String] = []
        var ctexURLs: [URL] = []

        func walk(_ nodes: [ProjectFileNode]) {
            for node in nodes {
                if node.isDirectory {
                    if let children = node.children {
                        walk(children)
                    }
                } else {
                    let stdPath = node.url.standardizedFileURL.path
                    if stdPath.hasPrefix(rootPrefix) {
                        let rel = String(stdPath.dropFirst(rootPrefix.count))
                        relativePaths.append(rel)
                    }
                    if node.url.pathExtension.lowercased() == "ctex" && stdPath != activePath {
                        ctexURLs.append(node.url)
                    }
                }
            }
        }
        walk(document.state.projectFiles)

        return ProjectContextSnapshot(
            ctexURLs: ctexURLs,
            openContents: document.state.openBufferContentsByCanonicalURL(),
            projectFiles: relativePaths
        )
    }

    private nonisolated static func loadExtraSources(from snapshot: ProjectContextSnapshot) -> [String] {
        var extraSources: [String] = []
        var totalBytes = 0
        let maxFiles = 20
        let maxBytes = 512 * 1024
        for url in snapshot.ctexURLs.prefix(maxFiles) {
            if Task.isCancelled { return [] }
            guard totalBytes < maxBytes else { break }
            let canonical = ProjectFileService.canonicalURL(url)
            if let text = snapshot.openContents[canonical] ?? (try? String(contentsOf: url, encoding: .utf8)) {
                totalBytes += text.utf8.count
                extraSources.append(text)
            }
        }
        return extraSources
    }
}
