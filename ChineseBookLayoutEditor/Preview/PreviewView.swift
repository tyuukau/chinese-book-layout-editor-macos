import SwiftUI

struct PreviewPlaceholderView: View {
    @Bindable var state: CtexDocumentState

    private var effectiveTopInset: CGFloat {
        if #available(macOS 26.0, *) {
            return state.previewTopSafeAreaInset
        } else {
            return state.previewTopSafeAreaInset + PreviewToolbarView.height
        }
    }

    var body: some View {
        Group {
            if state.isRenderingPreview {
                VStack(spacing: 10) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Rendering Preview…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if let errorMessage = state.previewErrorMessage {
                ContentUnavailableView(
                    "Preview Unavailable",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage)
                )
            } else if let fileURL = state.previewAssetURL ?? state.fileURL,
                      fileURL.pathExtension.lowercased() != "ctex",
                      fileURL.pathExtension.lowercased() != "svg",
                      !CtexDocumentState.rasterImageExtensions.contains(fileURL.pathExtension.lowercased()) {
                ContentUnavailableView(
                    "No Preview",
                    systemImage: "doc.plaintext",
                    description: Text("Preview is not available for \(fileURL.lastPathComponent).")
                )
            } else {
                ContentUnavailableView(
                    "CTEX Layout Preview",
                    systemImage: "book.pages",
                    description: Text("Click Refresh or edit your document to render pages.")
                )
            }
        }
        .padding(.top, effectiveTopInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            if #unavailable(macOS 26.0) {
                Color(nsColor: .textBackgroundColor)
            }
        }
        .ignoresSafeArea(edges: .top)
    }
}

struct PreviewErrorBannerView: View {
    @Bindable var state: CtexDocumentState

    var body: some View {
        if let errorMessage = state.previewErrorMessage, state.hasPreviewPages {
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(errorMessage)
                    .font(.caption)
                    .lineLimit(2)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.regularMaterial)
            .overlay(alignment: .bottom) { Divider() }
        }
    }
}

struct PreviewToolbarView: View {
    static let height: CGFloat = 28

    @Bindable var state: CtexDocumentState

    @State private var pageInputText: String = "1"
    @State private var isDebugPopoverPresented: Bool = false
    @FocusState private var isPageFieldFocused: Bool

    private static let zoomPresets: [Double] = [0.1, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0]

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Button {
                        navigateToPage(state.currentPage - 1)
                    } label: {
                        Image(systemName: "arrow.up.document")
                    }
                    .buttonStyle(.accessoryBar)
                    .controlSize(.small)
                    .disabled(state.currentPage <= 1)
                    .help("Previous Page")

                    Button {
                        navigateToPage(state.currentPage + 1)
                    } label: {
                        Image(systemName: "arrow.down.document")
                    }
                    .buttonStyle(.accessoryBar)
                    .controlSize(.small)
                    .disabled(state.currentPage >= max(1, state.totalPages))
                    .help("Next Page")
                }

                HStack(spacing: 4) {
                    TextField("", text: $pageInputText)
                        .textFieldStyle(.squareBorder)
                        .controlSize(.mini)
                        .font(.system(size: 11))
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                        .frame(width: 30)
                        .focused($isPageFieldFocused)
                        .onSubmit {
                            commitPageInput()
                        }
                        .help("Type page number and press Return")

                    Text("/ \(max(1, state.totalPages))")
                        .font(.system(size: 11, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }

            if state.isRenderingPreview {
                ProgressView()
                    .controlSize(.mini)
            }

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Button {
                        state.zoomOutPreview()
                    } label: {
                        Image(systemName: "minus.magnifyingglass")
                    }
                    .buttonStyle(.accessoryBar)
                    .controlSize(.small)
                    .foregroundStyle(.primary)
                    .help("Zoom Out (⌥⌘-)")

                    Button {
                        state.zoomInPreview()
                    } label: {
                        Image(systemName: "plus.magnifyingglass")
                    }
                    .buttonStyle(.accessoryBar)
                    .controlSize(.small)
                    .foregroundStyle(.primary)
                    .help("Zoom In (⌥⌘+)")
                }

                Menu {
                    ForEach(Self.zoomPresets, id: \.self) { preset in
                        Button("\(Int(round(preset * 100)))%") {
                            state.isPreviewAutoScaling = false
                            state.previewZoom = preset
                        }
                    }
                    Divider()
                    Toggle(
                        "Auto Fit",
                        isOn: Binding(
                            get: { state.isPreviewAutoScaling },
                            set: { state.setPreviewAutoFit($0) }
                        )
                    )
                } label: {
                    Text("\(Int(round(state.previewZoom * 100)))%")
                        .font(.system(size: 11))
                        .monospacedDigit()
                        .frame(minWidth: 30)
                }
                .menuStyle(.button)
                .controlSize(.small)
                .fixedSize()
                .help("Choose Zoom Level")

                NativeAutoFitCheckbox(
                    isOn: state.isPreviewAutoScaling,
                    isEnabled: state.hasPreviewPages
                ) { enabled in
                    state.setPreviewAutoFit(enabled)
                }
                .fixedSize()
                .padding(.leading, 2)
            }

            Divider()
                .frame(height: 14)

            Button {
                isDebugPopoverPresented.toggle()
            } label: {
                Image(systemName: "grid")
                    .foregroundStyle(state.previewDebugOptions.enabled ? Color.accentColor : Color.primary)
            }
            .buttonStyle(.accessoryBar)
            .controlSize(.small)
            .help("Debug Overlays (⌥⇧⌘D)")
            .popover(isPresented: $isDebugPopoverPresented, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Debug Overlays", isOn: $state.previewDebugOptions.enabled)
                        .toggleStyle(.checkbox)
                        .font(.system(size: 12, weight: .semibold))

                    Divider()

                    Group {
                        Toggle("Cell boxes", isOn: $state.previewDebugOptions.cells)
                        Toggle("Column & row grid", isOn: $state.previewDebugOptions.grid)
                        Toggle("Frame & margins", isOn: $state.previewDebugOptions.margins)
                        Toggle("Reserved rows", isOn: $state.previewDebugOptions.reserved)
                        Toggle("Center guides", isOn: $state.previewDebugOptions.guides)
                    }
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12))
                    .disabled(!state.previewDebugOptions.enabled)
                }
                .padding(12)
                .frame(minWidth: 180, alignment: .leading)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background(.clear)
        .overlay(alignment: .bottom) {
            if #unavailable(macOS 26.0) {
                Divider()
            }
        }
        .onAppear {
            pageInputText = "\(state.currentPage)"
        }
        .onChange(of: state.currentPage) { _, newPage in
            if !isPageFieldFocused {
                pageInputText = "\(newPage)"
            }
        }
        .onChange(of: isPageFieldFocused) { _, focused in
            if !focused {
                pageInputText = "\(state.currentPage)"
            }
        }
    }

    private func navigateToPage(_ requested: Int) {
        let maxPage = max(1, state.totalPages)
        let clamped = max(1, min(maxPage, requested))
        state.currentPage = clamped
        pageInputText = "\(clamped)"
        state.requestedScrollPage = clamped
    }

    private func commitPageInput() {
        let trimmed = pageInputText.trimmingCharacters(in: .whitespacesAndNewlines)
        if let parsed = Int(trimmed) {
            navigateToPage(parsed)
        } else {
            pageInputText = "\(state.currentPage)"
        }
        isPageFieldFocused = false
    }
}

/// Native AppKit `NSButton` checkbox for toggling `PDFView.autoScales` in `preview-accessory`.
private struct NativeAutoFitCheckbox: NSViewRepresentable {
    let isOn: Bool
    let isEnabled: Bool
    let onToggle: (Bool) -> Void

    final class Coordinator: NSObject {
        var onToggle: (Bool) -> Void
        init(onToggle: @escaping (Bool) -> Void) {
            self.onToggle = onToggle
        }

        @objc func handleClick(_ sender: NSButton) {
            onToggle(sender.state == .on)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onToggle: onToggle)
    }

    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(
            checkboxWithTitle: "Auto Fit",
            target: context.coordinator,
            action: #selector(Coordinator.handleClick(_:))
        )
        button.controlSize = .small
        button.font = .systemFont(ofSize: 11)
        button.toolTip = "Automatically Resize to Fit Width (⌥⌘9)"
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.state = isOn ? .on : .off
        button.isEnabled = isEnabled
        return button
    }

    func updateNSView(_ nsView: NSButton, context: Context) {
        context.coordinator.onToggle = onToggle
        let targetState: NSControl.StateValue = isOn ? .on : .off
        if nsView.state != targetState {
            nsView.state = targetState
        }
        if nsView.isEnabled != isEnabled {
            nsView.isEnabled = isEnabled
        }
    }
}
