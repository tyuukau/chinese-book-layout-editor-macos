import AppKit
import SwiftUI

struct AppearanceSettingsView: View {
    static let minimumWidth: CGFloat = 660

    @Bindable var settings: AppSettings
    @State private var fontPickerCoordinator = FontPickerCoordinator()

    var body: some View {
        VStack(alignment: .center, spacing: 10) {
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 10, verticalSpacing: 7) {
                GridRow {
                    Text("Font:")
                        .gridColumnAlignment(.trailing)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            let currentFont = settings.resolvedEditorFont
                            let fontLabel = "\(currentFont.displayName ?? currentFont.fontName)  \(Int(settings.editorFontSize))"

                            AntialiasingText(fontLabel)
                                .antialiasDisabled(!settings.editorAntialias)
                                .font(nsFont: currentFont.withSize(0))
                                .help(fontLabel)
                                .frame(width: 260)

                            Stepper(
                                "Font size",
                                value: $settings.editorFontSize,
                                in: 10...28,
                                step: 1
                            )
                            .labelsHidden()
                            .fixedSize()

                            Button("Select…") {
                                fontPickerCoordinator.openFontPanel(currentFont: currentFont) { chosen in
                                    settings.editorFontName = chosen.fontName
                                    settings.editorFontSize = Double(chosen.pointSize)
                                }
                            }
                            .fixedSize()
                        }

                        HStack(spacing: 14) {
                            Toggle("Antialias", isOn: $settings.editorAntialias)
                            Toggle("Ligatures", isOn: $settings.editorLigatures)
                        }
                        .controlSize(.small)
                    }
                }

                GridRow {
                    Text("CJKV font:")
                    HStack(spacing: 8) {
                        let cjkvFont = NSFont(name: settings.editorCJKVFontName, size: 0)
                            ?? settings.resolvedEditorFont.withSize(0)
                        let cjkvLabel = "\(settings.resolvedCJKVFontDisplayName)  漢字"

                        AntialiasingText(cjkvLabel)
                            .antialiasDisabled(!settings.editorAntialias)
                            .font(nsFont: cjkvFont)
                            .help(settings.resolvedCJKVFontDisplayName)
                            .frame(width: 260)

                        Button("Select…") {
                            let currentCJKV = NSFont(name: settings.editorCJKVFontName, size: settings.editorFontSize)
                                ?? settings.resolvedEditorFont
                            fontPickerCoordinator.openFontPanel(currentFont: currentCJKV) { chosen in
                                settings.editorCJKVFontName = chosen.fontName
                            }
                        }
                        .fixedSize()

                        if settings.editorCJKVFontName != AppSettings.defaultCJKVFontName {
                            Button("Reset") {
                                settings.editorCJKVFontName = AppSettings.defaultCJKVFontName
                            }
                            .fixedSize()
                        }
                    }
                }

                GridRow {
                    Text("Line height:")
                    HStack(spacing: 6) {
                        Text(String(format: "%.1f", settings.editorLineHeight))
                            .monospacedDigit()
                            .frame(width: 32, alignment: .trailing)
                        Stepper("Line height", value: $settings.editorLineHeight, in: 0.8...3.0, step: 0.1)
                            .labelsHidden()
                            .fixedSize()
                        Text("times")
                            .foregroundStyle(.secondary)
                    }
                }

                GridRow {
                    Text("Appearance:")
                    Picker("Appearance", selection: $settings.appearanceMode) {
                        ForEach(AppearanceMode.allCases, id: \.self) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.radioGroup)
                    .horizontalRadioGroupLayout()
                }

                GridRow {
                    Text("Toolbar:")
                    Picker("Toolbar", selection: $settings.windowToolbarStyle) {
                        ForEach(WindowToolbarStyle.allCases, id: \.self) { style in
                            Text(style.label).tag(style)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.radioGroup)
                    .horizontalRadioGroupLayout()
                }
            }

            ThemeView(settings: settings)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(minWidth: Self.minimumWidth, idealWidth: Self.minimumWidth)
        .onDisappear {
            fontPickerCoordinator.detachIfTarget()
        }
    }
}

@MainActor
private final class FontPickerCoordinator: NSObject {
    private var onSelect: ((NSFont) -> Void)?

    func openFontPanel(currentFont: NSFont, onSelect: @escaping (NSFont) -> Void) {
        self.onSelect = onSelect
        let manager = NSFontManager.shared
        manager.target = self
        manager.action = #selector(changeFont(_:))
        manager.setSelectedFont(currentFont, isMultiple: false)
        manager.orderFrontFontPanel(self)
    }

    func detachIfTarget() {
        let manager = NSFontManager.shared
        if manager.target === self {
            manager.target = nil
        }
        onSelect = nil
    }

    @objc func changeFont(_ sender: Any?) {
        let manager = (sender as? NSFontManager) ?? NSFontManager.shared
        let base = manager.selectedFont ?? NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        let converted = manager.convert(base)
        onSelect?(converted)
    }
}
