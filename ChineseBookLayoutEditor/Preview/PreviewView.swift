import SwiftUI

struct PreviewCanvasView: View {
    @Bindable var state: CtexDocumentState
    @Bindable private var settings = AppSettings.shared
    var onGoToSource: ([PreviewSyncTarget]) -> Void = { _ in }

    private var effectiveTopInset: CGFloat {
        if #available(macOS 26.0, *) {
            // NSSplitViewItemAccessoryViewController already expands safeAreaInsets.top
            // to include PreviewToolbarView.height.
            return state.previewTopSafeAreaInset
        } else {
            return state.previewTopSafeAreaInset + PreviewToolbarView.height
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            if state.previewPages.isEmpty {
                emptyOrErrorState
                    .padding(.top, effectiveTopInset)
            } else {
                PreviewWebView(
                    pages: state.previewPages,
                    syncGeometry: state.previewSyncGeometry,
                    selectionModel: state.previewSelectionModel,
                    fontFaceCSS: state.previewFontFaceCSS,
                    highlightFillCSS: settings.resolvedPreviewHighlightFillCSS,
                    highlightOutlineCSS: settings.resolvedPreviewHighlightOutlineCSS,
                    zoom: state.previewZoom,
                    revision: state.previewRevision,
                    sourceKey: (state.previewAssetURL ?? state.fileURL)?.standardizedFileURL.path ?? "",
                    topInset: Double(effectiveTopInset),
                    requestedScrollPage: state.requestedScrollPage,
                    highlightRequest: state.pendingPreviewHighlight,
                    onVisiblePageChanged: { page in
                        if state.currentPage != page {
                            state.currentPage = page
                        }
                    },
                    onZoomChanged: { newZoom in
                        if abs(state.previewZoom - newZoom) > 0.0005 {
                            state.previewZoom = newZoom
                        }
                    },
                    onHandledScrollRequest: { handledPage in
                        if state.requestedScrollPage == handledPage {
                            state.requestedScrollPage = nil
                        }
                    },
                    onHandledHighlightRequest: { handledID in
                        if state.pendingPreviewHighlight?.id == handledID {
                            state.pendingPreviewHighlight = nil
                        }
                    },
                    onGoToSource: onGoToSource
                )
                .background(Color(nsColor: .textBackgroundColor))
            }

            if let errorMessage = state.previewErrorMessage, !state.previewPages.isEmpty {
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
                .padding(.top, effectiveTopInset)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(edges: .top)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            state.previewViewportWidth = newWidth
        }
    }

    @ViewBuilder
    private var emptyOrErrorState: some View {
        if state.isRenderingPreview {
            VStack(spacing: 10) {
                ProgressView()
                    .controlSize(.small)
                Text("Rendering Preview…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .textBackgroundColor))
        } else if let errorMessage = state.previewErrorMessage {
            ContentUnavailableView(
                "Preview Unavailable",
                systemImage: "exclamationmark.triangle",
                description: Text(errorMessage)
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .textBackgroundColor))
        } else if let fileURL = state.previewAssetURL ?? state.fileURL,
                  fileURL.pathExtension.lowercased() != "ctex",
                  fileURL.pathExtension.lowercased() != "svg",
                  !CtexDocumentState.rasterImageExtensions.contains(fileURL.pathExtension.lowercased()) {
            ContentUnavailableView(
                "No Preview",
                systemImage: "doc.plaintext",
                description: Text("Preview is not available for \(fileURL.lastPathComponent).")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .textBackgroundColor))
        } else {
            ContentUnavailableView(
                "CTEX Layout Preview",
                systemImage: "book.pages",
                description: Text("Click Refresh or edit your document to render pages.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .textBackgroundColor))
        }
    }
}

struct PreviewToolbarView: View {
    static let height: CGFloat = 28

    @Bindable var state: CtexDocumentState
    let onRefresh: () -> Void

    @State private var pageInputText: String = "1"
    @State private var isDebugPopoverPresented: Bool = false
    @FocusState private var isPageFieldFocused: Bool

    private static let zoomPresets: [Double] = [0.1, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0]

    var body: some View {
        HStack(spacing: 4) {
            HStack(spacing: 2) {
                Button {
                    navigateToPage(state.currentPage - 1)
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10, weight: .semibold))
                }
                .buttonStyle(ToolbarButtonStyle())
                .disabled(state.currentPage <= 1)
                .help("Previous Page")

                Button {
                    navigateToPage(state.currentPage + 1)
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                }
                .buttonStyle(ToolbarButtonStyle())
                .disabled(state.currentPage >= max(1, state.totalPages))
                .help("Next Page")

                TextField("", text: $pageInputText)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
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

            if state.isRenderingPreview {
                ProgressView()
                    .controlSize(.mini)
            }

            Spacer(minLength: 2)

            HStack(spacing: 2) {
                Button {
                    let step = state.previewZoom <= 0.25 ? 0.05 : 0.1
                    state.previewZoom = max(0.05, ((state.previewZoom - step) * 100).rounded() / 100)
                } label: {
                    Image(systemName: "minus.magnifyingglass")
                }
                .buttonStyle(ToolbarButtonStyle())
                .foregroundStyle(.primary)
                .help("Zoom Out")

                Menu {
                    ForEach(Self.zoomPresets, id: \.self) { preset in
                        Button("\(Int(round(preset * 100)))%") {
                            state.previewZoom = preset
                        }
                    }
                    Divider()
                    Button("Fit Width") {
                        fitPreviewToWidth()
                    }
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

                Button {
                    state.previewZoom = min(4.0, ((state.previewZoom + 0.1) * 100).rounded() / 100)
                } label: {
                    Image(systemName: "plus.magnifyingglass")
                }
                .buttonStyle(ToolbarButtonStyle())
                .foregroundStyle(.primary)
                .help("Zoom In")

                Button("Fit") {
                    fitPreviewToWidth()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .font(.system(size: 11))
                .fixedSize()
                .disabled(state.previewPages.isEmpty)
                .help("Fit Page Width")
            }

            Divider()
                .frame(height: 12)

            Button {
                isDebugPopoverPresented.toggle()
            } label: {
                Image(systemName: "grid")
                    .foregroundStyle(state.previewDebugOptions.enabled ? Color.accentColor : Color.primary)
            }
            .buttonStyle(ToolbarButtonStyle())
            .help("Debug Overlays")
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

            Toggle("Auto", isOn: $state.isAutoPreviewEnabled)
                .toggleStyle(.checkbox)
                .font(.system(size: 11))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            Button(action: onRefresh) {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(ToolbarButtonStyle())
            .foregroundStyle(.primary)
            .help("Refresh Preview")
        }
        .padding(.horizontal, 6)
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

    private func fitPreviewToWidth() {
        guard state.previewViewportWidth > 64 else { return }
        let pageIndex = max(0, min(state.previewPages.count - 1, state.currentPage - 1))
        let baseWidth: Double = state.previewPages.indices.contains(pageIndex)
            ? max(1, state.previewPages[pageIndex].width)
            : 646
        let availableWidth = max(100, Double(state.previewViewportWidth) - 48)
        let fitZoom = max(0.05, min(4.0, availableWidth / baseWidth))
        state.previewZoom = (fitZoom * 100).rounded() / 100
    }
}

struct PreviewView: View {
    @Bindable var state: CtexDocumentState
    let onRefresh: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            PreviewCanvasView(state: state)
            PreviewToolbarView(state: state, onRefresh: onRefresh)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
