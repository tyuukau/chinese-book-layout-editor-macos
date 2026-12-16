import AppKit
import SwiftUI

struct SidebarProblemsView: View {
    let state: CtexDocumentState
    let onOpenFileAtLine: (URL, Int) -> Void
    let onJumpToLine: (Int) -> Void

    @State private var filter: ProblemFilter = .all

    private var allProblems: [CtexProblem] {
        state.problems
    }

    private var errorCount: Int {
        allProblems.filter { $0.severity == .error }.count
    }

    private var warningCount: Int {
        allProblems.filter { $0.severity == .warning }.count
    }

    private var groups: [ProblemGroup] {
        CtexDiagnosticsService.groupedAndSorted(allProblems, filter: filter)
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Spacer(minLength: 0)
                    Picker("Filter", selection: $filter) {
                        ForEach(ProblemFilter.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .controlSize(.small)
                    .fixedSize()
                    Spacer(minLength: 0)
                }

                if errorCount > 0 || warningCount > 0 {
                    HStack(spacing: 8) {
                        if errorCount > 0 {
                            Text("\(errorCount) \(errorCount == 1 ? "error" : "errors")")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.red)
                        }
                        if warningCount > 0 {
                            Text("\(warningCount) \(warningCount == 1 ? "warning" : "warnings")")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.orange)
                        }
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            Divider()

            if groups.isEmpty {
                ContentUnavailableView(
                    allProblems.isEmpty ? "No Problems" : "No Matching Problems",
                    systemImage: allProblems.isEmpty ? "checkmark.circle" : "line.3.horizontal.decrease.circle",
                    description: Text(
                        allProblems.isEmpty
                            ? "No problems."
                            : "No matching problems."
                    )
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(groups) { group in
                        Section("\(group.fileName) (\(group.items.count))") {
                            ForEach(group.items) { problem in
                                problemRow(for: problem)
                            }
                        }
                    }
                }
                .listStyle(.sidebar)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func problemRow(for problem: CtexProblem) -> some View {
        let isError = problem.severity == .error
        let isClickable = (problem.lineNumber ?? 0) > 0

        Button {
            handleSelection(problem)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(isError ? "err" : "warn")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(isError ? Color.red : Color.orange)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            Capsule()
                                .fill((isError ? Color.red : Color.orange).opacity(0.14))
                        )

                    if let source = problem.source, !source.isEmpty {
                        Text("[\(source)]")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    if let line = problem.lineNumber, line > 0 {
                        Text("Ln \(line)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                Text(problem.message)
                    .font(.system(size: 12))
                    .foregroundStyle(.primary)
                    .lineLimit(nil)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isClickable)
        .contextMenu {
            Button("Copy Message", systemImage: "doc.on.doc") {
                copyToPasteboard(problem.message)
            }
            Button("Copy with Location", systemImage: "doc.on.clipboard") {
                copyToPasteboard(problem.formattedDiagnostic)
            }
            if isClickable {
                Divider()
                Button("Jump to Location", systemImage: "arrow.turn.down.right") {
                    handleSelection(problem)
                }
            }
        }
    }

    private func copyToPasteboard(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
    }

    private func handleSelection(_ problem: CtexProblem) {
        guard let line = problem.lineNumber, line > 0 else { return }

        if let relativeFile = problem.file,
           let root = state.projectRootURL {
            let targetURL = root.appendingPathComponent(relativeFile).standardizedFileURL
            if ProjectFileService.isInsideProject(targetURL, projectRoot: root),
               FileManager.default.fileExists(atPath: targetURL.path),
               ProjectFileService.canonicalURL(targetURL) != state.fileURL.map(ProjectFileService.canonicalURL) {
                onOpenFileAtLine(targetURL, line)
                return
            }
        }
        onJumpToLine(line)
    }
}
