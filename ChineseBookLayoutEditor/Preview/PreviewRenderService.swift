import Foundation

struct PreviewRenderOutput: Sendable {
    let svgPages: [String]
    let renderDurationMs: Double
}

protocol PreviewRenderService: Sendable {
    func render(ctexSource: String, projectRoot: URL?) async throws -> PreviewRenderOutput
}

struct StubPreviewRenderService: PreviewRenderService {
    func render(ctexSource: String, projectRoot: URL?) async throws -> PreviewRenderOutput {
        PreviewRenderOutput(svgPages: [], renderDurationMs: 0)
    }
}
