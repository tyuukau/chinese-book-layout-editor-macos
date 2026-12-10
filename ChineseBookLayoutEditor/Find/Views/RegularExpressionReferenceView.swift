//
//  RegularExpressionReferenceView.swift
//  Adapted from CotEditor (Apache License 2.0, © 2021-2026 1024jp)
//

import SwiftUI

private struct RegexRefDefinition: Identifiable {
    let term: String
    let description: String
    var id: String { term }

    static let characters: [Self] = [
        .init(term: ".", description: "any character"),
        .init(term: "\\R", description: "line break"),
        .init(term: "\\t", description: "tab character"),
        .init(term: "\\w", description: "word character"),
        .init(term: "\\s", description: "whitespace character"),
        .init(term: "\\S", description: "non-whitespace character"),
        .init(term: "\\d", description: "decimal digit"),
        .init(term: "[A-Z]", description: "any character in the range A to Z"),
        .init(term: "[^A-Z]", description: "any character not in the range A to Z"),
    ]

    static let anchors: [Self] = [
        .init(term: "^", description: "beginning of the line"),
        .init(term: "$", description: "end of the line"),
        .init(term: "\\b", description: "word boundary"),
    ]

    static let quantifiers: [Self] = [
        .init(term: "?", description: "0 or 1 time"),
        .init(term: "*", description: "0 or more times"),
        .init(term: "+", description: "1 or more times"),
        .init(term: "{n,m}", description: "at least n but not more than m times"),
        .init(term: "{n,}", description: "at least n times"),
        .init(term: "{,n}", description: "at least 0 but not more than n times"),
        .init(term: "{n}", description: "n times"),
    ]

    static let extendedGroups: [Self] = [
        .init(term: "(?=subexp)", description: "look-ahead"),
        .init(term: "(?<=subexp)", description: "look-behind"),
    ]

    static let backReference: [Self] = [
        .init(term: "$1", description: "first capture group"),
    ]
}

struct RegularExpressionReferenceView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Basic Regular Expression Syntax")
                .font(.headline)

            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    RegexDefinitionList(RegexRefDefinition.characters, title: "Characters")
                    RegexDefinitionList(RegexRefDefinition.anchors, title: "Anchors")
                }

                Divider()

                VStack(alignment: .leading, spacing: 12) {
                    RegexDefinitionList(RegexRefDefinition.quantifiers, title: "Quantifiers")
                    RegexDefinitionList(RegexRefDefinition.extendedGroups, title: "Extended Groups")
                    RegexDefinitionList(RegexRefDefinition.backReference, title: "Back Reference")
                }
            }

            HStack {
                Spacer()
                Text("Syntax conforms to [ICU Regular Expressions](https://unicode-org.github.io/icu/userguide/strings/regexp.html).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .fixedSize()
    }
}

private struct RegexDefinitionList: View {
    let definitions: [RegexRefDefinition]
    let title: String

    init(_ definitions: [RegexRefDefinition], title: String) {
        self.definitions = definitions
        self.title = title
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 10, verticalSpacing: 3) {
                ForEach(definitions) { item in
                    GridRow {
                        Text(item.term)
                            .font(.system(size: 11, design: .monospaced))
                            .gridColumnAlignment(.trailing)
                        Text(item.description)
                            .font(.system(size: 11))
                    }
                }
            }
        }
    }
}
