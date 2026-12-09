import AppKit
import Foundation
import Observation

enum AppearanceMode: String, CaseIterable, Sendable {
    case system
    case light
    case dark

    var label: String {
        switch self {
        case .system: "Match System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

enum WindowToolbarStyle: String, CaseIterable, Sendable {
    case unified
    case unifiedCompact

    var label: String {
        switch self {
        case .unified: "Unified"
        case .unifiedCompact: "Compact"
        }
    }

    var nsToolbarStyle: NSWindow.ToolbarStyle {
        switch self {
        case .unified: .unified
        case .unifiedCompact: .unifiedCompact
        }
    }
}

@Observable
@MainActor
final class AppSettings {
    static let shared = AppSettings()
    static let defaultCJKVFontName = "PlangothicP1"

    private enum Keys {
        static let reopenLastProject = "settings.general.reopenLastProject"
        static let autoSaveEnabled = "settings.general.autoSaveEnabled"
        static let editorFontName = "settings.editor.fontName"
        static let editorCJKVFontName = "settings.editor.cjkvFontName"
        static let editorFontSize = "settings.editor.fontSize"
        static let editorLineHeight = "settings.editor.lineHeight"
        static let editorAntialias = "settings.editor.antialias"
        static let editorLigatures = "settings.editor.ligatures"
        static let editorLineWrap = "settings.editor.lineWrap"
        static let editorTabWidth = "settings.editor.tabWidth"
        static let showsLineNumbers = "settings.editor.showsLineNumbers"
        static let highlightsCurrentLine = "settings.editor.highlightsCurrentLine"
        static let appearanceMode = "settings.appearance.mode"
        static let windowToolbarStyle = "settings.appearance.toolbarStyle"
        static let themeName = "settings.appearance.themeName"
        static let pinsThemeAppearance = "settings.appearance.pinsThemeAppearance"
        static let autoRenderPreview = "settings.preview.autoRender"
        static let renderDebounceMs = "settings.preview.debounceMs"
        static let defaultPreviewZoom = "settings.preview.defaultZoom"
        static let previewHighlightFillHex = "settings.preview.highlightFillHex"
        static let previewHighlightOutlineHex = "settings.preview.highlightOutlineHex"
    }

    var reopenLastProject: Bool {
        didSet { UserDefaults.standard.set(reopenLastProject, forKey: Keys.reopenLastProject) }
    }

    var autoSaveEnabled: Bool {
        didSet { UserDefaults.standard.set(autoSaveEnabled, forKey: Keys.autoSaveEnabled) }
    }

    var editorFontName: String {
        didSet { UserDefaults.standard.set(editorFontName, forKey: Keys.editorFontName) }
    }

    var editorCJKVFontName: String {
        didSet { UserDefaults.standard.set(editorCJKVFontName, forKey: Keys.editorCJKVFontName) }
    }

    var editorFontSize: Double {
        didSet { UserDefaults.standard.set(editorFontSize, forKey: Keys.editorFontSize) }
    }

    var editorLineHeight: Double {
        didSet { UserDefaults.standard.set(editorLineHeight, forKey: Keys.editorLineHeight) }
    }

    var editorAntialias: Bool {
        didSet { UserDefaults.standard.set(editorAntialias, forKey: Keys.editorAntialias) }
    }

    var editorLigatures: Bool {
        didSet { UserDefaults.standard.set(editorLigatures, forKey: Keys.editorLigatures) }
    }

    var editorLineWrap: Bool {
        didSet { UserDefaults.standard.set(editorLineWrap, forKey: Keys.editorLineWrap) }
    }

    var editorTabWidth: Int {
        didSet { UserDefaults.standard.set(editorTabWidth, forKey: Keys.editorTabWidth) }
    }

    var showsLineNumbers: Bool {
        didSet { UserDefaults.standard.set(showsLineNumbers, forKey: Keys.showsLineNumbers) }
    }

    var highlightsCurrentLine: Bool {
        didSet { UserDefaults.standard.set(highlightsCurrentLine, forKey: Keys.highlightsCurrentLine) }
    }

    var appearanceMode: AppearanceMode {
        didSet {
            UserDefaults.standard.set(appearanceMode.rawValue, forKey: Keys.appearanceMode)
            NSApp?.appearance = appearanceMode.nsAppearance
        }
    }

    var windowToolbarStyle: WindowToolbarStyle {
        didSet { UserDefaults.standard.set(windowToolbarStyle.rawValue, forKey: Keys.windowToolbarStyle) }
    }

    var themeName: String {
        didSet { UserDefaults.standard.set(themeName, forKey: Keys.themeName) }
    }

    var pinsThemeAppearance: Bool {
        didSet { UserDefaults.standard.set(pinsThemeAppearance, forKey: Keys.pinsThemeAppearance) }
    }

    var resolvedCJKVFontDisplayName: String {
        if !editorCJKVFontName.isEmpty,
           let cjkvFont = NSFont(name: editorCJKVFontName, size: editorFontSize) {
            return cjkvFont.displayName ?? cjkvFont.fontName
        }
        return editorCJKVFontName.isEmpty ? "System Default" : editorCJKVFontName
    }

    var resolvedEditorFont: NSFont {
        let baseFont: NSFont = if !editorFontName.isEmpty,
                                  let custom = NSFont(name: editorFontName, size: editorFontSize) {
            custom
        } else {
            NSFont.monospacedSystemFont(ofSize: editorFontSize, weight: .regular)
        }

        var cascadeDescriptors: [NSFontDescriptor] = []
        if !editorCJKVFontName.isEmpty, NSFont(name: editorCJKVFontName, size: editorFontSize) != nil {
            cascadeDescriptors.append(NSFontDescriptor(name: editorCJKVFontName, size: editorFontSize))
            if editorCJKVFontName.hasPrefix("Plangothic"),
               editorCJKVFontName != "PlangothicP2",
               NSFont(name: "PlangothicP2", size: editorFontSize) != nil {
                cascadeDescriptors.append(NSFontDescriptor(name: "PlangothicP2", size: editorFontSize))
            }
        }

        guard !cascadeDescriptors.isEmpty else { return baseFont }
        let descriptor = baseFont.fontDescriptor.addingAttributes([
            .cascadeList: cascadeDescriptors
        ])
        return NSFont(descriptor: descriptor, size: editorFontSize) ?? baseFont
    }

    var autoRenderPreview: Bool {
        didSet { UserDefaults.standard.set(autoRenderPreview, forKey: Keys.autoRenderPreview) }
    }

    var renderDebounceMs: Int {
        didSet { UserDefaults.standard.set(renderDebounceMs, forKey: Keys.renderDebounceMs) }
    }

    var defaultPreviewZoom: Double {
        didSet { UserDefaults.standard.set(defaultPreviewZoom, forKey: Keys.defaultPreviewZoom) }
    }

    /// Empty string means macOS system accent color (with default translucent alpha).
    var previewHighlightFillHex: String {
        didSet { UserDefaults.standard.set(previewHighlightFillHex, forKey: Keys.previewHighlightFillHex) }
    }

    /// Empty string means macOS system accent color.
    var previewHighlightOutlineHex: String {
        didSet { UserDefaults.standard.set(previewHighlightOutlineHex, forKey: Keys.previewHighlightOutlineHex) }
    }

    var resolvedPreviewHighlightFillNSColor: NSColor {
        if !previewHighlightFillHex.isEmpty, let custom = Self.nsColor(fromHex: previewHighlightFillHex) {
            return custom
        }
        return NSColor.controlAccentColor.withAlphaComponent(0.24)
    }

    var resolvedPreviewHighlightOutlineNSColor: NSColor {
        if !previewHighlightOutlineHex.isEmpty, let custom = Self.nsColor(fromHex: previewHighlightOutlineHex) {
            return custom
        }
        return NSColor.controlAccentColor.withAlphaComponent(0.95)
    }

    var resolvedPreviewHighlightFillCSS: String {
        Self.cssRGBA(from: resolvedPreviewHighlightFillNSColor)
    }

    var resolvedPreviewHighlightOutlineCSS: String {
        Self.cssRGBA(from: resolvedPreviewHighlightOutlineNSColor)
    }

    static func hexString(from color: NSColor) -> String {
        guard let srgb = color.usingColorSpace(.sRGB) else { return "#0A84FFFF" }
        let r = Int(round(max(0, min(1, srgb.redComponent)) * 255))
        let g = Int(round(max(0, min(1, srgb.greenComponent)) * 255))
        let b = Int(round(max(0, min(1, srgb.blueComponent)) * 255))
        let a = Int(round(max(0, min(1, srgb.alphaComponent)) * 255))
        return String(format: "#%02X%02X%02X%02X", r, g, b, a)
    }

    static func nsColor(fromHex hex: String) -> NSColor? {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        guard cleaned.count == 6 || cleaned.count == 8, let value = UInt64(cleaned, radix: 16) else {
            return nil
        }
        if cleaned.count == 6 {
            let r = CGFloat((value >> 16) & 0xFF) / 255.0
            let g = CGFloat((value >> 8) & 0xFF) / 255.0
            let b = CGFloat(value & 0xFF) / 255.0
            return NSColor(srgbRed: r, green: g, blue: b, alpha: 1.0)
        } else {
            let r = CGFloat((value >> 24) & 0xFF) / 255.0
            let g = CGFloat((value >> 16) & 0xFF) / 255.0
            let b = CGFloat((value >> 8) & 0xFF) / 255.0
            let a = CGFloat(value & 0xFF) / 255.0
            return NSColor(srgbRed: r, green: g, blue: b, alpha: a)
        }
    }

    static func cssRGBA(from color: NSColor) -> String {
        guard let srgb = color.usingColorSpace(.sRGB) else { return "rgba(10, 132, 255, 0.24)" }
        let r = Int(round(max(0, min(1, srgb.redComponent)) * 255))
        let g = Int(round(max(0, min(1, srgb.greenComponent)) * 255))
        let b = Int(round(max(0, min(1, srgb.blueComponent)) * 255))
        let a = max(0, min(1, srgb.alphaComponent))
        return String(format: "rgba(%d, %d, %d, %.3f)", r, g, b, a)
    }

    private init() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [
            Keys.reopenLastProject: true,
            Keys.autoSaveEnabled: true,
            Keys.editorFontName: "",
            Keys.editorCJKVFontName: Self.defaultCJKVFontName,
            Keys.editorFontSize: 13.0,
            Keys.editorLineHeight: 1.2,
            Keys.editorAntialias: true,
            Keys.editorLigatures: true,
            Keys.editorLineWrap: true,
            Keys.editorTabWidth: 2,
            Keys.showsLineNumbers: true,
            Keys.highlightsCurrentLine: true,
            Keys.appearanceMode: AppearanceMode.system.rawValue,
            Keys.windowToolbarStyle: WindowToolbarStyle.unified.rawValue,
            Keys.themeName: "Classic",
            Keys.pinsThemeAppearance: false,
            Keys.autoRenderPreview: true,
            Keys.renderDebounceMs: 350,
            Keys.defaultPreviewZoom: 1.0,
            Keys.previewHighlightFillHex: "",
            Keys.previewHighlightOutlineHex: ""
        ])

        self.reopenLastProject = defaults.bool(forKey: Keys.reopenLastProject)
        self.autoSaveEnabled = defaults.bool(forKey: Keys.autoSaveEnabled)
        self.editorFontName = defaults.string(forKey: Keys.editorFontName) ?? ""
        self.editorCJKVFontName = defaults.string(forKey: Keys.editorCJKVFontName) ?? Self.defaultCJKVFontName
        self.editorFontSize = defaults.double(forKey: Keys.editorFontSize)
        self.editorLineHeight = defaults.double(forKey: Keys.editorLineHeight)
        self.editorAntialias = defaults.bool(forKey: Keys.editorAntialias)
        self.editorLigatures = defaults.bool(forKey: Keys.editorLigatures)
        self.editorLineWrap = defaults.bool(forKey: Keys.editorLineWrap)
        self.editorTabWidth = defaults.integer(forKey: Keys.editorTabWidth)
        self.showsLineNumbers = defaults.bool(forKey: Keys.showsLineNumbers)
        self.highlightsCurrentLine = defaults.bool(forKey: Keys.highlightsCurrentLine)
        self.appearanceMode = AppearanceMode(rawValue: defaults.string(forKey: Keys.appearanceMode) ?? "") ?? .system
        self.windowToolbarStyle = WindowToolbarStyle(rawValue: defaults.string(forKey: Keys.windowToolbarStyle) ?? "") ?? .unified
        self.themeName = defaults.string(forKey: Keys.themeName) ?? "Classic"
        self.pinsThemeAppearance = defaults.bool(forKey: Keys.pinsThemeAppearance)
        self.autoRenderPreview = defaults.bool(forKey: Keys.autoRenderPreview)
        self.renderDebounceMs = defaults.integer(forKey: Keys.renderDebounceMs)
        self.defaultPreviewZoom = defaults.double(forKey: Keys.defaultPreviewZoom)
        self.previewHighlightFillHex = defaults.string(forKey: Keys.previewHighlightFillHex) ?? ""
        self.previewHighlightOutlineHex = defaults.string(forKey: Keys.previewHighlightOutlineHex) ?? ""
    }
}
