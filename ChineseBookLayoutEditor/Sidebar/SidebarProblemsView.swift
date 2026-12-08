import SwiftUI

struct SidebarProblemsView: View {
    let problems: [CtexProblem]
    let onJumpToLine: (Int) -> Void

    var body: some View {
        if problems.isEmpty {
            ContentUnavailableView(
                "No Problems",
                systemImage: "checkmark.circle",
                description: Text("No syntax or brace issues detected in the current document.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List(problems) { problem in
                Button {
                    onJumpToLine(problem.lineNumber)
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: problem.severity == .error ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(problem.severity == .error ? Color.red : Color.yellow)
                            .font(.system(size: 12))
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(problem.message)
                                .font(.system(size: 12))
                                .foregroundStyle(.primary)
                            Text("Line \(problem.lineNumber), Col \(problem.column)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .listStyle(.sidebar)
        }
    }
}
