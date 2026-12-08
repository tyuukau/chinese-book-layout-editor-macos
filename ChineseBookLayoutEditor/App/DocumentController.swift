import AppKit

@MainActor
final class DocumentController: NSDocumentController {
    override var defaultType: String? {
        "com.tyuukau.ctex"
    }

    @objc func openProjectFolder(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Open Project"
        panel.message = "Select a .ctex book project folder"

        guard panel.runModal() == .OK, let folderURL = panel.url else { return }

        let mainCtexURL = folderURL.appendingPathComponent("main.ctex")
        let targetURL: URL?
        if FileManager.default.fileExists(atPath: mainCtexURL.path) {
            targetURL = mainCtexURL
        } else {
            targetURL = findFirstCtexFile(in: folderURL)
        }

        if let targetURL {
            openDocument(withContentsOf: targetURL, display: true) { document, _, error in
                if let ctexDoc = document as? CtexDocument {
                    ctexDoc.state.setProjectRoot(folderURL)
                } else if let error {
                    NSApp.presentError(error)
                }
            }
        } else {
            let alert = NSAlert()
            alert.messageText = "No .ctex Files Found"
            alert.informativeText = "The selected folder does not contain a main.ctex or any .ctex files."
            alert.runModal()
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

        for case let fileURL as URL in enumerator where fileURL.pathExtension.lowercased() == "ctex" {
            return fileURL
        }
        return nil
    }
}
