import AppKit
import CryptoKit
import os
import WebKit

final class ZoomablePreviewWebView: WKWebView {
    var onZoomDelta: ((Double) -> Void)?
    var onContextMenuGoToSource: (() -> Void)?

    override func magnify(with event: NSEvent) {
        let factor = 1.0 + Double(event.magnification)
        if factor.isFinite, factor > 0 {
            onZoomDelta?(factor)
        }
    }

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        super.willOpenMenu(menu, with: event)
        let goToSourceItem = NSMenuItem(
            title: "Go to Source",
            action: #selector(handleContextMenuGoToSource(_:)),
            keyEquivalent: ""
        )
        goToSourceItem.target = self
        menu.insertItem(NSMenuItem.separator(), at: 0)
        menu.insertItem(goToSourceItem, at: 0)
    }

    @objc private func handleContextMenuGoToSource(_ sender: Any?) {
        onContextMenuGoToSource?()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        applyResolvedUnderPageBackgroundColor()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyResolvedUnderPageBackgroundColor()
    }

    func applyResolvedUnderPageBackgroundColor() {
        if #available(macOS 26.0, *) {
            underPageBackgroundColor = .clear
            return
        }
        var resolved: NSColor = .textBackgroundColor
        effectiveAppearance.performAsCurrentDrawingAppearance {
            resolved = NSColor.textBackgroundColor.usingColorSpace(.sRGB) ?? .textBackgroundColor
        }
        underPageBackgroundColor = resolved
    }

    override func scrollWheel(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags.contains(.command) || flags.contains(.control) {
            let delta = Double(event.scrollingDeltaY)
            if delta != 0 {
                let scaleStep = event.hasPreciseScrollingDeltas ? 0.004 : 0.04
                let factor = max(0.5, min(2.0, exp(delta * scaleStep)))
                onZoomDelta?(factor)
            }
            return
        }
        super.scrollWheel(with: event)
    }
}

/// Serves per-render preview assets (`index.html`, `page-N.svg`, `debug-N.svg`,
/// `sync.json`, `selection.json`) directly from a coordinator's temp session directory
/// so neither Swift nor `WKWebView` holds all pages or sync/selection models in RAM.
final class PreviewURLSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "woodblock-preview"
    private let sessionDirectory: URL

    init(sessionDirectory: URL) {
        self.sessionDirectory = sessionDirectory.standardizedFileURL
        super.init()
    }

    static func resolveFileURL(for requestURL: URL, inside sessionDirectory: URL) -> URL? {
        guard requestURL.scheme == Self.scheme else { return nil }
        let components = requestURL.pathComponents.filter { $0 != "/" }
        guard components.count == 2 else { return nil }
        let token = components[0]
        let filename = components[1]
        guard isSafePathComponent(token), isSafePathComponent(filename) else { return nil }
        let base = sessionDirectory.standardizedFileURL
        let candidate = base.appendingPathComponent(token).appendingPathComponent(filename).standardizedFileURL
        let prefix = base.path.hasSuffix("/") ? base.path : base.path + "/"
        guard candidate.path.hasPrefix(prefix) else { return nil }
        return candidate
    }

    private static func isSafePathComponent(_ component: String) -> Bool {
        !component.isEmpty
            && component != "."
            && component != ".."
            && !component.contains("/")
            && !component.contains("\\")
    }

    private static func mimeType(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "html": return "text/html"
        case "svg": return "image/svg+xml"
        case "json": return "application/json"
        default: return "application/octet-stream"
        }
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }
        guard let fileURL = Self.resolveFileURL(for: url, inside: sessionDirectory),
              let data = try? Data(contentsOf: fileURL) else {
            let response: URLResponse = HTTPURLResponse(
                url: url,
                statusCode: 404,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Length": "0", "Cache-Control": "no-store"]
            ) ?? URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
            urlSchemeTask.didReceive(response)
            urlSchemeTask.didReceive(Data())
            urlSchemeTask.didFinish()
            return
        }
        let mime = Self.mimeType(for: fileURL)
        let response: URLResponse = HTTPURLResponse(
            url: url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: [
                "Content-Type": "\(mime); charset=utf-8",
                "Content-Length": "\(data.count)",
                "Cache-Control": "no-store"
            ]
        ) ?? URLResponse(url: url, mimeType: mime, expectedContentLength: data.count, textEncodingName: "utf-8")
        urlSchemeTask.didReceive(response)
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {}
}

@MainActor
final class PreviewWebViewCoordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        static let pageMessageName = "previewPageChanged"
        static let goToSourceMessageName = "previewGoToSource"

        var onVisiblePageChanged: (Int) -> Void
        var onZoomChanged: (Double) -> Void
        var onGoToSource: ([PreviewSyncTarget]) -> Void
        weak var webView: WKWebView?

        private var lastLoadedRevision: Int = -1
        private var lastSourceKey: String = ""
        private var lastPageBaseSVGsDigest: Data?
        private var lastZoom: Double = 1.0
        private var lastTopInset: Double = 28.0
        private var lastHighlightFillCSS: String = ""
        private var lastHighlightOutlineCSS: String = ""
        private var savedScrollRatio: Double = 0.0
        private var isDocumentReady = false
        private var loadToken: Int = 0
        private var debugOverlayRevision: Int = 0
        private var lastHandledHighlightID: UUID?
        private var deferredHighlightRequest: PreviewHighlightRequest?
        private var deferredScrollPage: Int?
        private let tempSessionID = UUID().uuidString
        private var activeRenderDirectory: URL?
        private var previousRenderDirectory: URL?

        static var previewTempDirectory: URL {
            FileManager.default.temporaryDirectory.appendingPathComponent("woodblock-preview", isDirectory: true)
        }

        var sessionDirectory: URL {
            Self.previewTempDirectory.appendingPathComponent(tempSessionID, isDirectory: true)
        }

        private static let logger = Logger(subsystem: "com.tyuukau.ChineseBookLayoutEditor", category: "PreviewWebView")

        func makeRenderDirectory() -> URL {
            let dir = sessionDirectory.appendingPathComponent("render-\(UUID().uuidString)", isDirectory: true)
            do {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            } catch {
                Self.logger.error("Failed to create preview render directory: \(error.localizedDescription, privacy: .public)")
            }
            return dir
        }

        func discardRenderDirectory(_ url: URL) {
            try? FileManager.default.removeItem(at: url)
        }

        isolated deinit {
            cleanupSessionDirectory()
        }

        init(
            onVisiblePageChanged: @escaping (Int) -> Void,
            onZoomChanged: @escaping (Double) -> Void,
            onGoToSource: @escaping ([PreviewSyncTarget]) -> Void
        ) {
            self.onVisiblePageChanged = onVisiblePageChanged
            self.onZoomChanged = onZoomChanged
            self.onGoToSource = onGoToSource
        }

        func makeWebView() -> ZoomablePreviewWebView {
            let contentController = WKUserContentController()
            contentController.add(self, name: Self.pageMessageName)
            contentController.add(self, name: Self.goToSourceMessageName)

            let config = WKWebViewConfiguration()
            config.userContentController = contentController
            config.websiteDataStore = .nonPersistent()
            config.setURLSchemeHandler(
                PreviewURLSchemeHandler(sessionDirectory: sessionDirectory),
                forURLScheme: PreviewURLSchemeHandler.scheme
            )

            let webView = ZoomablePreviewWebView(frame: .zero, configuration: config)
            webView.setValue(false, forKey: "drawsBackground")
            webView.applyResolvedUnderPageBackgroundColor()
            webView.allowsMagnification = false
            webView.navigationDelegate = self
            webView.onZoomDelta = { [weak self] factor in
                self?.handleInteractiveZoom(factor: factor)
            }
            webView.onContextMenuGoToSource = { [weak webView] in
                webView?.evaluateJavaScript("window.__triggerGoToSourceFromContextMenu && window.__triggerGoToSourceFromContextMenu();")
            }

            self.webView = webView
            return webView
        }

        func teardown() {
            cleanupSessionDirectory()
            guard let webView else { return }
            webView.navigationDelegate = nil
            webView.configuration.userContentController.removeScriptMessageHandler(forName: Self.pageMessageName)
            webView.configuration.userContentController.removeScriptMessageHandler(forName: Self.goToSourceMessageName)
            self.webView = nil
        }

        private func cleanupPreviousRenderDirectory() {
            guard let dir = previousRenderDirectory else { return }
            previousRenderDirectory = nil
            try? FileManager.default.removeItem(at: dir)
        }

        private func cleanupSessionDirectory() {
            previousRenderDirectory = nil
            activeRenderDirectory = nil
            try? FileManager.default.removeItem(at: sessionDirectory)
        }

        static func baseSVGsDigest(for pages: [PreviewPageSVG]) -> Data {
            var hasher = SHA256()
            let separator: [UInt8] = [0]
            for page in pages {
                hasher.update(data: Data(page.svg.utf8))
                hasher.update(data: separator)
            }
            return Data(hasher.finalize())
        }

        private func materializeInMemoryOutput(
            pages: [PreviewPageSVG],
            syncGeometryJSON: Data,
            selectionModelJSON: Data
        ) -> URL? {
            let dir = makeRenderDirectory()
            do {
                for page in pages {
                    try Data(page.svg.utf8).write(to: dir.appendingPathComponent("page-\(page.index).svg"))
                    if !page.debugOverlaySvg.isEmpty {
                        try Data(page.debugOverlaySvg.utf8).write(to: dir.appendingPathComponent("debug-\(page.index).svg"))
                    }
                }
                try syncGeometryJSON.write(to: dir.appendingPathComponent("sync.json"))
                try selectionModelJSON.write(to: dir.appendingPathComponent("selection.json"))
                return dir
            } catch {
                discardRenderDirectory(dir)
                return nil
            }
        }

        private func loadIndexURL(for renderDir: URL, in webView: WKWebView) {
            let token = renderDir.lastPathComponent
            guard let url = URL(string: "\(PreviewURLSchemeHandler.scheme)://session/\(token)/index.html") else {
                return
            }
            webView.load(URLRequest(url: url))
        }

        func handleInteractiveZoom(factor: Double) {
            let nextZoom = max(0.05, min(4.0, lastZoom * factor))
            guard abs(nextZoom - lastZoom) > 0.0005 else { return }
            lastZoom = nextZoom
            if isDocumentReady {
                webView?.evaluateJavaScript("window.__applyZoom && window.__applyZoom(\(nextZoom));")
            }
            onZoomChanged(nextZoom)
        }

        func loadIfNeeded(
            output: PreviewRenderOutput,
            highlightFillCSS: String,
            highlightOutlineCSS: String,
            zoom: Double,
            revision: Int,
            sourceKey: String,
            topInset: Double
        ) {
            guard revision != lastLoadedRevision, let webView else { return }
            let switchedSource = !lastSourceKey.isEmpty && sourceKey != lastSourceKey
            let metrics = output.pageMetrics
            let digest = output.baseSVGsDigest ?? Self.baseSVGsDigest(for: output.pages)

            lastLoadedRevision = revision
            lastSourceKey = sourceKey
            lastZoom = zoom
            lastTopInset = topInset
            lastHighlightFillCSS = highlightFillCSS
            lastHighlightOutlineCSS = highlightOutlineCSS

            if tryRefreshDebugOverlaysInPlace(
                output: output,
                metrics: metrics,
                digest: digest,
                switchedSource: switchedSource,
                in: webView
            ) {
                return
            }
            lastPageBaseSVGsDigest = digest

            guard let renderDir = prepareRenderDirectory(
                for: output,
                metrics: metrics,
                highlightFillCSS: highlightFillCSS,
                highlightOutlineCSS: highlightOutlineCSS,
                zoom: zoom,
                topInset: topInset
            ) else {
                return
            }

            cleanupPreviousRenderDirectory()
            previousRenderDirectory = activeRenderDirectory
            activeRenderDirectory = renderDir
            commitRenderDirectoryLoad(renderDir, switchedSource: switchedSource, in: webView)
        }

        private func tryRefreshDebugOverlaysInPlace(
            output: PreviewRenderOutput,
            metrics: [PreviewPageMetric],
            digest: Data,
            switchedSource: Bool,
            in webView: WKWebView
        ) -> Bool {
            guard isDocumentReady && !switchedSource && digest == lastPageBaseSVGsDigest,
                  let activeDir = activeRenderDirectory else {
                return false
            }
            updateDebugOverlayFiles(from: output, into: activeDir)
            if let streamedDir = output.streamedDirectory, streamedDir != activeDir {
                discardRenderDirectory(streamedDir)
            }
            let flags = metrics.map(\.hasDebugOverlay)
            debugOverlayRevision += 1
            webView.callAsyncJavaScript(
                "window.__refreshDebugOverlays && window.__refreshDebugOverlays(flags, rev);",
                arguments: ["flags": flags, "rev": debugOverlayRevision],
                in: nil,
                in: .page,
                completionHandler: nil
            )
            return true
        }

        private func prepareRenderDirectory(
            for output: PreviewRenderOutput,
            metrics: [PreviewPageMetric],
            highlightFillCSS: String,
            highlightOutlineCSS: String,
            zoom: Double,
            topInset: Double
        ) -> URL? {
            let renderDir: URL
            if let streamedDir = output.streamedDirectory {
                renderDir = streamedDir
            } else if let materialized = materializeInMemoryOutput(
                pages: output.pages,
                syncGeometryJSON: output.syncGeometryJSON,
                selectionModelJSON: output.selectionModelJSON
            ) {
                renderDir = materialized
            } else {
                return nil
            }

            do {
                try Self.writeShellIndexHTML(
                    to: renderDir.appendingPathComponent("index.html"),
                    pageMetrics: metrics,
                    fontFaceCSS: output.fontFaceCSS,
                    highlightFillCSS: highlightFillCSS,
                    highlightOutlineCSS: highlightOutlineCSS,
                    zoom: zoom,
                    topInset: topInset
                )
                return renderDir
            } catch {
                discardRenderDirectory(renderDir)
                return nil
            }
        }

        private func commitRenderDirectoryLoad(_ renderDir: URL, switchedSource: Bool, in webView: WKWebView) {
            loadToken += 1
            let expectedToken = loadToken

            if switchedSource {
                savedScrollRatio = 0.0
                deferredScrollPage = nil
                isDocumentReady = false
                loadIndexURL(for: renderDir, in: webView)
            } else if isDocumentReady {
                isDocumentReady = false
                webView.evaluateJavaScript(
                    "(() => { const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight); return window.scrollY / max; })()"
                ) { [weak self] result, _ in
                    Task { @MainActor [weak self] in
                        guard let self, self.loadToken == expectedToken, let webView = self.webView else { return }
                        if let ratio = result as? Double, ratio.isFinite {
                            self.savedScrollRatio = max(0, min(1, ratio))
                        }
                        self.loadIndexURL(for: renderDir, in: webView)
                    }
                }
            } else {
                isDocumentReady = false
                loadIndexURL(for: renderDir, in: webView)
            }
        }

        /// Convenience overload used by tests passing in-memory `PreviewPageSVG`s.
        func loadIfNeeded(
            pages: [PreviewPageSVG],
            syncGeometryJSON: Data,
            selectionModelJSON: Data,
            fontFaceCSS: String,
            highlightFillCSS: String,
            highlightOutlineCSS: String,
            zoom: Double,
            revision: Int,
            sourceKey: String,
            topInset: Double
        ) {
            let output = PreviewRenderOutput(
                pages: pages,
                fontFaceCSS: fontFaceCSS,
                syncGeometryJSON: syncGeometryJSON,
                selectionModelJSON: selectionModelJSON
            )
            loadIfNeeded(
                output: output,
                highlightFillCSS: highlightFillCSS,
                highlightOutlineCSS: highlightOutlineCSS,
                zoom: zoom,
                revision: revision,
                sourceKey: sourceKey,
                topInset: topInset
            )
        }

        private func updateDebugOverlayFiles(from output: PreviewRenderOutput, into activeDir: URL) {
            let fm = FileManager.default
            do {
                let existing = try fm.contentsOfDirectory(at: activeDir, includingPropertiesForKeys: nil)
                for url in existing where url.lastPathComponent.hasPrefix("debug-") {
                    do {
                        try fm.removeItem(at: url)
                    } catch {
                        Self.logger.warning("Failed to remove stale debug overlay '\(url.lastPathComponent, privacy: .public)': \(error.localizedDescription, privacy: .public)")
                    }
                }
            } catch {
                Self.logger.warning("Failed to enumerate active preview dir for debug overlays: \(error.localizedDescription, privacy: .public)")
            }
            if let streamedDir = output.streamedDirectory {
                do {
                    let files = try fm.contentsOfDirectory(at: streamedDir, includingPropertiesForKeys: nil)
                    for url in files where url.lastPathComponent.hasPrefix("debug-") {
                        let dst = activeDir.appendingPathComponent(url.lastPathComponent)
                        do {
                            try fm.moveItem(at: url, to: dst)
                        } catch {
                            Self.logger.warning("Failed to move debug overlay '\(url.lastPathComponent, privacy: .public)': \(error.localizedDescription, privacy: .public)")
                        }
                    }
                } catch {
                    Self.logger.warning("Failed to enumerate streamed preview dir for debug overlays: \(error.localizedDescription, privacy: .public)")
                }
            } else {
                for page in output.pages where !page.debugOverlaySvg.isEmpty {
                    let dst = activeDir.appendingPathComponent("debug-\(page.index).svg")
                    do {
                        try Data(page.debugOverlaySvg.utf8).write(to: dst)
                    } catch {
                        Self.logger.warning("Failed to write debug overlay '\(dst.lastPathComponent, privacy: .public)': \(error.localizedDescription, privacy: .public)")
                    }
                }
            }
        }

        func applyZoomIfNeeded(_ zoom: Double) {
            guard abs(zoom - lastZoom) > 0.001, let webView else { return }
            lastZoom = zoom
            if isDocumentReady {
                webView.callAsyncJavaScript(
                    "window.__applyZoom && window.__applyZoom(zoom);",
                    arguments: ["zoom": zoom],
                    in: nil,
                    in: .page,
                    completionHandler: nil
                )
            }
        }

        func applyObscuredInsets(_ topInset: Double, on webView: WKWebView) {
            if #available(macOS 26.0, *) {
                // Keep obscuredContentInsets at zero so WebKit does not expand NSScrollPocket
                // across both preview-accessory and preview-titlebar (which masks scrolled pages
                // inside Inspector's NSGlassEffectView). Resting clearance and scroll-margin-top
                // are driven by CSS --preview-top-inset so pages visually scroll behind the bars.
                webView.obscuredContentInsets = NSEdgeInsetsZero
            }
        }

        private static var usesNativeObscuredInsets: Bool {
            false
        }

        func applyTopInsetIfNeeded(_ topInset: Double) {
            guard abs(topInset - lastTopInset) > 0.5, let webView else { return }
            lastTopInset = topInset
            applyObscuredInsets(topInset, on: webView)
            if isDocumentReady && !Self.usesNativeObscuredInsets {
                webView.callAsyncJavaScript(
                    "window.__applyTopInset && window.__applyTopInset(inset);",
                    arguments: ["inset": topInset],
                    in: nil,
                    in: .page,
                    completionHandler: nil
                )
            }
        }

        func applyHighlightColorsIfNeeded(fillCSS: String, outlineCSS: String) {
            guard fillCSS != lastHighlightFillCSS || outlineCSS != lastHighlightOutlineCSS, let webView else { return }
            lastHighlightFillCSS = fillCSS
            lastHighlightOutlineCSS = outlineCSS
            guard isDocumentReady else { return }
            webView.callAsyncJavaScript(
                "window.__applyHighlightColors && window.__applyHighlightColors(fill, outline);",
                arguments: ["fill": fillCSS, "outline": outlineCSS],
                in: nil,
                in: .page,
                completionHandler: nil
            )
        }

        func scrollToPage(_ oneBasedPage: Int) {
            guard let webView, isDocumentReady else {
                deferredScrollPage = oneBasedPage
                return
            }
            deferredScrollPage = nil
            let index = max(0, oneBasedPage - 1)
            webView.callAsyncJavaScript(
                "window.__scrollToPage && window.__scrollToPage(index);",
                arguments: ["index": index],
                in: nil,
                in: .page,
                completionHandler: nil
            )
        }

        func applyHighlight(_ request: PreviewHighlightRequest) {
            guard request.id != lastHandledHighlightID else { return }
            lastHandledHighlightID = request.id
            guard let webView, isDocumentReady else {
                deferredHighlightRequest = request
                return
            }
            executeHighlight(request, in: webView)
        }

        private func executeHighlight(_ request: PreviewHighlightRequest, in webView: WKWebView) {
            let targetsObj: Any
            do {
                let targetsData = try JSONEncoder().encode(request.targets)
                targetsObj = try JSONSerialization.jsonObject(with: targetsData)
            } catch {
                Self.logger.error("Failed to encode preview highlight targets: \(error.localizedDescription, privacy: .public)")
                return
            }
            let args: [String: Any] = [
                "targets": targetsObj,
                "activeFile": request.activeFile ?? NSNull(),
                "showOverlay": request.showOverlay
            ]
            webView.callAsyncJavaScript(
                "window.__highlightPreviewTargets && window.__highlightPreviewTargets(targets, activeFile, showOverlay);",
                arguments: args,
                in: nil,
                in: .page,
                completionHandler: nil
            )
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isDocumentReady = true
            cleanupPreviousRenderDirectory()
            let insetToApply = lastTopInset
            lastTopInset = -1
            applyTopInsetIfNeeded(insetToApply)
            let zoomToApply = lastZoom
            lastZoom = -1
            applyZoomIfNeeded(zoomToApply)
            if let deferred = deferredHighlightRequest {
                deferredHighlightRequest = nil
                deferredScrollPage = nil
                executeHighlight(deferred, in: webView)
            } else if let targetPage = deferredScrollPage {
                deferredScrollPage = nil
                scrollToPage(targetPage)
            } else if savedScrollRatio > 0.001 {
                webView.callAsyncJavaScript(
                    "const max = Math.max(0, document.documentElement.scrollHeight - window.innerHeight); window.scrollTo(0, max * ratio); window.__updateScrollGlass && window.__updateScrollGlass();",
                    arguments: ["ratio": savedScrollRatio],
                    in: nil,
                    in: .page,
                    completionHandler: nil
                )
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
            cleanupPreviousRenderDirectory()
            if (error as NSError).code != NSURLErrorCancelled {
                Self.logger.error("Preview navigation failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
            cleanupPreviousRenderDirectory()
            if (error as NSError).code != NSURLErrorCancelled {
                Self.logger.error("Preview provisional navigation failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == Self.pageMessageName {
                if let page = message.body as? Int, page >= 1 {
                    onVisiblePageChanged(page)
                } else if let num = message.body as? NSNumber, num.intValue >= 1 {
                    onVisiblePageChanged(num.intValue)
                }
            } else if message.name == Self.goToSourceMessageName {
                if let json = message.body as? String,
                   let data = json.data(using: .utf8),
                   let targets = try? JSONDecoder().decode([PreviewSyncTarget].self, from: data),
                   !targets.isEmpty {
                    onGoToSource(targets)
                }
            }
        }

        static func writeShellIndexHTML(
            to url: URL,
            pageMetrics: [PreviewPageMetric],
            fontFaceCSS: String,
            highlightFillCSS: String,
            highlightOutlineCSS: String,
            zoom: Double,
            topInset: Double
        ) throws {
            FileManager.default.createFile(atPath: url.path, contents: nil)
            let handle = try FileHandle(forWritingTo: url)
            defer { try? handle.close() }
            try emitHTMLChunks(
                pageMetrics: pageMetrics,
                inlinePages: nil,
                syncGeometryJSON: nil,
                selectionModelJSON: nil,
                fontFaceCSS: fontFaceCSS,
                highlightFillCSS: highlightFillCSS,
                highlightOutlineCSS: highlightOutlineCSS,
                zoom: zoom,
                topInset: topInset
            ) { chunk in
                if !chunk.isEmpty {
                    try handle.write(contentsOf: chunk)
                }
            }
        }

        static func buildHTML(
            pages: [PreviewPageSVG],
            syncGeometry: [PreviewSyncGeometryItem],
            selectionModel: [PreviewSelectionEntry] = [],
            fontFaceCSS: String,
            highlightFillCSS: String,
            highlightOutlineCSS: String,
            zoom: Double,
            topInset: Double
        ) -> String {
            let syncGeometryJSON = (try? JSONEncoder().encode(syncGeometry)) ?? PreviewRenderOutput.emptyJSONArray
            let selectionModelJSON = (try? JSONEncoder().encode(selectionModel)) ?? PreviewRenderOutput.emptyJSONArray
            var buffer = Data()
            try? emitHTMLChunks(
                pageMetrics: pages.map(\.metric),
                inlinePages: pages,
                syncGeometryJSON: syncGeometryJSON,
                selectionModelJSON: selectionModelJSON,
                fontFaceCSS: fontFaceCSS,
                highlightFillCSS: highlightFillCSS,
                highlightOutlineCSS: highlightOutlineCSS,
                zoom: zoom,
                topInset: topInset
            ) { chunk in
                buffer.append(chunk)
            }
            return String(data: buffer, encoding: .utf8) ?? ""
        }

        private static let previewShellCSSData: Data = loadBundledPreviewResource(name: "preview-shell", ext: "css")
        private static let previewShellJSData: Data = loadBundledPreviewResource(name: "preview-shell", ext: "js")

        private static func loadBundledPreviewResource(name: String, ext: String) -> Data {
            let url = Bundle.main.url(forResource: name, withExtension: ext)
                ?? Bundle(for: PreviewWebViewCoordinator.self).url(forResource: name, withExtension: ext)
            guard let url, let data = try? Data(contentsOf: url) else {
                assertionFailure("Missing bundled resource \(name).\(ext)")
                return Data()
            }
            return data
        }

        private static func emitHTMLChunks(
            pageMetrics: [PreviewPageMetric],
            inlinePages: [PreviewPageSVG]?,
            syncGeometryJSON: Data?,
            selectionModelJSON: Data?,
            fontFaceCSS: String,
            highlightFillCSS: String,
            highlightOutlineCSS: String,
            zoom: Double,
            topInset: Double,
            emit: (Data) throws -> Void
        ) throws {
            let cssTopInset = Self.usesNativeObscuredInsets ? 0.0 : topInset
            try emitDocumentHead(
                fontFaceCSS: fontFaceCSS,
                cssTopInset: cssTopInset,
                highlightFillCSS: highlightFillCSS,
                highlightOutlineCSS: highlightOutlineCSS,
                emit: emit
            )
            try emitPageShells(pageMetrics: pageMetrics, zoom: zoom, emit: emit)
            try emitBootstrapScript(
                pageMetrics: pageMetrics,
                inlinePages: inlinePages,
                syncGeometryJSON: syncGeometryJSON,
                selectionModelJSON: selectionModelJSON,
                emit: emit
            )
            try emit(previewShellJSData)
            try emit(Data("\n</script>\n</body>\n</html>\n".utf8))
        }

        private static func emitDocumentHead(
            fontFaceCSS: String,
            cssTopInset: Double,
            highlightFillCSS: String,
            highlightOutlineCSS: String,
            emit: (Data) throws -> Void
        ) throws {
            try emit(Data("""
            <!doctype html>
            <html>
            <head>
            <meta charset="utf-8">
            <meta name="color-scheme" content="light dark">
            <style>
            \(fontFaceCSS)
            :root {
              color-scheme: light dark;
              --preview-top-inset: \(cssTopInset)px;
              --preview-sync-fill: \(highlightFillCSS);
              --preview-sync-outline: \(highlightOutlineCSS);
            }

            """.utf8))
            try emit(previewShellCSSData)
            try emit(Data("""
            </style>
            </head>
            <body>
            <div class="preview-scroll-glass" aria-hidden="true"></div>
            <div class="pages">

            """.utf8))
        }

        private static func emitPageShells(
            pageMetrics: [PreviewPageMetric],
            zoom: Double,
            emit: (Data) throws -> Void
        ) throws {
            for metric in pageMetrics {
                let w = max(1, metric.width)
                let h = max(1, metric.height)
                try emit(Data("""
                <div class="page-shell" data-page-index="\(metric.index)" data-base-width="\(w)" data-base-height="\(h)" style="width:\(w * zoom)px;height:\(h * zoom)px;">
                <div class="scene-page" data-width="\(w)" data-height="\(h)" style="width:\(w)px;height:\(h)px;transform:scale(\(zoom));transform-origin:0 0;"></div>
                </div>

                """.utf8))
            }
        }

        private static func emitBootstrapScript(
            pageMetrics: [PreviewPageMetric],
            inlinePages: [PreviewPageSVG]?,
            syncGeometryJSON: Data?,
            selectionModelJSON: Data?,
            emit: (Data) throws -> Void
        ) throws {
            func emitString(_ string: String) throws {
                try emit(Data(string.utf8))
            }

            let useFetchAssets = (inlinePages == nil)
            let debugFlagsJSON = "[" + pageMetrics.map { $0.hasDebugOverlay ? "true" : "false" }.joined(separator: ",") + "]"
            try emitString("</div>\n<script>\nwindow.__useFetchAssets = \(useFetchAssets ? "true" : "false");\nwindow.__pageHasDebug = \(debugFlagsJSON);\nwindow.__debugRev = 0;\n")

            if let inlinePages {
                let encoder = JSONEncoder()
                try emitJSONStringArray(inlinePages.map(\.svg), jsVar: "window.__pageSVGs", encoder: encoder, emit: emit)
                try emitJSONStringArray(inlinePages.map(\.debugOverlaySvg), jsVar: "window.__debugOverlays", encoder: encoder, emit: emit)
            } else {
                try emitString("window.__pageSVGs = null;\nwindow.__debugOverlays = null;\n")
            }

            if let syncGeometryJSON {
                try emitString("window.__syncGeometry = ")
                try emit(RawJSONExtractor.escapeForInlineScript(syncGeometryJSON))
                try emitString(";\n")
            } else {
                try emitString("window.__syncGeometry = null;\n")
            }

            if let selectionModelJSON {
                try emitString("window.__selectionEntries = ")
                try emit(RawJSONExtractor.escapeForInlineScript(selectionModelJSON))
                try emitString(";\n")
            } else {
                try emitString("window.__selectionEntries = null;\n")
            }
        }

        private static func emitJSONStringArray(
            _ strings: [String],
            jsVar: String,
            encoder: JSONEncoder,
            emit: (Data) throws -> Void
        ) throws {
            try emit(Data("\(jsVar) = [".utf8))
            for (i, value) in strings.enumerated() {
                if i > 0 { try emit(Data(",".utf8)) }
                if value.isEmpty {
                    try emit(Data("\"\"".utf8))
                } else if let encoded = try? encoder.encode(value) {
                    try emit(RawJSONExtractor.escapeForInlineScript(encoded))
                } else {
                    try emit(Data("\"\"".utf8))
                }
            }
            try emit(Data("];\n".utf8))
        }
}
