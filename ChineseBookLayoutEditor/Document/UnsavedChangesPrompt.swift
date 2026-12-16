import AppKit

enum UnsavedChangesDecision: Equatable {
    case save(Set<UUID>)
    case discard
    case cancel
}

enum UnsavedChangesPromptContext {
    case closeTabs
    case closeWindow
}

@MainActor
enum UnsavedChangesPrompt {
    static func present(
        for dirtyBuffers: [EditorBuffer],
        projectRoot: URL?,
        window: NSWindow?,
        context: UnsavedChangesPromptContext,
        completion: @escaping @MainActor (UnsavedChangesDecision) -> Void
    ) {
        guard !dirtyBuffers.isEmpty else {
            completion(.discard)
            return
        }

        if dirtyBuffers.count == 1, let buffer = dirtyBuffers.first {
            presentSingleBufferPrompt(
                buffer,
                projectRoot: projectRoot,
                window: window,
                completion: completion
            )
            return
        }

        presentMultiBufferPrompt(
            dirtyBuffers,
            projectRoot: projectRoot,
            window: window,
            context: context,
            completion: completion
        )
    }

    private static func presentSingleBufferPrompt(
        _ buffer: EditorBuffer,
        projectRoot: URL?,
        window: NSWindow?,
        completion: @escaping @MainActor (UnsavedChangesDecision) -> Void
    ) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        let name = EditorBuffer.relativePath(for: buffer.url, projectRoot: projectRoot)
        alert.messageText = "Do you want to save the changes made to “\(name)”?"
        alert.informativeText = "Your changes will be lost if you don't save them."

        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        let discardButton = alert.addButton(withTitle: "Don't Save")
        discardButton.keyEquivalent = "d"
        discardButton.keyEquivalentModifierMask = [.command]

        presentAlert(alert, in: window) { response in
            switch response {
            case .alertFirstButtonReturn:
                completion(.save([buffer.id]))
            case .alertThirdButtonReturn:
                completion(.discard)
            default:
                completion(.cancel)
            }
        }
    }

    private static func presentMultiBufferPrompt(
        _ dirtyBuffers: [EditorBuffer],
        projectRoot: URL?,
        window: NSWindow?,
        context: UnsavedChangesPromptContext,
        completion: @escaping @MainActor (UnsavedChangesDecision) -> Void
    ) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "You have \(dirtyBuffers.count) files with unsaved changes."
        alert.informativeText = context == .closeWindow
            ? "Select the files you want to save before closing this window, or discard all unsaved changes."
            : "Select the files you want to save before closing these tabs, or discard all unsaved changes."

        let (accessoryView, checkboxes) = makeChecklistAccessory(for: dirtyBuffers, projectRoot: projectRoot)
        alert.accessoryView = accessoryView

        alert.addButton(withTitle: "Save Selected")
        alert.addButton(withTitle: "Cancel")
        let discardButton = alert.addButton(withTitle: "Discard All")
        discardButton.keyEquivalent = "d"
        discardButton.keyEquivalentModifierMask = [.command]

        presentAlert(alert, in: window) { response in
            switch response {
            case .alertFirstButtonReturn:
                let selectedIDs = Set(checkboxes.compactMap { pair -> UUID? in
                    pair.button.state == .on ? pair.bufferID : nil
                })
                completion(selectedIDs.isEmpty ? .discard : .save(selectedIDs))
            case .alertThirdButtonReturn:
                completion(.discard)
            default:
                completion(.cancel)
            }
        }
    }

    private static func makeChecklistAccessory(
        for dirtyBuffers: [EditorBuffer],
        projectRoot: URL?
    ) -> (NSView, [(bufferID: UUID, button: NSButton)]) {
        let width: CGFloat = 320
        let rowHeight: CGFloat = 22
        let padding: CGFloat = 6
        let contentHeight = CGFloat(dirtyBuffers.count) * rowHeight + padding * 2
        let visibleHeight = min(180, max(44, contentHeight))

        let documentView = FlippedChecklistView(frame: NSRect(x: 0, y: 0, width: width - 16, height: contentHeight))
        var checkboxes: [(bufferID: UUID, button: NSButton)] = []

        for (index, buffer) in dirtyBuffers.enumerated() {
            let relPath = EditorBuffer.relativePath(for: buffer.url, projectRoot: projectRoot)
            let checkbox = NSButton(checkboxWithTitle: relPath, target: nil, action: nil)
            checkbox.state = .on
            checkbox.font = .systemFont(ofSize: NSFont.smallSystemFontSize + 1)
            checkbox.lineBreakMode = .byTruncatingMiddle
            checkbox.frame = NSRect(
                x: padding,
                y: padding + CGFloat(index) * rowHeight,
                width: width - 24 - padding,
                height: rowHeight
            )
            documentView.addSubview(checkbox)
            checkboxes.append((buffer.id, checkbox))
        }

        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: width, height: visibleHeight))
        scrollView.hasVerticalScroller = contentHeight > visibleHeight
        scrollView.autohidesScrollers = true
        scrollView.borderType = .bezelBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .textBackgroundColor
        scrollView.documentView = documentView

        return (scrollView, checkboxes)
    }

    private static func presentAlert(
        _ alert: NSAlert,
        in window: NSWindow?,
        handler: @escaping @MainActor (NSApplication.ModalResponse) -> Void
    ) {
        if let window {
            alert.beginSheetModal(for: window) { response in
                Task { @MainActor in
                    handler(response)
                }
            }
        } else {
            handler(alert.runModal())
        }
    }
}

private final class FlippedChecklistView: NSView {
    override var isFlipped: Bool { true }
}
