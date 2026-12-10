//
//  FindPanelResultView.swift
//  Adapted from CotEditor (Apache License 2.0, © 2015-2026 1024jp)
//

import AppKit
import SwiftUI

struct FindPanelResultView: View {
    @MainActor
    @Observable
    final class Model {
        var matches: [FindAllMatch] = []
        var findString: String = ""
        weak var target: NSTextView?
    }

    var model: Model

    @State private var documentName: String?
    @State private var selection: Set<FindAllMatch.ID> = []
    @State private var sortOrder = [KeyPathComparator(\FindAllMatch.range.location)]

    @AppStorage(FindDefaultsKey.resultViewFontSize) private var fontSize: Double = 11

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Button {
                    NSApp.sendAction(#selector(FindPanelContentViewController.closeResultView(_:)), to: nil, from: nil)
                } label: {
                    Image(systemName: "chevron.up")
                        .fontWeight(.medium)
                        .imageScale(.small)
                }
                .buttonStyle(.borderless)
                .help("Close the find results.")

                let countText = model.matches.count == 1 ? "1 match" : "\(model.matches.count) matches"
                Text("Found \(countText) in “\(documentName ?? "Untitled").”")
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .padding(.horizontal, 14)

            Text("Find text: \(model.findString)")
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.horizontal, 14)

            Table(model.matches, selection: $selection, sortOrder: $sortOrder) {
                TableColumn("Line", value: \.range.location) { match in
                    Text(match.lineNumber, format: .number)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .padding(.vertical, -2)
                }
                .width(min: 32, ideal: 42, max: 68)
                .alignment(.trailing)

                TableColumn("Matched Text") { match in
                    Text(match.attributedLineString(offset: 16))
                        .truncationMode(.tail)
                        .padding(.vertical, -2)
                }
            }
            .environment(\.defaultMinListRowHeight, 20)
            .tableStyle(.bordered)
            .font(.system(size: fontSize))
            .copyable(
                model.matches
                    .filter { selection.contains($0.id) }
                    .map(\.lineString)
            )
            .onChange(of: selection) { _, newValue in
                if newValue.count > 1 {
                    let validIDs = Set(model.matches.map(\.id))
                    let pruned = newValue.intersection(validIDs)
                    if pruned != newValue {
                        selection = pruned
                    }
                }
                guard newValue.count == 1, let id = newValue.first else { return }
                selectMatch(id)
            }
            .onChange(of: sortOrder) { _, newValue in
                model.matches.sort(using: newValue)
            }
            .onChange(of: model.target, initial: true) { _, newTarget in
                documentName = newTarget?.findResultDocumentName
            }
            .contextMenu {
                Menu("Text Size") {
                    Button("Bigger", systemImage: "textformat.size.larger") {
                        fontSize = min(fontSize + 1, 24)
                    }
                    Button("Smaller", systemImage: "textformat.size.smaller") {
                        fontSize = max(fontSize - 1, NSFont.smallSystemFontSize)
                    }
                    Button("Reset to Default", systemImage: "textformat.size") {
                        fontSize = 11
                    }
                }
            }
        }
        .controlSize(.small)
        .padding(.top, 8)
        .frame(minHeight: 0)
        .accessibilityLabel("Find Result")
    }

    private func selectMatch(_ id: FindAllMatch.ID) {
        guard let match = model.matches.first(where: { $0.id == id }),
              let textView = model.target,
              textView.string.utf16Length >= match.range.upperBound
        else { return }

        if let editorTextView = textView as? EditorTextView {
            editorTextView.onSelectMatchRange?(match.range)
        }
        textView.setSelectedRange(match.range)
        textView.scrollRangeToVisible(match.range)
        textView.showFindIndicator(for: match.range)
    }
}

private extension NSTextView {
    var findResultDocumentName: String? {
        if let doc = window?.windowController?.document as? NSDocument {
            return doc.displayName
        }
        return window?.title
    }
}

extension FindAllMatch {
    func attributedLineString(offset: Int) -> AttributedString {
        var attributed = AttributedString(lineString)

        for highlight in highlights {
            guard let range = Range(highlight.range, in: attributed) else { continue }
            attributed[range].backgroundColor = Color(nsColor: highlight.value)
        }

        if let range = Range(NSRange(location: inlineLocation, length: 0), in: attributed) {
            attributed.truncateHead(until: range.lowerBound, offset: offset)
        }

        return attributed
    }
}
