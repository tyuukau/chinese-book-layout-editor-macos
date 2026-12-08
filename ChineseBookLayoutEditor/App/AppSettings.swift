import Foundation
import Observation

@Observable
@MainActor
final class AppSettings {
    static let shared = AppSettings()

    private enum Keys {
        static let reopenLastProject = "settings.general.reopenLastProject"
        static let autoSaveEnabled = "settings.general.autoSaveEnabled"
        static let editorFontSize = "settings.editor.fontSize"
        static let editorLineWrap = "settings.editor.lineWrap"
        static let editorTabWidth = "settings.editor.tabWidth"
        static let autoRenderPreview = "settings.preview.autoRender"
        static let renderDebounceMs = "settings.preview.debounceMs"
        static let defaultPreviewZoom = "settings.preview.defaultZoom"
        static let nodeExecutablePath = "settings.engine.nodePath"
        static let uvExecutablePath = "settings.engine.uvPath"
    }

    var reopenLastProject: Bool {
        didSet { UserDefaults.standard.set(reopenLastProject, forKey: Keys.reopenLastProject) }
    }

    var autoSaveEnabled: Bool {
        didSet { UserDefaults.standard.set(autoSaveEnabled, forKey: Keys.autoSaveEnabled) }
    }

    var editorFontSize: Double {
        didSet { UserDefaults.standard.set(editorFontSize, forKey: Keys.editorFontSize) }
    }

    var editorLineWrap: Bool {
        didSet { UserDefaults.standard.set(editorLineWrap, forKey: Keys.editorLineWrap) }
    }

    var editorTabWidth: Int {
        didSet { UserDefaults.standard.set(editorTabWidth, forKey: Keys.editorTabWidth) }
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

    var nodeExecutablePath: String {
        didSet { UserDefaults.standard.set(nodeExecutablePath, forKey: Keys.nodeExecutablePath) }
    }

    var uvExecutablePath: String {
        didSet { UserDefaults.standard.set(uvExecutablePath, forKey: Keys.uvExecutablePath) }
    }

    private init() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [
            Keys.reopenLastProject: true,
            Keys.autoSaveEnabled: true,
            Keys.editorFontSize: 13.0,
            Keys.editorLineWrap: true,
            Keys.editorTabWidth: 2,
            Keys.autoRenderPreview: true,
            Keys.renderDebounceMs: 350,
            Keys.defaultPreviewZoom: 1.0,
            Keys.nodeExecutablePath: "/opt/homebrew/bin/node",
            Keys.uvExecutablePath: "/opt/homebrew/bin/uv"
        ])

        self.reopenLastProject = defaults.bool(forKey: Keys.reopenLastProject)
        self.autoSaveEnabled = defaults.bool(forKey: Keys.autoSaveEnabled)
        self.editorFontSize = defaults.double(forKey: Keys.editorFontSize)
        self.editorLineWrap = defaults.bool(forKey: Keys.editorLineWrap)
        self.editorTabWidth = defaults.integer(forKey: Keys.editorTabWidth)
        self.autoRenderPreview = defaults.bool(forKey: Keys.autoRenderPreview)
        self.renderDebounceMs = defaults.integer(forKey: Keys.renderDebounceMs)
        self.defaultPreviewZoom = defaults.double(forKey: Keys.defaultPreviewZoom)
        self.nodeExecutablePath = defaults.string(forKey: Keys.nodeExecutablePath) ?? "/opt/homebrew/bin/node"
        self.uvExecutablePath = defaults.string(forKey: Keys.uvExecutablePath) ?? "/opt/homebrew/bin/uv"
    }
}
