import Foundation
import SwiftUI

struct UnicodeScalarInfo: Identifiable, Hashable {
    let id: Int
    let character: String
    let codePoint: String
    let unicodeName: String
    let utf8Hex: String
    let utf16Hex: String

    static func inspect(_ text: String) -> [UnicodeScalarInfo] {
        text.unicodeScalars.enumerated().map { index, scalar in
            let codePoint = String(format: "U+%04X", scalar.value)
            let name = unicodeScalarName(scalar)
            let charStr = String(scalar)
            let utf8Hex = charStr.utf8.map { String(format: "%02X", $0) }.joined(separator: " ")
            let utf16Hex = charStr.utf16.map { String(format: "%04X", $0) }.joined(separator: " ")
            return UnicodeScalarInfo(
                id: index,
                character: charStr,
                codePoint: codePoint,
                unicodeName: name,
                utf8Hex: utf8Hex,
                utf16Hex: utf16Hex
            )
        }
    }

    private static func unicodeScalarName(_ scalar: Unicode.Scalar) -> String {
        let cfStr = NSMutableString(string: String(scalar)) as CFMutableString
        if CFStringTransform(cfStr, nil, kCFStringTransformToUnicodeName, false) {
            let raw = cfStr as String
            if raw.hasPrefix("\\N{"), raw.hasSuffix("}") {
                return String(raw.dropFirst(3).dropLast())
            }
            return raw
        }
        return scalar.properties.name ?? "UNKNOWN"
    }
}

struct CharacterInspectorView: View {
    let selectedText: String

    private var scalars: [UnicodeScalarInfo] {
        UnicodeScalarInfo.inspect(selectedText)
    }

    var body: some View {
        if scalars.isEmpty {
            ContentUnavailableView(
                "No Character",
                systemImage: "character",
                description: Text("Place the cursor on or select a character to inspect its Unicode details.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(scalars) { info in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 12) {
                                Text(info.character)
                                    .font(.system(size: 36))
                                    .frame(width: 56, height: 56)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(Color.primary.opacity(0.05))
                                    )

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(info.codePoint)
                                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    Text(info.unicodeName)
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                            }

                            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 8, verticalSpacing: 4) {
                                GridRow {
                                    Text("UTF-8:")
                                        .foregroundStyle(.secondary)
                                        .gridColumnAlignment(.trailing)
                                    Text(info.utf8Hex)
                                        .font(.system(size: 11, design: .monospaced))
                                        .textSelection(.enabled)
                                }
                                GridRow {
                                    Text("UTF-16:")
                                        .foregroundStyle(.secondary)
                                    Text(info.utf16Hex)
                                        .font(.system(size: 11, design: .monospaced))
                                        .textSelection(.enabled)
                                }
                            }
                            .font(.system(size: 11))
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.primary.opacity(0.03))
                        )
                    }
                }
                .padding(10)
            }
        }
    }
}
