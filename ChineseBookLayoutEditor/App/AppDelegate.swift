import AppKit
import Darwin

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation, NSMenuDelegate {
    private var documentController: DocumentController?
    private var recentMenuDelegate: RecentMenuDelegate?
    private weak var fileMenu: NSMenu?
    private weak var openRecentItem: NSMenuItem?
    private weak var closeTabOrWindowItem: NSMenuItem?
    private weak var closeWindowItem: NSMenuItem?

    static func main() {
        // Prevent broken-pipe writes to a terminated/restarted render-worker from killing the app.
        signal(SIGPIPE, SIG_IGN)
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        documentController = DocumentController()
        NSApp.appearance = AppSettings.shared.appearanceMode.nsAppearance
        NSApp.mainMenu = buildMainMenu()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        pruneDuplicateOpenRecentItems()
        let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        if !isRunningTests {
            if AppSettings.shared.showsWelcomeOnLaunch,
               NSDocumentController.shared.documents.isEmpty {
                WelcomeWindowController.shared.show()
            }
            PreviewPDFCoordinator.scheduleStartupTempCleanup()
            Task.detached(priority: .utility) {
                async let jsWarm: Void = WoodblockJSEngine.shared.warmUp()
                async let workerWarm: Void = NativeRenderWorkerClient.shared.warmUp(engineRoot: nil)
                _ = await (jsWarm, workerWarm)
            }
        }
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag && NSDocumentController.shared.documents.isEmpty {
            WelcomeWindowController.shared.show()
            return false
        }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        NativeRenderWorkerClient.shared.terminateImmediately()
    }

    @objc func showAboutPanel(_ sender: Any?) {
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Woodblock"
        ])
    }

    @objc func showSettings(_ sender: Any?) {
        SettingsWindowController.shared.show()
    }

    @objc func showWelcomeWindow(_ sender: Any?) {
        WelcomeWindowController.shared.show()
    }

    @objc func closeActiveTabOrWindow(_ sender: Any?) {
        guard let keyWindow = NSApp.keyWindow else { return }
        if let docWC = keyWindow.windowController as? DocumentWindowController {
            docWC.closeTabOrWindow(sender)
        } else {
            keyWindow.performClose(sender)
        }
    }

    @objc func closeActiveWindow(_ sender: Any?) {
        NSApp.keyWindow?.performClose(sender)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === fileMenu else { return }
        pruneDuplicateOpenRecentItems()
        updateCloseMenuItems(for: NSApp.keyWindow)
    }

    func updateCloseMenuItems(for keyWindow: NSWindow?) {
        let hasMultipleTabs = (keyWindow?.windowController as? DocumentWindowController)?.hasMultipleOpenTabs == true
        closeTabOrWindowItem?.title = hasMultipleTabs ? "Close Tab" : "Close Window"
        closeWindowItem?.isHidden = !hasMultipleTabs
    }

    private func pruneDuplicateOpenRecentItems() {
        guard let fileMenu else { return }
        for item in fileMenu.items where item !== openRecentItem {
            let isBasicOpenRecent = item.title == "Open Recent"
                || item.submenu?.items.contains(where: { $0.action == #selector(NSDocumentController.clearRecentDocuments(_:)) }) == true
            if isBasicOpenRecent {
                fileMenu.removeItem(item)
            }
        }
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(closeActiveTabOrWindow(_:)) {
            return NSApp.keyWindow?.styleMask.contains(.closable) == true
        }
        if menuItem.action == #selector(closeActiveWindow(_:)) {
            return (NSApp.keyWindow?.windowController as? DocumentWindowController)?.hasMultipleOpenTabs == true
        }
        return true
    }

    // MARK: - Main Menu

    func buildMainMenu() -> NSMenu {
        let mainMenu = NSMenu()
        mainMenu.addItem(buildAppMenuItem())
        mainMenu.addItem(buildFileMenuItem())
        mainMenu.addItem(buildEditMenuItem())
        mainMenu.addItem(buildViewMenuItem())
        mainMenu.addItem(buildWindowMenuItem())
        mainMenu.addItem(buildHelpMenuItem())
        return mainMenu
    }

    private func buildAppMenuItem() -> NSMenuItem {
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "Woodblock")
        appMenu.addItem(withTitle: "About Woodblock", action: #selector(showAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Settings…", action: #selector(showSettings(_:)), keyEquivalent: ",")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Woodblock", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthersItem = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthersItem.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Woodblock", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        return appMenuItem
    }

    private func buildFileMenuItem() -> NSMenuItem {
        let fileMenuItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")
        fileMenu.delegate = self
        self.fileMenu = fileMenu
        fileMenu.addItem(withTitle: "New", action: #selector(NSDocumentController.newDocument(_:)), keyEquivalent: "n")
        let newProjectItem = fileMenu.addItem(withTitle: "New Project…", action: #selector(DocumentController.createNewProject(_:)), keyEquivalent: "n")
        newProjectItem.keyEquivalentModifierMask = [.command, .shift]
        let newFileInProjectItem = fileMenu.addItem(withTitle: "New File in Project", action: #selector(DocumentWindowController.newFileInProject(_:)), keyEquivalent: "n")
        newFileInProjectItem.keyEquivalentModifierMask = [.command, .option]
        fileMenu.addItem(withTitle: "Open…", action: #selector(NSDocumentController.openDocument(_:)), keyEquivalent: "o")
        let openProjectItem = fileMenu.addItem(withTitle: "Open Project Folder…", action: #selector(DocumentController.openProjectFolder(_:)), keyEquivalent: "o")
        openProjectItem.keyEquivalentModifierMask = [.command, .shift]

        let openRecentItem = NSMenuItem(title: "Open Recent", action: nil, keyEquivalent: "")
        let openRecentMenu = NSMenu(title: "Open Recent")
        let recentDelegate = RecentMenuDelegate(
            store: .shared,
            onOpenFolder: { [weak self] url in
                self?.documentController?.openProjectFolder(at: url)
            },
            onOpenFile: { [weak self] url in
                self?.documentController?.openRecentFile(at: url)
            },
            onClear: { [weak self] in
                self?.documentController?.clearRecentDocuments(nil)
            }
        )
        recentMenuDelegate = recentDelegate
        openRecentMenu.delegate = recentDelegate
        openRecentItem.submenu = openRecentMenu
        fileMenu.addItem(openRecentItem)
        self.openRecentItem = openRecentItem

        fileMenu.addItem(.separator())
        let closeTabOrWindowItem = fileMenu.addItem(withTitle: "Close Window", action: #selector(closeActiveTabOrWindow(_:)), keyEquivalent: "w")
        closeTabOrWindowItem.target = self
        self.closeTabOrWindowItem = closeTabOrWindowItem
        let closeWindowItem = fileMenu.addItem(withTitle: "Close Window", action: #selector(closeActiveWindow(_:)), keyEquivalent: "w")
        closeWindowItem.keyEquivalentModifierMask = [.command, .shift]
        closeWindowItem.target = self
        closeWindowItem.isHidden = true
        self.closeWindowItem = closeWindowItem
        let closeOtherTabsItem = fileMenu.addItem(withTitle: "Close Other Tabs", action: #selector(DocumentWindowController.closeOtherTabs(_:)), keyEquivalent: "w")
        closeOtherTabsItem.keyEquivalentModifierMask = [.command, .option]
        fileMenu.addItem(withTitle: "Close Saved Tabs", action: #selector(DocumentWindowController.closeSavedTabs(_:)), keyEquivalent: "")
        fileMenu.addItem(withTitle: "Close All Tabs", action: #selector(DocumentWindowController.closeAllTabs(_:)), keyEquivalent: "")
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: "Save", action: #selector(NSDocument.save(_:)), keyEquivalent: "s")
        let saveAllItem = fileMenu.addItem(withTitle: "Save All", action: #selector(DocumentWindowController.saveAllDocuments(_:)), keyEquivalent: "s")
        saveAllItem.keyEquivalentModifierMask = [.command, .option]
        let saveAsItem = fileMenu.addItem(withTitle: "Save As…", action: #selector(NSDocument.saveAs(_:)), keyEquivalent: "s")
        saveAsItem.keyEquivalentModifierMask = [.command, .shift]
        fileMenu.addItem(withTitle: "Revert to Saved", action: #selector(NSDocument.revertToSaved(_:)), keyEquivalent: "")
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: "Reveal in Finder", action: #selector(DocumentWindowController.revealActiveFileInFinder(_:)), keyEquivalent: "")
        let exportPDFItem = fileMenu.addItem(withTitle: "Export PDF…", action: #selector(DocumentWindowController.exportPDF(_:)), keyEquivalent: "e")
        exportPDFItem.keyEquivalentModifierMask = [.command, .shift]
        fileMenuItem.submenu = fileMenu
        return fileMenuItem
    }

    private func buildEditMenuItem() -> NSMenuItem {
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Toggle Comment", action: #selector(DocumentWindowController.toggleComment(_:)), keyEquivalent: "/")
        editMenu.addItem(.separator())
        editMenu.addItem(buildFindSubmenuItem())
        editMenuItem.submenu = editMenu
        return editMenuItem
    }

    private func buildFindSubmenuItem() -> NSMenuItem {
        let findMenuItem = NSMenuItem(title: "Find", action: nil, keyEquivalent: "")
        let findMenu = NSMenu(title: "Find")

        func addFindItem(
            _ title: String,
            action: TextFinder.Action,
            keyEquivalent: String = "",
            modifiers: NSEvent.ModifierFlags = [.command]
        ) {
            let item = findMenu.addItem(
                withTitle: title,
                action: #selector(TextFinderClient.performEditorTextFinderAction(_:)),
                keyEquivalent: keyEquivalent
            )
            item.tag = action.rawValue
            if !keyEquivalent.isEmpty {
                item.keyEquivalentModifierMask = modifiers
            }
        }

        addFindItem("Find…", action: .showFindInterface, keyEquivalent: "f")
        let findInProjectItem = findMenu.addItem(
            withTitle: "Find in Project…",
            action: #selector(DocumentWindowController.findInProject(_:)),
            keyEquivalent: "f"
        )
        findInProjectItem.keyEquivalentModifierMask = [.command, .shift]
        findMenu.addItem(.separator())
        addFindItem("Find Next", action: .nextMatch, keyEquivalent: "g")
        addFindItem("Find Previous", action: .previousMatch, keyEquivalent: "g", modifiers: [.command, .shift])
        addFindItem("Find All", action: .findAll)
        addFindItem("Select All Find Matches", action: .selectAll)
        findMenu.addItem(.separator())
        addFindItem("Highlight All", action: .highlight)
        addFindItem("Unhighlight", action: .unhighlight)
        findMenu.addItem(.separator())
        addFindItem("Use Selection for Find", action: .setSearchString, keyEquivalent: "e")
        addFindItem("Use Selection for Replace", action: .setReplaceString)
        findMenu.addItem(withTitle: "Jump to Selection", action: #selector(NSTextView.centerSelectionInVisibleArea(_:)), keyEquivalent: "j")
        findMenu.addItem(.separator())
        addFindItem("Replace", action: .replace)
        addFindItem("Replace and Find", action: .replaceAndFind)
        addFindItem("Replace All", action: .replaceAll)

        findMenuItem.submenu = findMenu
        return findMenuItem
    }

    private func buildViewMenuItem() -> NSMenuItem {
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: "View")
        let toggleSidebarItem = viewMenu.addItem(withTitle: "Hide Sidebar", action: #selector(DocumentWindowController.toggleSidebar(_:)), keyEquivalent: "s")
        toggleSidebarItem.keyEquivalentModifierMask = [.command, .control]
        let togglePreviewItem = viewMenu.addItem(withTitle: "Hide Preview", action: #selector(DocumentWindowController.togglePreview(_:)), keyEquivalent: "p")
        togglePreviewItem.keyEquivalentModifierMask = [.command, .option]
        let toggleToolbarItem = viewMenu.addItem(withTitle: "Hide Toolbar", action: #selector(DocumentWindowController.toggleToolbar(_:)), keyEquivalent: "t")
        toggleToolbarItem.keyEquivalentModifierMask = [.command, .option]
        viewMenu.addItem(withTitle: "Customize Toolbar…", action: #selector(NSWindow.runToolbarCustomizationPalette(_:)), keyEquivalent: "")
        viewMenu.addItem(.separator())
        viewMenu.addItem(withTitle: "Render Preview", action: #selector(DocumentWindowController.renderPreview(_:)), keyEquivalent: "r")
        let goToPreviewItem = viewMenu.addItem(withTitle: "Go to Preview", action: #selector(DocumentWindowController.goToPreview(_:)), keyEquivalent: "p")
        goToPreviewItem.keyEquivalentModifierMask = [.command, .shift]
        let previewZoomInItem = viewMenu.addItem(withTitle: "Preview Zoom In", action: #selector(DocumentWindowController.zoomInPreview(_:)), keyEquivalent: "=")
        previewZoomInItem.keyEquivalentModifierMask = [.command, .option]
        let previewZoomOutItem = viewMenu.addItem(withTitle: "Preview Zoom Out", action: #selector(DocumentWindowController.zoomOutPreview(_:)), keyEquivalent: "-")
        previewZoomOutItem.keyEquivalentModifierMask = [.command, .option]
        let previewActualSizeItem = viewMenu.addItem(withTitle: "Preview Actual Size", action: #selector(DocumentWindowController.resetPreviewZoom(_:)), keyEquivalent: "0")
        previewActualSizeItem.keyEquivalentModifierMask = [.command, .option]
        let previewFitWidthItem = viewMenu.addItem(withTitle: "Preview Fit Width", action: #selector(DocumentWindowController.fitPreviewToWidth(_:)), keyEquivalent: "9")
        previewFitWidthItem.keyEquivalentModifierMask = [.command, .option]
        let toggleDebugOverlaysItem = viewMenu.addItem(withTitle: "Show Debug Overlays", action: #selector(DocumentWindowController.togglePreviewDebugOverlays(_:)), keyEquivalent: "d")
        toggleDebugOverlaysItem.keyEquivalentModifierMask = [.command, .option, .shift]
        viewMenu.addItem(.separator())
        viewMenu.addItem(buildCodeFoldingSubmenuItem())
        viewMenu.addItem(.separator())
        let fullScreenItem = viewMenu.addItem(withTitle: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullScreenItem.keyEquivalentModifierMask = [.command, .control]
        viewMenuItem.submenu = viewMenu
        return viewMenuItem
    }

    private func buildCodeFoldingSubmenuItem() -> NSMenuItem {
        let foldingMenuItem = NSMenuItem(title: "Code Folding", action: nil, keyEquivalent: "")
        let foldingMenu = NSMenu(title: "Code Folding")
        let foldItem = foldingMenu.addItem(withTitle: "Fold", action: #selector(DocumentWindowController.foldCurrentBlock(_:)), keyEquivalent: "[")
        foldItem.keyEquivalentModifierMask = [.command, .option]
        let unfoldItem = foldingMenu.addItem(withTitle: "Unfold", action: #selector(DocumentWindowController.unfoldCurrentBlock(_:)), keyEquivalent: "]")
        unfoldItem.keyEquivalentModifierMask = [.command, .option]
        foldingMenu.addItem(.separator())
        let foldAllItem = foldingMenu.addItem(withTitle: "Fold All", action: #selector(DocumentWindowController.foldAllBlocks(_:)), keyEquivalent: "[")
        foldAllItem.keyEquivalentModifierMask = [.command, .option, .shift]
        let unfoldAllItem = foldingMenu.addItem(withTitle: "Unfold All", action: #selector(DocumentWindowController.unfoldAllBlocks(_:)), keyEquivalent: "]")
        unfoldAllItem.keyEquivalentModifierMask = [.command, .option, .shift]
        foldingMenuItem.submenu = foldingMenu
        return foldingMenuItem
    }

    private func buildWindowMenuItem() -> NSMenuItem {
        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        let welcomeItem = windowMenu.addItem(withTitle: "Welcome to Woodblock", action: #selector(showWelcomeWindow(_:)), keyEquivalent: "1")
        welcomeItem.keyEquivalentModifierMask = [.command, .shift]
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        let prevTabItem = windowMenu.addItem(withTitle: "Show Previous Tab", action: #selector(DocumentWindowController.selectPreviousTab(_:)), keyEquivalent: "[")
        prevTabItem.keyEquivalentModifierMask = [.command, .shift]
        let nextTabItem = windowMenu.addItem(withTitle: "Show Next Tab", action: #selector(DocumentWindowController.selectNextTab(_:)), keyEquivalent: "]")
        nextTabItem.keyEquivalentModifierMask = [.command, .shift]
        let selectTabMenuItem = NSMenuItem(title: "Select Tab", action: nil, keyEquivalent: "")
        let selectTabMenu = NSMenu(title: "Select Tab")
        for idx in 1...8 {
            let item = selectTabMenu.addItem(
                withTitle: "Tab \(idx)",
                action: #selector(DocumentWindowController.selectTabByIndex(_:)),
                keyEquivalent: "\(idx)"
            )
            item.keyEquivalentModifierMask = [.command]
            item.tag = idx
        }
        let lastTabItem = selectTabMenu.addItem(
            withTitle: "Last Tab",
            action: #selector(DocumentWindowController.selectTabByIndex(_:)),
            keyEquivalent: "9"
        )
        lastTabItem.keyEquivalentModifierMask = [.command]
        lastTabItem.tag = 9
        selectTabMenuItem.submenu = selectTabMenu
        windowMenu.addItem(selectTabMenuItem)
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: "Bring All to Front", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        windowMenuItem.submenu = windowMenu
        NSApp.windowsMenu = windowMenu
        return windowMenuItem
    }

    private func buildHelpMenuItem() -> NSMenuItem {
        let helpMenuItem = NSMenuItem()
        let helpMenu = NSMenu(title: "Help")
        helpMenuItem.submenu = helpMenu
        NSApp.helpMenu = helpMenu
        return helpMenuItem
    }
}
