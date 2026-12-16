import AppKit
import SwiftUI

struct FontSetupPickerPopoverView: View {
    static let defaultSampleText = "永和九年歲在癸丑暮春之初"
    static let popoverSize = NSSize(width: 340, height: 480)
    private static let maxRenderedFonts = 500

    let configuredFontsProvider: @MainActor @Sendable () async -> [String: String]
    let onSelectFont: (InstalledCJKFont) -> Void
    let onDismiss: () -> Void

    @State private var configuredFonts: [String: String] = [:]
    @State private var installedFonts: [InstalledCJKFont] = []
    @State private var isLoading = true
    @State private var searchQuery = ""
    @State private var sampleText = Self.defaultSampleText
    @State private var activeFont: InstalledCJKFont?
    @State private var missingChars: Set<Character> = []
    @State private var hoveredID: String?
    @FocusState private var isSearchFocused: Bool

    private var effectiveSampleText: String {
        sampleText.isEmpty ? Self.defaultSampleText : sampleText
    }

    private var mergedFonts: [InstalledCJKFont] {
        var list = installedFonts
        let known = Set(list.map(\.postscriptName))
        for ps in configuredFonts.keys.sorted() where !known.contains(ps) {
            list.append(InstalledCJKFont(
                postscriptName: ps,
                englishName: ps,
                chineseName: "",
                isUserFont: true,
                hasExtBPlus: false
            ))
        }
        return list
    }

    private var filteredFonts: [InstalledCJKFont] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return mergedFonts
            .filter { font in
                guard !query.isEmpty else { return true }
                if font.postscriptName.lowercased().contains(query) { return true }
                if font.englishName.lowercased().contains(query) { return true }
                if font.chineseName.lowercased().contains(query) { return true }
                if let alias = configuredFonts[font.postscriptName],
                   alias.lowercased().contains(query) {
                    return true
                }
                return false
            }
            .sorted { lhs, rhs in
                let lhsConf = configuredFonts[lhs.postscriptName] != nil
                let rhsConf = configuredFonts[rhs.postscriptName] != nil
                if lhsConf != rhsConf { return lhsConf && !rhsConf }
                if lhs.isUserFont != rhs.isUserFont { return lhs.isUserFont && !rhs.isUserFont }
                return lhs.displayTitle.localizedStandardCompare(rhs.displayTitle) == .orderedAscending
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("CJK Font Setup")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                if !isLoading {
                    Text("\(filteredFonts.count) fonts")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }

            // Search input
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                TextField("Search Chinese, English, or PostScript name…", text: $searchQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .focused($isSearchFocused)
                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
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

            // Editable specimen input
            TextField(Self.defaultSampleText, text: $sampleText)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 11))
                .accessibilityLabel("Preview sample text")

            // Live specimen preview
            VStack(alignment: .leading, spacing: 4) {
                Text(specimenAttributedString)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, minHeight: 56, maxHeight: 56, alignment: .leading)
                    .clipped()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.primary.opacity(0.04))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                    )

                HStack(spacing: 6) {
                    if let activeFont {
                        Text(activeFont.postscriptName)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        if !missingChars.isEmpty {
                            Text("Missing: \(missingSummary)")
                                .font(.system(size: 10))
                                .foregroundStyle(.red)
                                .lineLimit(1)
                        }
                    }
                }
                .frame(height: 14)
            }

            Divider()

            // Font list
            if isLoading {
                VStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Scanning installed CJK fonts…")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filteredFonts.isEmpty {
                Text("No matching CJK fonts found.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(filteredFonts.prefix(Self.maxRenderedFonts)) { font in
                            fontRow(font)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(12)
        .frame(width: Self.popoverSize.width, height: Self.popoverSize.height)
        .task {
            isSearchFocused = true
            async let loadedFonts = Task.detached(priority: .userInitiated) {
                NativeFontCatalog.shared.installedCJKFonts()
            }.value
            async let loadedConfigured = configuredFontsProvider()
            installedFonts = await loadedFonts
            configuredFonts = await loadedConfigured
            isLoading = false
            if activeFont == nil, let first = filteredFonts.first {
                updateActiveFont(first)
            }
        }
        .onChange(of: sampleText) { _, _ in
            if let current = activeFont {
                refreshMissingChars(for: current)
            }
        }
    }

    private var specimenAttributedString: AttributedString {
        var result = AttributedString()
        let sample = effectiveSampleText
        let psName = activeFont?.postscriptName

        for ch in sample {
            if missingChars.contains(ch) {
                var part = AttributedString("〇")
                part.font = .system(size: 20)
                part.foregroundColor = .red.opacity(0.85)
                result.append(part)
            } else {
                var part = AttributedString(String(ch))
                if let psName, !psName.isEmpty {
                    part.font = .custom(psName, size: 22)
                } else {
                    part.font = .system(size: 22)
                }
                part.foregroundColor = .primary
                result.append(part)
            }
        }
        return result
    }

    private var missingSummary: String {
        let ordered = effectiveSampleText.filter { missingChars.contains($0) }
        var seen = Set<Character>()
        let unique = ordered.filter { seen.insert($0).inserted }
        return unique.prefix(4).map { ch in
            let cp = ch.unicodeScalars.first.map { String(format: "U+%04X", $0.value) } ?? ""
            return "\(ch) (\(cp))"
        }.joined(separator: ", ")
    }

    private func updateActiveFont(_ font: InstalledCJKFont) {
        activeFont = font
        refreshMissingChars(for: font)
    }

    private func refreshMissingChars(for font: InstalledCJKFont) {
        let sample = effectiveSampleText
        let ps = font.postscriptName
        missingChars = NativeFontCatalog.shared.missingCharacters(in: sample, postscriptName: ps)
    }

    private func fontRow(_ font: InstalledCJKFont) -> some View {
        let isHovered = hoveredID == font.id
        let isActive = activeFont?.id == font.id
        let configuredAlias = configuredFonts[font.postscriptName]

        return Button {
            onSelectFont(font)
            onDismiss()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                fontRowHeader(font, configuredAlias: configuredAlias)

                Text(font.postscriptName)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(rowBackgroundColor(isHovered: isHovered, isActive: isActive))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            handleRowHover(hovering, for: font)
        }
    }

    private func fontRowHeader(_ font: InstalledCJKFont, configuredAlias: String?) -> some View {
        HStack(spacing: 6) {
            Text(font.displayTitle)
                .font(.system(size: 12))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 4)

            if let alias = configuredAlias {
                fontBadge(
                    alias,
                    font: .system(size: 10, weight: .medium, design: .monospaced),
                    foreground: Color.accentColor,
                    fill: Color.accentColor.opacity(0.14)
                )
            }

            if font.hasExtBPlus {
                fontBadge(
                    "Ext-B+",
                    font: .system(size: 9, weight: .medium),
                    foreground: .secondary,
                    fill: Color.primary.opacity(0.08)
                )
            }
        }
    }

    private func fontBadge(_ label: String, font: Font, foreground: Color, fill: Color) -> some View {
        Text(label)
            .font(font)
            .foregroundStyle(foreground)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Capsule().fill(fill))
    }

    private func rowBackgroundColor(isHovered: Bool, isActive: Bool) -> Color {
        if isHovered { return Color.accentColor.opacity(0.14) }
        return isActive ? Color.primary.opacity(0.05) : Color.clear
    }

    private func handleRowHover(_ hovering: Bool, for font: InstalledCJKFont) {
        if hovering {
            if hoveredID != font.id {
                hoveredID = font.id
            }
            if activeFont?.id != font.id {
                updateActiveFont(font)
            }
        } else if hoveredID == font.id {
            hoveredID = nil
        }
    }
}
