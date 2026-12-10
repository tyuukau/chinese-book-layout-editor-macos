//
//  FindProgressView.swift
//  Adapted from CotEditor (Apache License 2.0, © 2014-2026 1024jp)
//

import SwiftUI

struct FindProgressView: View {
    let title: String
    let progress: FindProgress
    let action: TextFind.Action

    @State private var description: String = "Searching in text…"

    var body: some View {
        HStack(spacing: 12) {
            ProgressView(value: progress.fractionCompleted) {
                Text(title)
            } currentValueLabel: {
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Button(role: .cancel) {
                progress.cancel()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .help("Cancel")
        }
        .task {
            while !Task.isCancelled, !progress.state.isTerminated {
                updateDescription()
                try? await Task.sleep(for: .milliseconds(100))
            }
            updateDescription()
        }
        .frame(width: 240)
    }

    private func updateDescription() {
        let count = progress.count
        if count == 0 {
            description = "Searching in text…"
        } else {
            switch action {
            case .find:
                description = count == 1 ? "1 match found." : "\(count) matches found."
            case .replace:
                description = count == 1 ? "1 match replaced." : "\(count) matches replaced."
            }
        }
    }
}
