import AppKit
import UniformTypeIdentifiers

@MainActor
final class DocumentController: NSDocumentController {
    private var suppressedRecentFileURLs: Set<URL> = []

    override var defaultType: String? {
        "com.tyuukau.ctex"
    }

    override func addDocument(_ document: NSDocument) {
        super.addDocument(document)
        WelcomeWindowController.dismissIfLoaded()
    }

    override func noteNewRecentDocumentURL(_ url: URL) {
        super.noteNewRecentDocumentURL(url)
        let canonical = ProjectFileService.canonicalURL(url)
        if suppressedRecentFileURLs.contains(canonical) {
            return
        }
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: canonical.path, isDirectory: &isDirectory), isDirectory.boolValue {
            RecentItemsStore.shared.recordFolder(canonical)
        } else {
            RecentItemsStore.shared.recordFile(canonical)
        }
    }

    override func clearRecentDocuments(_ sender: Any?) {
        super.clearRecentDocuments(sender)
        RecentItemsStore.shared.clearAll()
    }

    @objc func openFileOrProject(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if let ctexType = UTType("com.tyuukau.ctex") {
            panel.allowedContentTypes = [ctexType, .folder]
        }
        panel.prompt = "Open"
        panel.message = "Select a .ctex file or book project folder"

        guard panel.runModal() == .OK, let selectedURL = panel.url else { return }

        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: selectedURL.path, isDirectory: &isDirectory), isDirectory.boolValue {
            openProjectFolder(at: selectedURL)
        } else {
            openRecentFile(at: selectedURL)
        }
    }

    @objc func createNewProject(_ sender: Any?) {
        let panel = NSSavePanel()
        panel.title = "New Project"
        panel.prompt = "Create"
        panel.message = "Choose a name and location for the new .ctex book project folder"
        panel.nameFieldLabel = "Project Name:"
        panel.nameFieldStringValue = "Untitled Project"
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let folderURL = panel.url else { return }

        do {
            _ = try createNewProject(at: folderURL)
            openProjectFolder(at: folderURL)
        } catch {
            NSApp.presentError(error)
        }
    }

    @discardableResult
    func createNewProject(at folderURL: URL) throws -> URL {
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        let mainCtexURL = folderURL.appendingPathComponent("main.ctex")
        if !FileManager.default.fileExists(atPath: mainCtexURL.path) {
            try CtexDocumentState.defaultTemplate.write(to: mainCtexURL, atomically: true, encoding: .utf8)
        }
        return mainCtexURL
    }

    @objc func openProjectFolder(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Open Project"
        panel.message = "Select a .ctex book project folder"

        guard panel.runModal() == .OK, let folderURL = panel.url else { return }
        openProjectFolder(at: folderURL)
    }

    func openProjectFolder(at folderURL: URL, completion: (@MainActor (Bool) -> Void)? = nil) {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: folderURL.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            RecentItemsStore.shared.removeFolder(folderURL)
            let alert = NSAlert()
            alert.messageText = "Folder Not Found"
            alert.informativeText = "The project folder “\(folderURL.lastPathComponent)” could not be found."
            alert.runModal()
            completion?(false)
            return
        }

        let mainCtexURL = folderURL.appendingPathComponent("main.ctex")
        let targetURL: URL?
        if FileManager.default.fileExists(atPath: mainCtexURL.path) {
            targetURL = mainCtexURL
        } else {
            targetURL = findFirstCtexFile(in: folderURL)
        }

        guard let targetURL else {
            let alert = NSAlert()
            alert.messageText = "No .ctex Files Found"
            alert.informativeText = "The selected folder does not contain a main.ctex or any .ctex files."
            alert.runModal()
            completion?(false)
            return
        }

        let canonicalTargetURL = ProjectFileService.canonicalURL(targetURL)
        suppressedRecentFileURLs.insert(canonicalTargetURL)
        openDocument(withContentsOf: targetURL, display: true) { [weak self] document, _, error in
            Task { @MainActor in
                self?.suppressedRecentFileURLs.remove(canonicalTargetURL)
                if let ctexDoc = document as? CtexDocument {
                    ctexDoc.state.setProjectRoot(folderURL)
                    RecentItemsStore.shared.recordFolder(folderURL)
                    WelcomeWindowController.dismissIfLoaded()
                    completion?(true)
                } else {
                    if let error {
                        NSApp.presentError(error)
                    }
                    completion?(false)
                }
            }
        }
    }

    func openRecentFile(at fileURL: URL, completion: (@MainActor (Bool) -> Void)? = nil) {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            RecentItemsStore.shared.removeFile(fileURL)
            let alert = NSAlert()
            alert.messageText = "File Not Found"
            alert.informativeText = "The file “\(fileURL.lastPathComponent)” could not be found."
            alert.runModal()
            completion?(false)
            return
        }

        openDocument(withContentsOf: fileURL, display: true) { document, _, error in
            Task { @MainActor in
                if document != nil {
                    RecentItemsStore.shared.recordFile(fileURL)
                    WelcomeWindowController.shared.dismiss()
                    completion?(true)
                } else {
                    if let error {
                        NSApp.presentError(error)
                    }
                    completion?(false)
                }
            }
        }
    }

    private func findFirstCtexFile(in folderURL: URL) -> URL? {
        guard let enumerator = FileManager.default.enumerator(
            at: folderURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }

        var candidates: [URL] = []
        for case let fileURL as URL in enumerator where fileURL.pathExtension.lowercased() == "ctex" {
            let isRegular = (try? fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) ?? false
            if isRegular {
                candidates.append(fileURL)
            }
        }
        return candidates.min {
            $0.path.localizedStandardCompare($1.path) == .orderedAscending
        }
    }
}
