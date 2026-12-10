//
//  FindPanelFieldView.swift
//  Adapted from CotEditor (Apache License 2.0, © 2016-2026 1024jp)
//

import AppKit
import SwiftUI

struct FindPanelFieldView: View {
    @AppStorage(FindDefaultsKey.usesRegularExpression) private var usesRegularExpression = false
    @AppStorage(FindDefaultsKey.ignoresCase) private var ignoresCase = false
    @AppStorage(FindDefaultsKey.matchesFullWord) private var matchesFullWord = false
    @AppStorage(FindDefaultsKey.inSelection) private var inSelection = false
    @AppStorage(FindDefaultsKey.regexUnescapesReplacementString) private var unescapesReplacementString = true

    @Bindable private var settings: TextFinderSettings = .shared
    @State private var result: FindResult?
    @State private var resultClientIdentifier: ObjectIdentifier?
    @State private var isRegexReferencePresented = false
    @State private var isSettingsPresented = false

    @State private var scrollerThickness: Double = 0
    @State private var findAccessoryWidth: CGFloat = 24
    @State private var replaceAccessoryWidth: CGFloat = 24

    var body: some View {
        VStack(spacing: 8) {
            FindTextField(
                prompt: "Find",
                text: $settings.findString,
                mode: .search,
                isRegularExpression: usesRegularExpression,
                leadingInset: 22,
                trailingInset: max(22, findAccessoryWidth + scrollerThickness),
                isInitialFirstResponder: true,
                action: {
                    let isShift = NSEvent.modifierFlags.contains(.shift)
                    let selector = isShift
                        ? #selector((any TextFinderClient).matchPrevious(_:))
                        : #selector((any TextFinderClient).matchNext(_:))
                    NSApp.sendAction(selector, to: nil, from: nil)
                },
                onTextChange: { _ in
                    if settings.shouldSearchIncrementally {
                        NSApp.sendAction(#selector((any TextFinderClient).incrementalSearch(_:)), to: nil, from: nil)
                    }
                }
            )
            .clipShape(.rect(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.separator))
            .overlay(alignment: .leading) {
                FindHistoryMenu(
                    title: "Recent Searches",
                    defaultKey: FindDefaultsKey.findHistory,
                    systemImage: "magnifyingglass",
                    clearLabel: "Clear Recent Searches",
                    value: $settings.findString
                )
            }
            .overlay(alignment: .trailing) {
                FindPanelFieldAccessoryView(
                    result: findResultMessage,
                    text: $settings.findString
                )
                .padding(.trailing, scrollerThickness)
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                    findAccessoryWidth = width
                }
            }
            .help("Type the text to search for.")
            .frame(height: 26)

            FindTextField(
                prompt: "Replace with",
                text: $settings.replacementString,
                mode: .replacement(unescapes: unescapesReplacementString),
                isRegularExpression: usesRegularExpression,
                leadingInset: 22,
                trailingInset: max(22, replaceAccessoryWidth + scrollerThickness)
            )
            .clipShape(.rect(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.separator))
            .overlay(alignment: .leading) {
                FindHistoryMenu(
                    title: "Recent Replacements",
                    defaultKey: FindDefaultsKey.replaceHistory,
                    systemImage: "pencil",
                    clearLabel: "Clear Recent Replacements",
                    value: $settings.replacementString
                )
            }
            .overlay(alignment: .trailing) {
                FindPanelFieldAccessoryView(
                    result: (result?.action == .replace) ? result?.message : nil,
                    text: $settings.replacementString
                )
                .padding(.trailing, scrollerThickness)
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                    replaceAccessoryWidth = width
                }
            }
            .help("Type the text to replace the found text.")
            .frame(height: 26)

            HStack(alignment: .center, spacing: 10) {
                HStack(alignment: .center, spacing: 4) {
                    Toggle("Regular Expression", isOn: $usesRegularExpression)
                        .help("Search using regular expressions.")
                        .fixedSize()

                    Button {
                        isRegexReferencePresented.toggle()
                    } label: {
                        Image(systemName: "questionmark.circle")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Show a quick reference for regular expression syntax.")
                    .popover(isPresented: $isRegexReferencePresented, arrowEdge: .bottom) {
                        RegularExpressionReferenceView()
                    }
                }

                Toggle("Ignore Case", isOn: $ignoresCase)
                    .help("Ignore case differences when searching.")
                    .fixedSize()

                Toggle("Whole Word", isOn: $matchesFullWord)
                    .help("Restrict textual search results to whole words.")
                    .disabled(usesRegularExpression)
                    .fixedSize()

                Toggle("In Selection", isOn: $inSelection)
                    .help("Search only within the selected text.")
                    .fixedSize()

                Spacer(minLength: 4)

                Button {
                    isSettingsPresented.toggle()
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .buttonStyle(.borderless)
                .help("Show advanced options")
                .popover(isPresented: $isSettingsPresented, arrowEdge: .trailing) {
                    FindSettingsView(includesInFileOptions: true)
                }
            }
            .controlSize(.small)
        }
        .padding(.top, 12)
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .onAppear {
            invalidateScrollerThickness()
        }
        .onChange(of: settings.findString) { _, _ in
            result = nil
            resultClientIdentifier = nil
        }
        .onChange(of: settings.replacementString) { _, _ in
            if result?.action == .replace {
                result = nil
                resultClientIdentifier = nil
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .textFinderDidFind)) { notification in
            guard let payload = notification.object as? TextFinderDidFindPayload else { return }
            result = payload.result
            resultClientIdentifier = payload.clientIdentifier
        }
        .onReceive(NotificationCenter.default.publisher(for: NSTextView.didChangeSelectionNotification)) { notification in
            guard var current = result,
                  current.action == .find,
                  current.currentMatchIndex != nil,
                  let matchedRange = current.matchedRange,
                  let textView = notification.object as? NSTextView,
                  resultClientIdentifier == ObjectIdentifier(textView),
                  textView.selectedRanges.count == 1,
                  textView.selectedRange() != matchedRange
            else { return }
            current.currentMatchIndex = nil
            current.matchedRange = nil
            result = current
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignMainNotification)) { _ in
            result = nil
            resultClientIdentifier = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: NSScroller.preferredScrollerStyleDidChangeNotification)) { _ in
            invalidateScrollerThickness()
        }
    }

    private var findResultMessage: String? {
        guard let result, result.action == .find else { return nil }
        return result.positionMessage ?? result.message
    }

    private func invalidateScrollerThickness() {
        scrollerThickness = NSScroller.preferredScrollerStyle == .legacy
            ? NSScroller.scrollerWidth(for: .small, scrollerStyle: .legacy)
            : 0
    }
}

struct FindPanelFieldAccessoryView: View {
    var result: String?
    @Binding var text: String

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            if let result {
                Text(result)
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .foregroundStyle(.secondary)
                    .background(.background.opacity(0.9))
                    .clipShape(.rect(cornerRadius: 3))
            }

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.borderless)
                .help("Clear")
            }
        }
        .controlSize(.small)
        .padding(.trailing, 5)
    }
}
