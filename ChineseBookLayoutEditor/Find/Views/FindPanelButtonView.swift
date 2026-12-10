//
//  FindPanelButtonView.swift
//  Adapted from CotEditor (Apache License 2.0, © 2022-2026 1024jp)
//

import AppKit
import SwiftUI

struct FindPanelButtonView: View {
    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Menu("Find All") {
                Button("Highlight All", systemImage: "highlighter") {
                    performAction(.highlight)
                }
                Button("Select All", systemImage: "character.textbox") {
                    performAction(.selectAll)
                }
                Divider()
                Button("Unhighlight", systemImage: "eraser") {
                    performAction(.unhighlight)
                }
            } primaryAction: {
                performAction(.findAll)
            }
            .fixedSize()
            .help("Find and list all matches.")

            Button("Replace All") {
                performAction(.replaceAll)
            }
            .help("Replace all matches with the replacement text.")

            Spacer()

            Button("Replace") {
                performAction(.replaceAndFind)
            }
            .help("Replace the current selection with the replacement text, then find the next match.")

            navigationButtons
        }
        .padding(.top, 8)
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var navigationButtons: some View {
        let group = ControlGroup {
            Button {
                performAction(.previousMatch)
            } label: {
                Label("Find Previous", systemImage: "chevron.backward")
            }
            .help("Find previous match (⇧⌘G).")

            Button {
                performAction(.nextMatch)
            } label: {
                Label("Find Next", systemImage: "chevron.forward")
            }
            .help("Find next match (⌘G).")
        }
        .labelStyle(.iconOnly)

        if #available(macOS 26.0, *) {
            group
                .buttonSizing(.flexible)
                .frame(width: 70)
        } else {
            group
                .frame(width: 70)
        }
    }

    private func performAction(_ action: TextFinder.Action) {
        let sender = NSControl()
        sender.tag = action.rawValue
        NSApp.sendAction(#selector((any TextFinderClient).performEditorTextFinderAction(_:)), to: nil, from: sender)
    }
}
