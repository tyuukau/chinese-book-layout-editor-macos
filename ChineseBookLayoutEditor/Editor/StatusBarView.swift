import SwiftUI

struct StatusBarView: View {
    static let height: CGFloat = 24

    let state: CtexDocumentState

    private var formattedCJKVCount: String {
        let currentText = state.currentCJKVCount.map { $0.formatted() } ?? "—"
        if state.projectRootURL != nil {
            return "CJKV: \(currentText) / \(state.projectCJKVCount.formatted())"
        }
        return "CJKV: \(currentText)"
    }

    var body: some View {
        HStack(spacing: 12) {
            Text("Ln \(state.cursorLine), Col \(state.cursorColumn)")
                .monospacedDigit()

            Divider()
                .frame(height: 10)

            Text(formattedCJKVCount)
                .monospacedDigit()
                .help("CJKV character count (current .ctex / whole project)")

            Spacer()

            Text("UTF-8")
            Text("CTEX")
        }
        .font(.system(size: 11))
        .lineLimit(1)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
}
