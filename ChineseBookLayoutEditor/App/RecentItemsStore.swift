import AppKit
import Foundation
import Observation

@Observable
@MainActor
final class RecentItemsStore {
    static let shared = RecentItemsStore()
    static let defaultMaxItems = 10

    private enum Keys {
        static let recentFolders = "recent.projectFolders"
        static let recentFiles = "recent.documentFiles"
    }

    private let userDefaults: UserDefaults
    private let maxItems: Int
    private let fileExists: (URL) -> Bool

    private(set) var recentFolders: [URL] = []
    private(set) var recentFiles: [URL] = []

    init(
        userDefaults: UserDefaults = .standard,
        maxItems: Int = defaultMaxItems,
        fileExists: @escaping (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }
    ) {
        self.userDefaults = userDefaults
        self.maxItems = max(1, maxItems)
        self.fileExists = fileExists
        self.recentFolders = Self.loadURLs(forKey: Keys.recentFolders, from: userDefaults, isDirectory: true)
        self.recentFiles = Self.loadURLs(forKey: Keys.recentFiles, from: userDefaults, isDirectory: false)
    }

    var existingRecentFolders: [URL] {
        recentFolders.filter(fileExists)
    }

    var existingRecentFiles: [URL] {
        recentFiles.filter(fileExists)
    }

    var hasAnyExistingItems: Bool {
        !existingRecentFolders.isEmpty || !existingRecentFiles.isEmpty
    }

    func recordFolder(_ url: URL) {
        let canonical = ProjectFileService.canonicalURL(url)
        recentFolders.removeAll { ProjectFileService.canonicalURL($0) == canonical }
        recentFolders.insert(canonical, at: 0)
        if recentFolders.count > maxItems {
            recentFolders = Array(recentFolders.prefix(maxItems))
        }
        persistFolders()
    }

    func recordFile(_ url: URL) {
        let canonical = ProjectFileService.canonicalURL(url)
        recentFiles.removeAll { ProjectFileService.canonicalURL($0) == canonical }
        recentFiles.insert(canonical, at: 0)
        if recentFiles.count > maxItems {
            recentFiles = Array(recentFiles.prefix(maxItems))
        }
        persistFiles()
    }

    func removeFolder(_ url: URL) {
        let canonical = ProjectFileService.canonicalURL(url)
        let originalCount = recentFolders.count
        recentFolders.removeAll { ProjectFileService.canonicalURL($0) == canonical }
        if recentFolders.count != originalCount {
            persistFolders()
        }
    }

    func removeFile(_ url: URL) {
        let canonical = ProjectFileService.canonicalURL(url)
        let originalCount = recentFiles.count
        recentFiles.removeAll { ProjectFileService.canonicalURL($0) == canonical }
        if recentFiles.count != originalCount {
            persistFiles()
        }
    }

    func pruneMissing() {
        let filteredFolders = recentFolders.filter(fileExists)
        if filteredFolders.count != recentFolders.count {
            recentFolders = filteredFolders
            persistFolders()
        }
        let filteredFiles = recentFiles.filter(fileExists)
        if filteredFiles.count != recentFiles.count {
            recentFiles = filteredFiles
            persistFiles()
        }
    }

    func clearAll() {
        recentFolders.removeAll()
        recentFiles.removeAll()
        persistFolders()
        persistFiles()
    }

    static func abbreviatedPath(for url: URL) -> String {
        let path = url.standardizedFileURL.path
        let home = NSHomeDirectory()
        if path == home {
            return "~"
        }
        if path.hasPrefix(home + "/") {
            return "~" + String(path.dropFirst(home.count))
        }
        return path
    }

    static func disambiguatedMenuTitles(for urls: [URL]) -> [String] {
        var counts: [String: Int] = [:]
        for url in urls {
            counts[url.lastPathComponent, default: 0] += 1
        }
        return urls.map { url in
            let name = url.lastPathComponent
            if (counts[name] ?? 0) > 1 {
                let parentName = url.deletingLastPathComponent().lastPathComponent
                if !parentName.isEmpty && parentName != "/" {
                    return "\(name) — \(parentName)"
                }
            }
            return name
        }
    }

    private func persistFolders() {
        userDefaults.set(recentFolders.map(\.path), forKey: Keys.recentFolders)
    }

    private func persistFiles() {
        userDefaults.set(recentFiles.map(\.path), forKey: Keys.recentFiles)
    }

    private static func loadURLs(forKey key: String, from defaults: UserDefaults, isDirectory: Bool) -> [URL] {
        guard let paths = defaults.stringArray(forKey: key) else { return [] }
        var seen = Set<URL>()
        var result: [URL] = []
        for path in paths where !path.isEmpty {
            let url = ProjectFileService.canonicalURL(URL(fileURLWithPath: path, isDirectory: isDirectory))
            if seen.insert(url).inserted {
                result.append(url)
            }
        }
        return result
    }
}

@MainActor
final class RecentMenuDelegate: NSObject, NSMenuDelegate {
    private let store: RecentItemsStore
    private let onOpenFolder: (URL) -> Void
    private let onOpenFile: (URL) -> Void
    private let onClear: () -> Void

    init(
        store: RecentItemsStore = .shared,
        onOpenFolder: @escaping (URL) -> Void,
        onOpenFile: @escaping (URL) -> Void,
        onClear: @escaping () -> Void
    ) {
        self.store = store
        self.onOpenFolder = onOpenFolder
        self.onOpenFile = onOpenFile
        self.onClear = onClear
        super.init()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.autoenablesItems = false

        let folders = store.existingRecentFolders
        let files = store.existingRecentFiles
        let hasAny = !folders.isEmpty || !files.isEmpty

        if !hasAny {
            let emptyItem = NSMenuItem(title: "No Recent Items", action: nil, keyEquivalent: "")
            emptyItem.isEnabled = false
            menu.addItem(emptyItem)
        } else {
            if !folders.isEmpty {
                menu.addItem(NSMenuItem.sectionHeader(title: "Recent Folders"))
                let titles = RecentItemsStore.disambiguatedMenuTitles(for: folders)
                for (url, title) in zip(folders, titles) {
                    let item = NSMenuItem(
                        title: title,
                        action: #selector(openRecentFolderItem(_:)),
                        keyEquivalent: ""
                    )
                    item.target = self
                    item.representedObject = url
                    item.toolTip = RecentItemsStore.abbreviatedPath(for: url)
                    let icon = NSWorkspace.shared.icon(forFile: url.path)
                    icon.size = NSSize(width: 16, height: 16)
                    item.image = icon
                    menu.addItem(item)
                }
            }

            if !folders.isEmpty && !files.isEmpty {
                menu.addItem(.separator())
            }

            if !files.isEmpty {
                menu.addItem(NSMenuItem.sectionHeader(title: "Recent Files"))
                let titles = RecentItemsStore.disambiguatedMenuTitles(for: files)
                for (url, title) in zip(files, titles) {
                    let item = NSMenuItem(
                        title: title,
                        action: #selector(openRecentFileItem(_:)),
                        keyEquivalent: ""
                    )
                    item.target = self
                    item.representedObject = url
                    item.toolTip = RecentItemsStore.abbreviatedPath(for: url)
                    let icon = NSWorkspace.shared.icon(forFile: url.path)
                    icon.size = NSSize(width: 16, height: 16)
                    item.image = icon
                    menu.addItem(item)
                }
            }
        }

        menu.addItem(.separator())
        let clearItem = NSMenuItem(
            title: "Clear Menu",
            action: #selector(clearRecentItems(_:)),
            keyEquivalent: ""
        )
        clearItem.target = self
        clearItem.isEnabled = hasAny
        menu.addItem(clearItem)
    }

    @objc private func openRecentFolderItem(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        onOpenFolder(url)
    }

    @objc private func openRecentFileItem(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        onOpenFile(url)
    }

    @objc private func clearRecentItems(_ sender: Any?) {
        onClear()
    }
}
