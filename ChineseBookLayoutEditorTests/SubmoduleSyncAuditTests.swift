import Foundation
import XCTest
@testable import ChineseBookLayoutEditor

final class SubmoduleSyncAuditTests: XCTestCase {

    private func submoduleRootURL() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // ChineseBookLayoutEditorTests
            .deletingLastPathComponent() // chinese-book-layout-editor-macos
            .appendingPathComponent("chinese-book-layout-editor")
    }

    func testGeneratedMetadataMatchesSubmoduleCommandsJSON() throws {
        let commandsURL = submoduleRootURL()
            .appendingPathComponent("engine/language/commands.json")
        guard FileManager.default.fileExists(atPath: commandsURL.path) else {
            throw XCTSkip("Submodule commands.json not present at \(commandsURL.path)")
        }

        let data = try Data(contentsOf: commandsURL)
        let raw = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: [String: Any]])

        let bareEnvNames: Set<String> = ["document", "juanopening", "attributions"]
        let headingNames: Set<String> = Set(CtexLanguageMetadata.headingLevels.keys)
        let keywordSet = Set(CtexLanguageMetadata.keywordCommands)
        let nonTextSet = CtexLanguageMetadata.nonTextCommands
        let nonBodySet = CtexLanguageMetadata.nonBodyDirectiveCommands

        for (name, spec) in raw {
            let type = spec["type"] as? String ?? ""
            let isBareEnv = type == "environment" && bareEnvNames.contains(name)

            if type == "preamble" || type == "block" || (type == "environment" && !isBareEnv) {
                XCTAssertTrue(
                    keywordSet.contains(name),
                    "Command '\(name)' (\(type)) missing from CtexLanguageMetadata.keywordCommands — run scripts/sync-ctex-metadata.mjs"
                )
            }

            if type == "preamble" || name == "begin" || name == "end" || (type == "block" && !headingNames.contains(name)) {
                XCTAssertTrue(
                    nonTextSet.contains(name),
                    "Command '\(name)' missing from CtexLanguageMetadata.nonTextCommands — run scripts/sync-ctex-metadata.mjs"
                )
                XCTAssertTrue(
                    nonBodySet.contains(name),
                    "Command '\(name)' missing from CtexLanguageMetadata.nonBodyDirectiveCommands — run scripts/sync-ctex-metadata.mjs"
                )
            }
        }

        if let setupSpec = raw["setup"],
           let namedTargets = setupSpec["namedTargets"] as? [String] {
            let refKeySet = Set(CtexLanguageMetadata.refTakingKeys)
            for target in namedTargets {
                XCTAssertTrue(
                    refKeySet.contains(target),
                    "Named setup target '\(target)' missing from CtexLanguageMetadata.refTakingKeys"
                )
            }
        }
    }

    func testSyntaxHighlightingCoversSyncedFishtailMetadata() {
        let source = """
        \\fishtailsetup[myTail][shape:.flower;]
        \\setup[banxin][part[1][tail[top[fishtail:.myTail;];];];]
        """
        let highlights = CtexSyntax.parser.parseHighlights(in: source)
        let nsSource = source as NSString

        let keywords = highlights
            .filter { $0.type == .keywords }
            .map { nsSource.substring(with: $0.range) }
        XCTAssertTrue(keywords.contains("\\fishtailsetup"))

        let variables = highlights
            .filter { $0.type == .variables }
            .map { nsSource.substring(with: $0.range) }
        XCTAssertTrue(variables.contains(".myTail"))
    }

    func testSyncedFishtailShapesAndCutoutsRenderInEngine() async throws {
        XCTAssertFalse(CtexLanguageMetadata.fishtailShapes.isEmpty)
        XCTAssertFalse(CtexLanguageMetadata.fishtailCutouts.isEmpty)

        for shape in CtexLanguageMetadata.fishtailShapes {
            let spec = FishtailSetupSpec(
                shape: shape.id,
                fill: "solid",
                cutout: "none",
                topLine: true,
                bottomLine: true,
                topGap: nil,
                bottomGap: nil,
                high: shape.high,
                low: shape.low,
                mid: shape.mid,
                topCircle: nil
            )
            let geom = try await WoodblockJSEngine.shared.renderFishtailPreview(spec: spec)
            XCTAssertFalse(geom.markup.isEmpty, "Empty SVG markup for fishtail shape '\(shape.id)'")
        }

        for cutout in CtexLanguageMetadata.fishtailCutouts {
            let shapeID = cutout.allowedShapes.first ?? "flower"
            let fill = cutout.hollowOnly ? "none" : "solid"
            let spec = FishtailSetupSpec(
                shape: shapeID,
                fill: fill,
                cutout: cutout.id,
                topLine: true,
                bottomLine: true,
                topGap: nil,
                bottomGap: nil,
                high: nil,
                low: nil,
                mid: nil,
                topCircle: nil
            )
            let geom = try await WoodblockJSEngine.shared.renderFishtailPreview(spec: spec)
            XCTAssertFalse(geom.markup.isEmpty, "Empty SVG markup for fishtail cutout '\(cutout.id)'")
        }
    }

    func testToolbarSnippetsAndAnnotationPickerMarksParseCleanly() async {
        let sideMarkLines = AnnotationPickerPopoverView.sideMarks.map { "\\m[\($0)]{甲}" }.joined(separator: "")
        let toneMarkLines = AnnotationPickerPopoverView.toneMarks.map { "\\m[\($0), .bl]{乙}" }.joined(separator: "")
        let lineMarkLines = AnnotationPickerPopoverView.lineMarks.map { "\\m[\($0)]{丙丁}" }.joined(separator: "")
        let boxMarkLines = AnnotationPickerPopoverView.boxMarks.map { "\\m[\($0)]{戊}" }.joined(separator: "")

        let doc = """
        \\begin{document}
        \\juan{卷一}
        \\section{一}
        \\subsection{子}
        {
        \\parlayout[top:1;]
        甲\\dcol{乙}\\dcol[.flow]{丙}\\rcol{丁}\\lcol{戊}\\small{己}
        \\tai{庚}\\nuotai 辛\\newline 壬\\lastcol 癸
        }
        \\newpage
        \\newfolio
        \\pushup[1]甲
        \(sideMarkLines)
        \(toneMarkLines)
        \(lineMarkLines)
        \(boxMarkLines)
        \\end{document}
        """

        let problems = await CtexDiagnosticsService.diagnose(
            text: doc,
            fileURL: nil,
            projectRootURL: nil
        )
        let errors = problems.filter { $0.severity == .error }
        XCTAssertTrue(
            errors.isEmpty,
            "Unexpected CTEX diagnostics errors: \(errors.map(\.message).joined(separator: "; "))"
        )
    }

    @MainActor
    func testAllAnnotationPickerSVGsLoadFromEmbeddedMetadata() {
        let allGlyphIDs = AnnotationPickerPopoverView.sideMarks
            + ["hcl", "hcr"]
            + AnnotationPickerPopoverView.lineMarks
            + AnnotationPickerPopoverView.boxMarks

        for glyphID in allGlyphIDs {
            let img = AnnotationSVGLoader.image(for: glyphID)
            XCTAssertNotNil(img, "AnnotationSVGLoader returned nil for mark '\(glyphID)'")
            XCTAssertGreaterThan(img?.size.width ?? 0, 0, "Zero-width SVG image for mark '\(glyphID)'")
        }
    }
}
