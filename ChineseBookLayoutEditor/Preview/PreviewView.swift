import SwiftUI

struct PreviewView: View {
    @Bindable var state: CtexDocumentState
    let onRefresh: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            previewHeader

            Divider()

            GeometryReader { geometry in
                ScrollView([.horizontal, .vertical]) {
                    VStack(spacing: 24) {
                        pageCanvas(availableWidth: geometry.size.width)
                    }
                    .padding(24)
                    .frame(
                        minWidth: geometry.size.width,
                        minHeight: geometry.size.height,
                        alignment: .center
                    )
                }
                .background(Color(nsColor: .textBackgroundColor).opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var previewHeader: some View {
        HStack(spacing: 12) {
            Text("Page \(state.currentPage) of \(state.totalPages)")
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            Spacer()

            HStack(spacing: 4) {
                Button {
                    state.previewZoom = max(0.5, state.previewZoom - 0.1)
                } label: {
                    Image(systemName: "minus.magnifyingglass")
                }
                .buttonStyle(ToolbarButtonStyle())
                .foregroundStyle(.primary)
                .help("Zoom Out")

                Text("\(Int(round(state.previewZoom * 100)))%")
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 38)

                Button {
                    state.previewZoom = min(3.0, state.previewZoom + 0.1)
                } label: {
                    Image(systemName: "plus.magnifyingglass")
                }
                .buttonStyle(ToolbarButtonStyle())
                .foregroundStyle(.primary)
                .help("Zoom In")
            }

            Divider()
                .frame(height: 12)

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
        .padding(.horizontal, 14)
        .frame(height: 32)
        .background(.background)
    }

    private func pageCanvas(availableWidth: CGFloat) -> some View {
        let baseWidth = max(220, min(540, availableWidth - 48))
        let pageWidth = baseWidth * state.previewZoom
        let pageHeight = pageWidth * 1.414

        return VStack(spacing: 14) {
            Image(systemName: "book.pages")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)

            Text("CTEX Layout Preview")
                .font(.headline)

            Text("Engine bridge ready for chinese-book-layout-editor.\n\(state.cjkCharacterCount) CJK characters in current buffer.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
        .frame(width: pageWidth, height: pageHeight)
        .background(Color(nsColor: .textBackgroundColor))
        .overlay(
            RoundedRectangle(cornerRadius: 2)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.06), radius: 10, y: 3)
    }
}
