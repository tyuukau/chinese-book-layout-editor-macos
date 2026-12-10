import AppKit
import SwiftUI

struct ProjectSVGFile: Identifiable, Hashable, Sendable {
    var id: URL { url }
    let name: String
    let relativePath: String
    let url: URL
}

struct ImagePickerPopoverView: View {
    let svgFiles: [ProjectSVGFile]
    let onSelectPath: (String) -> Void
    let onInsertEmpty: () -> Void
    let onDismiss: () -> Void

    @State private var searchQuery = ""
    @State private var hoveredID: URL?

    private var filteredFiles: [ProjectSVGFile] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return svgFiles }
        return svgFiles.filter {
            $0.name.lowercased().contains(query) || $0.relativePath.lowercased().contains(query)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Insert Image")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                if !svgFiles.isEmpty {
                    Text("\(filteredFiles.count) SVG")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 4)

            if svgFiles.count > 5 {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    TextField("Filter project .svg files…", text: $searchQuery)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.75)
                )
            }

            Divider()

            if svgFiles.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "photo")
                        .font(.system(size: 20))
                        .foregroundStyle(.tertiary)
                    Text("No .svg files found in this project.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            } else if filteredFiles.isEmpty {
                Text("No matching .svg files.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(filteredFiles) { file in
                            imageRow(file)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .frame(maxHeight: 220)
            }

            Divider()

            Button {
                onInsertEmpty()
                onDismiss()
            } label: {
                HStack {
                    Text("Insert empty image command")
                        .font(.system(size: 12))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("\\image{}")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.06))
                        )
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .frame(width: 280)
    }

    private func imageRow(_ file: ProjectSVGFile) -> some View {
        let isHovered = hoveredID == file.id

        return Button {
            onSelectPath(file.relativePath)
            onDismiss()
        } label: {
            HStack(spacing: 8) {
                SVGThumbnailView(url: file.url)
                    .frame(width: 26, height: 26)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.primary.opacity(0.05))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                    )

                VStack(alignment: .leading, spacing: 1) {
                    Text(file.name)
                        .font(.system(size: 12))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Text(file.relativePath)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.head)
                }

                Spacer(minLength: 4)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(isHovered ? Color.accentColor.opacity(0.14) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredID = hovering ? file.id : (hoveredID == file.id ? nil : hoveredID)
        }
    }
}

private final class SVGThumbnailCache: @unchecked Sendable {
    static let shared = SVGThumbnailCache()
    private let cache: NSCache<NSURL, NSImage> = {
        let c = NSCache<NSURL, NSImage>()
        c.countLimit = 128
        return c
    }()

    func image(for url: URL) -> NSImage? {
        cache.object(forKey: url as NSURL)
    }

    func store(_ image: NSImage, for url: URL) {
        cache.setObject(image, forKey: url as NSURL)
    }
}

private struct SVGThumbnailView: View {
    let url: URL
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let nsImage = image ?? SVGThumbnailCache.shared.image(for: url) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(3)
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .task(id: url) {
            if let cached = SVGThumbnailCache.shared.image(for: url) {
                image = cached
                return
            }
            let targetURL = url
            let loaded = await Task.detached(priority: .utility) { () -> NSImage? in
                NSImage(contentsOf: targetURL)
            }.value
            guard !Task.isCancelled else { return }
            if let loaded {
                SVGThumbnailCache.shared.store(loaded, for: targetURL)
                image = loaded
            }
        }
    }
}
