import SwiftUI

struct GeneralSettingsView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 10, verticalSpacing: 14) {
            GridRow {
                Text("Startup:")
                    .gridColumnAlignment(.trailing)
                Toggle("Reopen last project on launch", isOn: $settings.reopenLastProject)
            }

            GridRow {
                Text("Saving:")
                Toggle("Automatically save changes", isOn: $settings.autoSaveEnabled)
            }
        }
        .padding(24)
        .fixedSize()
    }
}

struct EditorSettingsView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 10, verticalSpacing: 14) {
            GridRow {
                Text("Line wrap:")
                    .gridColumnAlignment(.trailing)
                Toggle("Wrap lines to editor width", isOn: $settings.editorLineWrap)
            }

            GridRow {
                Text("Line numbers:")
                Toggle("Show line numbers", isOn: $settings.showsLineNumbers)
            }

            GridRow {
                Text("Current line:")
                Toggle("Highlight current line", isOn: $settings.highlightsCurrentLine)
            }

            Divider()
                .gridCellUnsizedAxes(.horizontal)
                .padding(.vertical, 2)

            GridRow {
                Text("Indent width:")
                Picker("Indent width", selection: $settings.editorTabWidth) {
                    Text("2 spaces").tag(2)
                    Text("4 spaces").tag(4)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
            }
        }
        .padding(24)
        .fixedSize()
    }
}

struct PreviewSettingsView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 10, verticalSpacing: 14) {
            GridRow {
                Text("Live preview:")
                    .gridColumnAlignment(.trailing)
                Toggle("Auto-render while typing", isOn: $settings.autoRenderPreview)
            }

            GridRow {
                Text("Render delay:")
                Picker("Render delay", selection: $settings.renderDebounceMs) {
                    Text("150 ms").tag(150)
                    Text("350 ms").tag(350)
                    Text("600 ms").tag(600)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
            }

            Divider()
                .gridCellUnsizedAxes(.horizontal)
                .padding(.vertical, 2)

            GridRow {
                Text("Default zoom:")
                Picker("Default zoom", selection: $settings.defaultPreviewZoom) {
                    Text("75%").tag(0.75)
                    Text("100%").tag(1.0)
                    Text("125%").tag(1.25)
                    Text("150%").tag(1.5)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
            }

            Divider()
                .gridCellUnsizedAxes(.horizontal)
                .padding(.vertical, 2)

            GridRow {
                Text("Highlight fill:")
                HStack(spacing: 8) {
                    ColorPicker(
                        "Highlight fill",
                        selection: Binding(
                            get: { Color(nsColor: settings.resolvedPreviewHighlightFillNSColor) },
                            set: { newColor in
                                settings.previewHighlightFillHex = AppSettings.hexString(from: NSColor(newColor))
                            }
                        ),
                        supportsOpacity: true
                    )
                    .labelsHidden()

                    if settings.previewHighlightFillHex.isEmpty {
                        Text("Accent Color")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Button("Use Accent") {
                            settings.previewHighlightFillHex = ""
                        }
                        .controlSize(.small)
                    }
                }
            }

            GridRow {
                Text("Highlight outline:")
                HStack(spacing: 8) {
                    ColorPicker(
                        "Highlight outline",
                        selection: Binding(
                            get: { Color(nsColor: settings.resolvedPreviewHighlightOutlineNSColor) },
                            set: { newColor in
                                settings.previewHighlightOutlineHex = AppSettings.hexString(from: NSColor(newColor))
                            }
                        ),
                        supportsOpacity: true
                    )
                    .labelsHidden()

                    if settings.previewHighlightOutlineHex.isEmpty {
                        Text("Accent Color")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Button("Use Accent") {
                            settings.previewHighlightOutlineHex = ""
                        }
                        .controlSize(.small)
                    }
                }
            }
        }
        .padding(24)
        .fixedSize()
    }
}
