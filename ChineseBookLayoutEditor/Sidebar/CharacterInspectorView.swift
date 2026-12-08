import SwiftUI

struct CharacterInspectorView: View {
    let state: CtexDocumentState
    let onOpenFileAtLine: (URL, Int) -> Void
    let onJumpToLine: (Int) -> Void

    @State private var filter: GlyphInspectorFilter = .all

    private var allItems: [GlyphInspectorItem] {
        state.glyphInspectorItems
    }

    private var missingCount: Int {
        allItems.filter { $0.kind == .missing }.count
    }

    private var subCount: Int {
        allItems.filter { $0.kind == .substitution }.count
    }

    private var groups: [GlyphInspectorGroup] {
        GlyphInspectorAnalyzer.groupedAndSorted(allItems, filter: filter)
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Spacer(minLength: 0)
                    Picker("Filter", selection: $filter) {
                        ForEach(GlyphInspectorFilter.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .controlSize(.small)
                    .fixedSize()
                    Spacer(minLength: 0)
                }

                if missingCount > 0 || subCount > 0 {
                    HStack(spacing: 8) {
                        if missingCount > 0 {
                            Text("\(missingCount) missing")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.red)
                        }
                        if subCount > 0 {
                            Text("\(subCount) sub")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.orange)
                        }
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            Divider()

            if groups.isEmpty {
                ContentUnavailableView(
                    allItems.isEmpty ? "No Glyph Events" : "No Matching Events",
                    systemImage: allItems.isEmpty ? "checkmark.circle" : "line.3.horizontal.decrease.circle",
                    description: Text(
                        allItems.isEmpty
                            ? "No missing glyphs or substitutions."
                            : "No matching glyph events."
                    )
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(groups) { group in
                        Section("\(group.fileName) (\(group.items.count))") {
                            ForEach(group.items) { item in
                                inspectorRow(for: item)
                            }
                        }
                    }
                }
                .listStyle(.sidebar)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func inspectorRow(for item: GlyphInspectorItem) -> some View {
        let isClickable = (item.line ?? 0) > 0 || item.pageIndex != nil
        Button {
            handleSelection(item)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(item.kind == .missing ? "miss" : "sub")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(item.kind == .missing ? Color.red : Color.orange)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            Capsule()
                                .fill((item.kind == .missing ? Color.red : Color.orange).opacity(0.14))
                        )

                    if !item.font.isEmpty {
                        Text("[\(item.font)]")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    if let pageLabel = item.pageLabel {
                        Text(pageLabel)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    if let line = item.line, line > 0 {
                        Text("Ln \(line)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                itemDetailView(for: item)
            }
            .padding(.vertical, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isClickable)
    }

    @ViewBuilder
    private func itemDetailView(for item: GlyphInspectorItem) -> some View {
        switch item.kind {
        case .substitution:
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(item.codePoint)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text("「\(item.character)」")
                        .font(.system(size: 12))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)

                Text("→")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .fixedSize()

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("「\(item.displayCharacter)」")
                        .font(.system(size: 12))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let targetCP = item.targetCodePoint {
                        Text(targetCP)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .missing:
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("Missing 「\(item.character)」")
                    .font(.system(size: 12))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(item.codePoint)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
        }
    }

    private func handleSelection(_ item: GlyphInspectorItem) {
        if let pageIndex = item.pageIndex {
            state.currentPage = pageIndex + 1
            state.requestedScrollPage = pageIndex + 1
        }
        guard let line = item.line, line > 0 else { return }

        if let relativeFile = item.file,
           let root = state.projectRootURL {
            let targetURL = root.appendingPathComponent(relativeFile).standardizedFileURL
            if FileManager.default.fileExists(atPath: targetURL.path),
               targetURL != state.fileURL?.standardizedFileURL {
                onOpenFileAtLine(targetURL, line)
                return
            }
        }
        onJumpToLine(line)
    }
}
