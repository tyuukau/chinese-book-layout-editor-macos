//
//  FindSettingsView.swift
//  Adapted from CotEditor (Apache License 2.0, © 2022-2026 1024jp)
//

import SwiftUI

struct FindSettingsView: View {
    var includesInFileOptions: Bool = true

    @AppStorage(FindDefaultsKey.isWrap) private var findIsWrap = true
    @AppStorage(FindDefaultsKey.searchesIncrementally) private var findSearchesIncrementally = true

    @AppStorage(FindDefaultsKey.textIsLiteralSearch) private var findTextIsLiteralSearch = false
    @AppStorage(FindDefaultsKey.textIgnoresDiacriticMarks) private var findTextIgnoresDiacriticMarks = false
    @AppStorage(FindDefaultsKey.textIgnoresWidth) private var findTextIgnoresWidth = false

    @AppStorage(FindDefaultsKey.regexIsSingleline) private var findRegexIsSingleline = false
    @AppStorage(FindDefaultsKey.regexIsMultiline) private var findRegexIsMultiline = true
    @AppStorage(FindDefaultsKey.regexUsesUnicodeBoundaries) private var findRegexUsesUnicodeBoundaries = false
    @AppStorage(FindDefaultsKey.regexUnescapesReplacementString) private var findRegexUnescapesReplacementString = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Advanced Find Options")
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .controlSize(.regular)

            if includesInFileOptions {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Wrap search around", isOn: $findIsWrap)
                        .help("Continue searching from the other end of the document.")
                    Toggle("Search incrementally", isOn: $findSearchesIncrementally)
                        .help("Highlight and jump to matches as you type.")
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Textual Search")
                    .fontWeight(.semibold)
                Toggle("Distinguish characters strictly", isOn: $findTextIsLiteralSearch)
                    .help("Exact character-by-character equivalence.")
                Toggle("Ignore diacritical marks", isOn: $findTextIgnoresDiacriticMarks)
                    .help("Search ignores diacritical marks (for example, ö = o).")
                Toggle("Ignore width differences", isOn: $findTextIgnoresWidth)
                    .help("Search ignores width differences in character forms (for example, ａ = a).")
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Regular Expression Search")
                    .fontWeight(.semibold)
                Toggle("Dot matches line separators", isOn: $findRegexIsSingleline)
                    .help("Allow . to match any character, including newline characters (singleline).")
                Toggle("Anchors match lines", isOn: $findRegexIsMultiline)
                    .help("Allow ^ and $ to match the start and end of lines (multiline).")
                Toggle("Use Unicode word boundaries", isOn: $findRegexUsesUnicodeBoundaries)
                    .help("Use Unicode Standard Annex #29 to determine word boundaries.")
                Toggle("Unescape replacement text", isOn: $findRegexUnescapesReplacementString)
                    .help("Interpret backslash escape sequences (\\n, \\t, etc.) in the replacement text.")
            }
        }
        .controlSize(.small)
        .padding(14)
        .fixedSize()
    }
}
