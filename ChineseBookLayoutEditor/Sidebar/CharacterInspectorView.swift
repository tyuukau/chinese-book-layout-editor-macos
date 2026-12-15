import SwiftUI

struct CharacterInspectorView: View {
    let state: CtexDocumentState
    let onOpenFileAtLine: (URL, Int) -> Void
    let onJumpToLine: (Int) -> Void
    var onSelectItem: ((GlyphInspectorItem) -> Void)? = nil

    @State private var filter: GlyphInspectorFilter = .all
    @AppStorage("sidebar.inspector.groupBy") private var groupByRaw: String = GlyphInspectorGrouping.file.rawValue
    @State private var collapsedGroupIDs: Set<String> = []
    @State private var hoveredGroupID: String?
    @State private var hoveredItemID: String?

    private var groupBy: GlyphInspectorGrouping {
        GlyphInspectorGrouping(rawValue: groupByRaw) ?? .file
    }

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
        GlyphInspectorAnalyzer.groupedAndSorted(allItems, filter: filter, groupBy: groupBy)
    }

    private var allGroupsCollapsed: Bool {
        !groups.isEmpty && groups.allSatisfy { collapsedGroupIDs.contains($0.id) }
    }

    private var anyGroupCollapsed: Bool {
        groups.contains { collapsedGroupIDs.contains($0.id) }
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

                    Spacer(minLength: 4)

                    Menu {
                        Section("Group By") {
                            ForEach(GlyphInspectorGrouping.allCases) { mode in
                                Button {
                                    groupByRaw = mode.rawValue
                                } label: {
                                    if groupBy == mode {
                                        Label(mode.label, systemImage: "checkmark")
                                    } else {
                                        Text(mode.label)
                                    }
                                }
                            }
                        }

                        if !groups.isEmpty {
                            Divider()
                            Button("Collapse All") {
                                collapsedGroupIDs.formUnion(groups.map(\.id))
                            }
                            .disabled(allGroupsCollapsed)

                            Button("Expand All") {
                                collapsedGroupIDs.subtract(groups.map(\.id))
                            }
                            .disabled(!anyGroupCollapsed)
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "rectangle.3.group")
                                .font(.system(size: 10))
                            Text(groupBy.label)
                                .font(.caption2.weight(.medium))
                        }
                        .foregroundStyle(.secondary)
                    }
                    .menuStyle(.borderlessButton)
                    .controlSize(.small)
                    .fixedSize()
                    .help("Group glyph events by file or character")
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
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 1) {
                        ForEach(groups) { group in
                            groupHeader(group)
                            if !collapsedGroupIDs.contains(group.id) {
                                ForEach(group.items) { item in
                                    inspectorRow(for: item)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func groupHeader(_ group: GlyphInspectorGroup) -> some View {
        let isCollapsed = collapsedGroupIDs.contains(group.id)
        let isHovered = hoveredGroupID == group.id

        Button {
            if isCollapsed {
                collapsedGroupIDs.remove(group.id)
            } else {
                collapsedGroupIDs.insert(group.id)
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 10)

                if groupBy == .file {
                    Image(systemName: "doc.text")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Text(group.title)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                } else {
                    Text(group.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let subtitle = group.subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                Text("\(group.items.count)")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(
                        Capsule()
                            .fill(Color.primary.opacity(0.07))
                    )
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(isHovered ? Color.primary.opacity(0.06) : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredGroupID = hovering ? group.id : (hoveredGroupID == group.id ? nil : hoveredGroupID)
        }
    }

    @ViewBuilder
    private func inspectorRow(for item: GlyphInspectorItem) -> some View {
        let displayLine = item.effectiveDisplayLine
        let isClickable = (displayLine ?? 0) > 0 || item.pageIndex != nil
        let isHovered = hoveredItemID == item.id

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

                    if groupBy == .character, let file = item.file, !file.isEmpty {
                        Text(file)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    Spacer(minLength: 4)

                    if let pageLabel = item.pageLabel {
                        Text(pageLabel)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    if let line = displayLine, line > 0 {
                        Text("Ln \(line)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                if groupBy == .file {
                    itemDetailView(for: item)
                } else if item.kind == .substitution {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("→")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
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
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(.leading, 18)
            .padding(.trailing, 6)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(isHovered && isClickable ? Color.primary.opacity(0.06) : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isClickable)
        .onHover { hovering in
            hoveredItemID = hovering ? item.id : (hoveredItemID == item.id ? nil : hoveredItemID)
        }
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
        if let onSelectItem {
            onSelectItem(item)
            return
        }
        if let pageIndex = item.pageIndex {
            state.currentPage = pageIndex + 1
            state.requestedScrollPage = pageIndex + 1
        }
        guard let line = item.effectiveDisplayLine, line > 0 else { return }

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
