import SwiftUI

enum AnnotationColorOption: String, CaseIterable, Identifiable {
    case `default` = ""
    case red = ".red"
    case black = ".black"
    case blue = ".blue"
    case green = ".green"
    case amber = ".amber"
    case purple = ".purple"
    case gray = ".gray"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .default: return "Default color"
        case .red: return "Red (.red)"
        case .black: return "Black (.black)"
        case .blue: return "Blue (.blue)"
        case .green: return "Green (.green)"
        case .amber: return "Amber (.amber)"
        case .purple: return "Purple (.purple)"
        case .gray: return "Gray (.gray)"
        }
    }

    var previewColor: Color {
        switch self {
        case .default, .black: return .primary
        case .red: return .red
        case .blue: return .blue
        case .green: return .green
        case .amber: return .orange
        case .purple: return .purple
        case .gray: return .gray
        }
    }
}

enum AnnotationMarkPosition: String, CaseIterable, Identifiable {
    case side = ""
    case left = ".l"
    case right = ".r"
    case center = ".c"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .side: return "Side"
        case .left: return ".l"
        case .right: return ".r"
        case .center: return ".c"
        }
    }
}

enum AnnotationToneCorner: String, CaseIterable, Identifiable {
    case bl = ".bl"
    case tl = ".tl"
    case tr = ".tr"
    case br = ".br"

    var id: String { rawValue }
    var label: String { rawValue }
}

enum AnnotationLineSide: String, CaseIterable, Identifiable {
    case auto = ""
    case left = ".l"
    case right = ".r"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: return "Auto"
        case .left: return ".l"
        case .right: return ".r"
        }
    }
}

struct AnnotationPickerPopoverView: View {
    let onSelectSpec: (String) -> Void
    let onDismiss: () -> Void

    @State private var selectedColor: AnnotationColorOption = .default
    @State private var selectedMarkPos: AnnotationMarkPosition = .side
    @State private var selectedToneCorner: AnnotationToneCorner = .bl
    @State private var selectedLineSide: AnnotationLineSide = .auto
    @State private var hoveredKey: String?

    nonisolated static let sideMarks = ["oc", "fc", "os", "fs", "fe", "be", "ot", "ft", "od", "fd", "osq", "fsq", "hfl", "hfr"]
    nonisolated static let toneMarks = ["oc", "fc", "hc"]
    nonisolated static let lineMarks = ["sl", "wl", "dl", "dsl", "dtl", "ob", "fb"]
    nonisolated static let boxMarks = ["ox", "fx", "orx", "frx", "ocx", "fcx", "ocir", "fcir"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Annotation Mark")
                    .font(.system(size: 12, weight: .semibold))

                Spacer()

                Picker("Color", selection: $selectedColor) {
                    ForEach(AnnotationColorOption.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .labelsHidden()
                .frame(width: 138)
            }

            Divider()

            // Side Marks
            HStack {
                sectionHeader("Side Marks")
                Spacer()
                Picker("Mark Position", selection: $selectedMarkPos) {
                    ForEach(AnnotationMarkPosition.allCases) { pos in
                        Text(pos.label).tag(pos)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            grid(columns: 4, ids: Self.sideMarks, section: "mark") { id in
                var parts = [id]
                if selectedMarkPos != .side { parts.append(selectedMarkPos.rawValue) }
                if selectedColor != .default { parts.append(selectedColor.rawValue) }
                return parts.joined(separator: ", ")
            }

            // Tone Marks
            HStack {
                sectionHeader("Tone Marks")
                Spacer()
                Picker("Tone Corner", selection: $selectedToneCorner) {
                    ForEach(AnnotationToneCorner.allCases) { corner in
                        Text(corner.label).tag(corner)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            grid(columns: 3, ids: Self.toneMarks, section: "tone") { id in
                var parts = [id, selectedToneCorner.rawValue]
                if selectedColor != .default { parts.append(selectedColor.rawValue) }
                return parts.joined(separator: ", ")
            }

            // Line Marks
            HStack {
                sectionHeader("Line Marks")
                Spacer()
                Picker("Line Side", selection: $selectedLineSide) {
                    ForEach(AnnotationLineSide.allCases) { side in
                        Text(side.label).tag(side)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            grid(columns: 5, ids: Self.lineMarks, section: "line") { id in
                var parts = [id]
                if selectedLineSide != .auto { parts.append(selectedLineSide.rawValue) }
                if selectedColor != .default { parts.append(selectedColor.rawValue) }
                return parts.joined(separator: ", ")
            }

            // Boxes
            sectionHeader("Boxes")
            grid(columns: 4, ids: Self.boxMarks, section: "box") { id in
                var parts = [id]
                if selectedColor != .default { parts.append(selectedColor.rawValue) }
                return parts.joined(separator: ", ")
            }
        }
        .padding(12)
        .frame(width: 310)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.secondary)
    }

    private func grid(
        columns: Int,
        ids: [String],
        section: String,
        specBuilder: @escaping (String) -> String
    ) -> some View {
        let rows = stride(from: 0, to: ids.count, by: columns).map {
            Array(ids[$0..<min($0 + columns, ids.count)])
        }

        return Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(row, id: \.self) { id in
                        let glyphID = (id == "hc")
                            ? ((selectedToneCorner == .tr || selectedToneCorner == .br) ? "hcr" : "hcl")
                            : id
                        markButton(id: id, glyphID: glyphID, key: "\(section)-\(id)") {
                            onSelectSpec(specBuilder(id))
                            onDismiss()
                        }
                    }
                    if row.count < columns {
                        ForEach(0..<(columns - row.count), id: \.self) { _ in
                            Color.clear.frame(height: 1)
                        }
                    }
                }
            }
        }
    }

    private func markButton(
        id: String,
        glyphID: String,
        key: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                AnnotationMarkGlyph(id: glyphID, color: selectedColor.previewColor)
                    .frame(width: 18, height: 18)

                Text(id)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(hoveredKey == key ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Color.primary.opacity(hoveredKey == key ? 0.25 : 0.08), lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
        .help("\\m[\(id)]")
        .onHover { hovering in
            hoveredKey = hovering ? key : (hoveredKey == key ? nil : hoveredKey)
        }
    }
}

private enum AnnotationSVGLoader {
    private static let fileMap: [String: String] = [
        "oc": "outlined-circle",
        "fc": "filled-circle",
        "os": "outlined-sesame",
        "fs": "filled-sesame",
        "fe": "fisheye",
        "be": "bullseye",
        "ot": "outlined-triangle",
        "ft": "filled-triangle",
        "od": "outlined-diamond",
        "fd": "filled-diamond",
        "osq": "outlined-square",
        "fsq": "filled-square",
        "hfl": "half-filled-left",
        "hfr": "half-filled-right",
        "hcl": "half-circle-left",
        "hcr": "half-circle-right"
    ]

    private static let inlineSVGs: [String: String] = [
        "sl": #"<line x1="10" y1="2.5" x2="10" y2="17.5" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>"#,
        "wl": #"<path d="M10 2.5 C12 4, 12 5.5, 10 7 C8 8.5, 8 10, 10 11.5 C12 13, 12 14.5, 10 17.5" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>"#,
        "dl": #"<line x1="8" y1="2.5" x2="8" y2="17.5" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/><line x1="12" y1="2.5" x2="12" y2="17.5" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/>"#,
        "dsl": #"<line x1="10" y1="2.5" x2="10" y2="17.5" stroke="currentColor" stroke-width="1.6" stroke-dasharray="3.5,2.5"/>"#,
        "dtl": #"<line x1="10" y1="2.5" x2="10" y2="17.5" stroke="currentColor" stroke-width="1.8" stroke-dasharray="0.1,3.5" stroke-linecap="round"/>"#,
        "ob": #"<rect x="8" y="3" width="4" height="14" fill="none" stroke="currentColor" stroke-width="1.4"/>"#,
        "fb": #"<rect x="8.5" y="3" width="3" height="14" fill="currentColor"/>"#,
        "ox": #"<rect x="4" y="4" width="12" height="12" fill="none" stroke="currentColor" stroke-width="1.5"/>"#,
        "fx": #"<rect x="4" y="4" width="12" height="12" fill="currentColor" opacity="0.35"/><rect x="4" y="4" width="12" height="12" fill="none" stroke="currentColor" stroke-width="1.5"/>"#,
        "orx": #"<rect x="4" y="4" width="12" height="12" rx="3" fill="none" stroke="currentColor" stroke-width="1.5"/>"#,
        "frx": #"<rect x="4" y="4" width="12" height="12" rx="3" fill="currentColor" opacity="0.35"/><rect x="4" y="4" width="12" height="12" rx="3" fill="none" stroke="currentColor" stroke-width="1.5"/>"#,
        "ocx": #"<polygon points="7,4 13,4 16,7 16,13 13,16 7,16 4,13 4,7" fill="none" stroke="currentColor" stroke-width="1.5"/>"#,
        "fcx": #"<polygon points="7,4 13,4 16,7 16,13 13,16 7,16 4,13 4,7" fill="currentColor" opacity="0.35"/><polygon points="7,4 13,4 16,7 16,13 13,16 7,16 4,13 4,7" fill="none" stroke="currentColor" stroke-width="1.5"/>"#,
        "ocir": #"<circle cx="10" cy="10" r="6" fill="none" stroke="currentColor" stroke-width="1.5"/>"#,
        "fcir": #"<circle cx="10" cy="10" r="6" fill="currentColor" opacity="0.35"/><circle cx="10" cy="10" r="6" fill="none" stroke="currentColor" stroke-width="1.5"/>"#
    ]

    @MainActor
    private static var cache: [String: NSImage] = [:]

    private static var submoduleAnnotationsDir: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Editor
            .deletingLastPathComponent() // ChineseBookLayoutEditor
            .deletingLastPathComponent() // repo root
            .appendingPathComponent("chinese-book-layout-editor/assets/annotations", isDirectory: true)
    }

    @MainActor
    static func image(for id: String) -> NSImage? {
        if let cached = cache[id] {
            return cached
        }

        let loaded: NSImage?
        if let filename = fileMap[id] {
            var resolvedURL = Bundle.main.url(forResource: filename, withExtension: "svg", subdirectory: "annotations")
            if resolvedURL == nil,
               ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
                || Bundle.main.bundlePath.contains("/DerivedData/") {
                resolvedURL = submoduleAnnotationsDir.appendingPathComponent("\(filename).svg")
            }
            if let url = resolvedURL,
               let rawSVG = try? String(contentsOf: url, encoding: .utf8) {
                let paddedSVG = padSVGViewBox(rawSVG, fraction: 0.10)
                loaded = paddedSVG.data(using: .utf8).flatMap { NSImage(data: $0) }
            } else {
                loaded = nil
            }
        } else if let inner = inlineSVGs[id] {
            let markup = #"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20">"# + inner + "</svg>"
            loaded = markup.data(using: .utf8).flatMap { NSImage(data: $0) }
        } else {
            loaded = nil
        }

        if let loaded {
            loaded.isTemplate = true
            cache[id] = loaded
        }
        return loaded
    }

    private static func padSVGViewBox(_ svg: String, fraction: Double) -> String {
        guard let attrRange = svg.range(of: #"viewBox\s*=\s*(?:"([^"]+)"|'([^']+)')"#, options: .regularExpression) else {
            return svg
        }
        let attr = String(svg[attrRange])
        guard let firstQuote = attr.firstIndex(where: { $0 == "\"" || $0 == "'" }),
              let lastQuote = attr.lastIndex(where: { $0 == "\"" || $0 == "'" }),
              firstQuote < lastQuote else {
            return svg
        }
        let inner = attr[attr.index(after: firstQuote)..<lastQuote]
        let nums = inner.split(whereSeparator: { $0.isWhitespace || $0 == "," }).compactMap { Double($0) }
        guard nums.count == 4 else { return svg }

        let pad = max(nums[2], nums[3]) * fraction
        let newViewBox = String(
            format: #"viewBox="%.3f %.3f %.3f %.3f""#,
            nums[0] - pad,
            nums[1] - pad,
            nums[2] + pad * 2,
            nums[3] + pad * 2
        )
        return svg.replacingCharacters(in: attrRange, with: newViewBox)
    }
}

private struct AnnotationMarkGlyph: View {
    let id: String
    let color: Color

    var body: some View {
        if let nsImage = AnnotationSVGLoader.image(for: id) {
            Image(nsImage: nsImage)
                .resizable()
                .renderingMode(.template)
                .aspectRatio(contentMode: .fit)
                .foregroundStyle(color)
        } else {
            Image(systemName: "circle")
                .foregroundStyle(color)
        }
    }
}
