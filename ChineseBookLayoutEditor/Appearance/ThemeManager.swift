import AppKit
import Foundation
import Observation
import os

struct ThemeState: Equatable, Sendable {
    var name: String
    var isBundled: Bool
    var isCustomized: Bool

    var isRestorable: Bool {
        isBundled && isCustomized
    }
}

enum ThemeManagerError: LocalizedError {
    case invalidName(String)
    case duplicateName(String)
    case cannotDeleteBundled(String)
    case invalidThemeFile(URL)

    var errorDescription: String? {
        switch self {
        case .invalidName(let name):
            "“\(name)” is not a valid theme name."
        case .duplicateName(let name):
            "A theme named “\(name)” already exists."
        case .cannotDeleteBundled(let name):
            "Bundled theme “\(name)” cannot be deleted."
        case .invalidThemeFile(let url):
            "“\(url.lastPathComponent)” is not a valid theme file."
        }
    }
}

@Observable
@MainActor
final class ThemeManager {
    static let shared = ThemeManager()

    private(set) var bundledThemeNames: [String] = []
    private(set) var themeNames: [String] = []
    private(set) var revision: Int = 0
    private var cachedThemes: [String: Theme] = [:]

    private init() {
        loadAvailableThemes()
    }

    func reloadThemes() {
        cachedThemes.removeAll()
        loadAvailableThemes()
        revision += 1
    }

    private func loadAvailableThemes() {
        let inThemesDir = Bundle.main.urls(forResourcesWithExtension: "theme", subdirectory: "Themes") ?? []
        let bundledURLs = inThemesDir.isEmpty
            ? (Bundle.main.urls(forResourcesWithExtension: "theme", subdirectory: nil) ?? [])
            : inThemesDir
        let bundled = bundledURLs
            .map { $0.deletingPathExtension().lastPathComponent }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        self.bundledThemeNames = bundled

        var combined = Set(bundled)
        if let userDir = userThemesDirectoryURL(),
           let userURLs = try? FileManager.default.contentsOfDirectory(at: userDir, includingPropertiesForKeys: nil) {
            for url in userURLs where url.pathExtension == "theme" {
                combined.insert(url.deletingPathExtension().lastPathComponent)
            }
        }
        self.themeNames = combined.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    func state(of name: String) -> ThemeState? {
        guard themeNames.contains(name) else { return nil }
        let isBundled = bundledThemeNames.contains(name)
        let isCustomized = userThemeFileURL(for: name) != nil
        return ThemeState(name: name, isBundled: isBundled, isCustomized: isCustomized)
    }

    func userThemeFileURL(for name: String) -> URL? {
        guard let url = userThemeURL(for: name),
              FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        return url
    }

    private static let logger = Logger(subsystem: "com.tyuukau.ChineseBookLayoutEditor", category: "ThemeManager")

    func theme(named name: String) -> Theme {
        if let cached = cachedThemes[name] {
            return cached
        }
        if let userURL = userThemeURL(for: name),
           FileManager.default.fileExists(atPath: userURL.path) {
            do {
                let data = try Data(contentsOf: userURL)
                let decoded = try JSONDecoder().decode(Theme.self, from: data)
                cachedThemes[name] = decoded
                return decoded
            } catch {
                Self.logger.error("Failed to load user theme '\(name, privacy: .public)': \(error.localizedDescription, privacy: .public)")
            }
        }
        if let bundledURL = bundledThemeURL(for: name) {
            do {
                let data = try Data(contentsOf: bundledURL)
                let decoded = try JSONDecoder().decode(Theme.self, from: data)
                cachedThemes[name] = decoded
                return decoded
            } catch {
                Self.logger.error("Failed to load bundled theme '\(name, privacy: .public)': \(error.localizedDescription, privacy: .public)")
            }
        }
        return Theme()
    }

    func save(theme: Theme, name: String) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !trimmed.contains("/"),
              !trimmed.contains("\\"),
              !trimmed.contains(":"),
              trimmed != ".",
              trimmed != ".." else {
            throw ThemeManagerError.invalidName(name)
        }
        guard let dir = userThemesDirectoryURL() else { return }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("\(trimmed).theme")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(theme)
        try data.write(to: url, options: .atomic)
        cachedThemes[trimmed] = theme
        if !themeNames.contains(trimmed) {
            themeNames.append(trimmed)
            themeNames.sort { $0.localizedStandardCompare($1) == .orderedAscending }
        }
        revision += 1
    }

    @discardableResult
    func createUntitledTheme() throws -> String {
        let name = uniqueThemeName(base: "Untitled")
        try save(theme: Theme(), name: name)
        return name
    }

    @discardableResult
    func duplicate(themeNamed sourceName: String) throws -> String {
        let source = theme(named: sourceName)
        let candidate = uniqueThemeName(base: "\(sourceName) Copy")
        try save(theme: source, name: candidate)
        return candidate
    }

    @discardableResult
    func rename(themeNamed oldName: String, to rawNewName: String) throws -> String {
        let newName = rawNewName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !newName.isEmpty, !newName.contains("/"), !newName.contains(":") else {
            throw ThemeManagerError.invalidName(rawNewName)
        }
        if newName == oldName {
            return oldName
        }
        guard !themeNames.contains(where: { $0.caseInsensitiveCompare(newName) == .orderedSame }) else {
            throw ThemeManagerError.duplicateName(newName)
        }
        guard !bundledThemeNames.contains(oldName),
              let oldURL = userThemeFileURL(for: oldName),
              let newURL = userThemeURL(for: newName) else {
            throw ThemeManagerError.invalidName(oldName)
        }

        try FileManager.default.moveItem(at: oldURL, to: newURL)
        if let cached = cachedThemes.removeValue(forKey: oldName) {
            cachedThemes[newName] = cached
        }
        loadAvailableThemes()
        if AppSettings.shared.themeName == oldName {
            AppSettings.shared.themeName = newName
        }
        revision += 1
        return newName
    }

    func remove(themeNamed name: String) throws {
        guard !bundledThemeNames.contains(name) else {
            throw ThemeManagerError.cannotDeleteBundled(name)
        }
        if let url = userThemeFileURL(for: name) {
            try FileManager.default.removeItem(at: url)
        }
        cachedThemes.removeValue(forKey: name)
        loadAvailableThemes()
        if AppSettings.shared.themeName == name {
            AppSettings.shared.themeName = "Classic"
            AppSettings.shared.pinsThemeAppearance = false
        }
        revision += 1
    }

    func restore(themeNamed name: String) throws {
        guard bundledThemeNames.contains(name) else { return }
        if let url = userThemeFileURL(for: name) {
            try FileManager.default.removeItem(at: url)
        }
        cachedThemes.removeValue(forKey: name)
        loadAvailableThemes()
        revision += 1
    }

    @discardableResult
    func importTheme(from url: URL, overwrite: Bool = false) throws -> String {
        let data = try Data(contentsOf: url)
        guard let decoded = try? JSONDecoder().decode(Theme.self, from: data) else {
            throw ThemeManagerError.invalidThemeFile(url)
        }
        let baseName = url.deletingPathExtension().lastPathComponent
        let targetName: String
        if overwrite {
            targetName = baseName
        } else if themeNames.contains(where: { $0.caseInsensitiveCompare(baseName) == .orderedSame }) {
            throw ThemeManagerError.duplicateName(baseName)
        } else {
            targetName = baseName
        }
        try save(theme: decoded, name: targetName)
        return targetName
    }

    func effectiveUsesDark(inDarkMode: Bool, settings: AppSettings = .shared) -> Bool {
        switch settings.appearanceMode {
        case .system: inDarkMode
        case .light: false
        case .dark: true
        }
    }

    func selectTheme(named name: String, inDarkMode: Bool, settings: AppSettings = .shared) {
        let isDarkTheme = theme(named: name).isDarkTheme
        let usesDark = effectiveUsesDark(inDarkMode: inDarkMode, settings: settings)
        settings.pinsThemeAppearance = (isDarkTheme != usesDark)
        settings.themeName = name
    }

    func resolvedThemeName(inDarkMode: Bool, settings: AppSettings = .shared) -> String {
        let baseName = settings.themeName
        if settings.pinsThemeAppearance {
            return themeNames.contains(baseName) ? baseName : fallbackThemeName(inDarkMode: inDarkMode)
        }

        let usesDark = effectiveUsesDark(inDarkMode: inDarkMode, settings: settings)

        if let equivalent = equivalentThemeName(to: baseName, forDark: usesDark) {
            return equivalent
        }
        if themeNames.contains(baseName) {
            return baseName
        }
        return fallbackThemeName(inDarkMode: usesDark)
    }

    func equivalentThemeName(to name: String, forDark: Bool) -> String? {
        let stripped = name
            .replacingOccurrences(of: " (Dark)", with: "")
            .replacingOccurrences(of: " (Light)", with: "")

        let variant = forDark ? "\(stripped) (Dark)" : stripped
        if themeNames.contains(variant) {
            return variant
        }
        if !forDark, themeNames.contains("\(stripped) (Light)") {
            return "\(stripped) (Light)"
        }
        return nil
    }

    private func uniqueThemeName(base: String) -> String {
        if !themeNames.contains(base) {
            return base
        }
        var index = 2
        while themeNames.contains("\(base) \(index)") {
            index += 1
        }
        return "\(base) \(index)"
    }

    private func fallbackThemeName(inDarkMode: Bool) -> String {
        let preferred = inDarkMode ? "Classic (Dark)" : "Classic"
        if themeNames.contains(preferred) {
            return preferred
        }
        return themeNames.first ?? "Classic"
    }

    private func bundledThemeURL(for name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "theme", subdirectory: "Themes")
            ?? Bundle.main.url(forResource: name, withExtension: "theme")
    }

    private func userThemeURL(for name: String) -> URL? {
        userThemesDirectoryURL()?.appendingPathComponent("\(name).theme")
    }

    private func userThemesDirectoryURL() -> URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("ChineseBookLayoutEditor", isDirectory: true)
            .appendingPathComponent("Themes", isDirectory: true)
    }
}
