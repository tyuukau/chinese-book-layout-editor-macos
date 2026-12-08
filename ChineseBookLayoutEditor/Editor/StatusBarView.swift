import SwiftUI

struct StatusBarView: View {
    let state: CtexDocumentState

    var body: some View {
        HStack(spacing: 12) {
            Text("Ln \(state.cursorLine), Col \(state.cursorColumn)")
                .monospacedDigit()

            Divider()
                .frame(height: 10)

            Text("CJK: \(state.cjkCharacterCount)")
                .monospacedDigit()

            Text("Chars: \(state.totalCharacterCount)")
                .monospacedDigit()

            Spacer()

            Text("UTF-8")
            Text("CTEX")
        }
        .font(.system(size: 11))
        .lineLimit(1)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .frame(height: 24)
        .background(.bar)
    }
}
