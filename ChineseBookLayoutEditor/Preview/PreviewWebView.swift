import AppKit
import SwiftUI
import WebKit

private final class ZoomablePreviewWebView: WKWebView {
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

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        underPageBackgroundColor = .textBackgroundColor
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

struct PreviewWebView: NSViewRepresentable {
    let pages: [PreviewPageSVG]
    let syncGeometry: [PreviewSyncGeometryItem]
    let selectionModel: [PreviewSelectionEntry]
    let fontFaceCSS: String
    let highlightFillCSS: String
    let highlightOutlineCSS: String
    let zoom: Double
    let revision: Int
    let sourceKey: String
    let topInset: Double
    let requestedScrollPage: Int?
    let highlightRequest: PreviewHighlightRequest?
    let onVisiblePageChanged: (Int) -> Void
    let onZoomChanged: (Double) -> Void
    let onHandledScrollRequest: (Int) -> Void
    let onHandledHighlightRequest: (UUID) -> Void
    let onGoToSource: ([PreviewSyncTarget]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onVisiblePageChanged: onVisiblePageChanged,
            onZoomChanged: onZoomChanged,
            onGoToSource: onGoToSource
        )
    }

    func makeNSView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: Coordinator.pageMessageName)
        contentController.add(context.coordinator, name: Coordinator.goToSourceMessageName)

        let config = WKWebViewConfiguration()
        config.userContentController = contentController

        let webView = ZoomablePreviewWebView(frame: .zero, configuration: config)
        webView.underPageBackgroundColor = .textBackgroundColor
        webView.allowsMagnification = false
        webView.navigationDelegate = context.coordinator
        webView.onZoomDelta = { [weak coordinator = context.coordinator] factor in
            coordinator?.handleInteractiveZoom(factor: factor)
        }
        webView.onContextMenuGoToSource = { [weak webView] in
            webView?.evaluateJavaScript("window.__triggerGoToSourceFromContextMenu && window.__triggerGoToSourceFromContextMenu();")
        }

        context.coordinator.webView = webView
        context.coordinator.applyObscuredInsets(topInset, on: webView)
        context.coordinator.loadIfNeeded(
            pages: pages,
            syncGeometry: syncGeometry,
            selectionModel: selectionModel,
            fontFaceCSS: fontFaceCSS,
            highlightFillCSS: highlightFillCSS,
            highlightOutlineCSS: highlightOutlineCSS,
            zoom: zoom,
            revision: revision,
            sourceKey: sourceKey,
            topInset: topInset
        )
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.onVisiblePageChanged = onVisiblePageChanged
        context.coordinator.onZoomChanged = onZoomChanged
        context.coordinator.onGoToSource = onGoToSource
        context.coordinator.loadIfNeeded(
            pages: pages,
            syncGeometry: syncGeometry,
            selectionModel: selectionModel,
            fontFaceCSS: fontFaceCSS,
            highlightFillCSS: highlightFillCSS,
            highlightOutlineCSS: highlightOutlineCSS,
            zoom: zoom,
            revision: revision,
            sourceKey: sourceKey,
            topInset: topInset
        )
        context.coordinator.applyZoomIfNeeded(zoom)
        context.coordinator.applyTopInsetIfNeeded(topInset)
        context.coordinator.applyHighlightColorsIfNeeded(fillCSS: highlightFillCSS, outlineCSS: highlightOutlineCSS)

        if let targetPage = requestedScrollPage {
            context.coordinator.scrollToPage(targetPage)
            DispatchQueue.main.async {
                onHandledScrollRequest(targetPage)
            }
        }

        if let request = highlightRequest {
            context.coordinator.applyHighlight(request)
            DispatchQueue.main.async {
                onHandledHighlightRequest(request.id)
            }
        }
    }

    static func dismantleNSView(_ nsView: WKWebView, coordinator: Coordinator) {
        nsView.configuration.userContentController.removeScriptMessageHandler(forName: Coordinator.pageMessageName)
        nsView.configuration.userContentController.removeScriptMessageHandler(forName: Coordinator.goToSourceMessageName)
    }

    @MainActor
    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        static let pageMessageName = "previewPageChanged"
        static let goToSourceMessageName = "previewGoToSource"

        var onVisiblePageChanged: (Int) -> Void
        var onZoomChanged: (Double) -> Void
        var onGoToSource: ([PreviewSyncTarget]) -> Void
        weak var webView: WKWebView?

        private var lastLoadedRevision: Int = -1
        private var lastSourceKey: String = ""
        private var lastPageBaseSVGs: [String] = []
        private var lastZoom: Double = 1.0
        private var lastTopInset: Double = 28.0
        private var lastHighlightFillCSS: String = ""
        private var lastHighlightOutlineCSS: String = ""
        private var savedScrollRatio: Double = 0.0
        private var isDocumentReady = false
        private var loadToken: Int = 0
        private var lastHandledHighlightID: UUID?
        private var deferredHighlightRequest: PreviewHighlightRequest?
        private var deferredScrollPage: Int?

        init(
            onVisiblePageChanged: @escaping (Int) -> Void,
            onZoomChanged: @escaping (Double) -> Void,
            onGoToSource: @escaping ([PreviewSyncTarget]) -> Void
        ) {
            self.onVisiblePageChanged = onVisiblePageChanged
            self.onZoomChanged = onZoomChanged
            self.onGoToSource = onGoToSource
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
            pages: [PreviewPageSVG],
            syncGeometry: [PreviewSyncGeometryItem],
            selectionModel: [PreviewSelectionEntry],
            fontFaceCSS: String,
            highlightFillCSS: String,
            highlightOutlineCSS: String,
            zoom: Double,
            revision: Int,
            sourceKey: String,
            topInset: Double
        ) {
            guard revision != lastLoadedRevision, let webView else { return }
            let switchedSource = !lastSourceKey.isEmpty && sourceKey != lastSourceKey
            let baseSVGs = pages.map(\.svg)
            lastLoadedRevision = revision
            lastSourceKey = sourceKey
            lastZoom = zoom
            lastTopInset = topInset
            lastHighlightFillCSS = highlightFillCSS
            lastHighlightOutlineCSS = highlightOutlineCSS

            // Fast in-place update when only debug overlays changed (zero HTML reload / zero flicker)
            if isDocumentReady && !switchedSource && baseSVGs == lastPageBaseSVGs {
                applyDebugOverlays(pages: pages, in: webView)
                return
            }
            lastPageBaseSVGs = baseSVGs

            if switchedSource {
                loadToken += 1
                savedScrollRatio = 0.0
                deferredScrollPage = nil
                isDocumentReady = false
                let html = Self.buildHTML(
                    pages: pages,
                    syncGeometry: syncGeometry,
                    selectionModel: selectionModel,
                    fontFaceCSS: fontFaceCSS,
                    highlightFillCSS: highlightFillCSS,
                    highlightOutlineCSS: highlightOutlineCSS,
                    zoom: zoom,
                    topInset: topInset
                )
                webView.loadHTMLString(html, baseURL: nil)
            } else if isDocumentReady {
                loadToken += 1
                let expectedToken = loadToken
                isDocumentReady = false
                webView.evaluateJavaScript(
                    "(() => { const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight); return window.scrollY / max; })()"
                ) { [weak self] result, _ in
                    Task { @MainActor [weak self] in
                        guard let self, self.loadToken == expectedToken, let webView = self.webView else { return }
                        if let ratio = result as? Double, ratio.isFinite {
                            self.savedScrollRatio = max(0, min(1, ratio))
                        }
                        let html = Self.buildHTML(
                            pages: pages,
                            syncGeometry: syncGeometry,
                            selectionModel: selectionModel,
                            fontFaceCSS: fontFaceCSS,
                            highlightFillCSS: self.lastHighlightFillCSS,
                            highlightOutlineCSS: self.lastHighlightOutlineCSS,
                            zoom: self.lastZoom,
                            topInset: self.lastTopInset
                        )
                        webView.loadHTMLString(html, baseURL: nil)
                    }
                }
            } else {
                loadToken += 1
                isDocumentReady = false
                let html = Self.buildHTML(
                    pages: pages,
                    syncGeometry: syncGeometry,
                    selectionModel: selectionModel,
                    fontFaceCSS: fontFaceCSS,
                    highlightFillCSS: highlightFillCSS,
                    highlightOutlineCSS: highlightOutlineCSS,
                    zoom: zoom,
                    topInset: topInset
                )
                webView.loadHTMLString(html, baseURL: nil)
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
                webView.obscuredContentInsets = NSEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
            }
        }

        private static var usesNativeObscuredInsets: Bool {
            if #available(macOS 26.0, *) {
                return true
            }
            return false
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

        private func applyDebugOverlays(pages: [PreviewPageSVG], in webView: WKWebView) {
            let overlays = pages.map(\.debugOverlaySvg)
            webView.callAsyncJavaScript(
                "window.__setDebugOverlays && window.__setDebugOverlays(overlays);",
                arguments: ["overlays": overlays],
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
            guard let targetsData = try? JSONEncoder().encode(request.targets),
                  let targetsObj = try? JSONSerialization.jsonObject(with: targetsData) else { return }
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
            applyObscuredInsets(lastTopInset, on: webView)
            if !Self.usesNativeObscuredInsets {
                webView.callAsyncJavaScript(
                    "window.__applyTopInset && window.__applyTopInset(inset);",
                    arguments: ["inset": lastTopInset],
                    in: nil,
                    in: .page,
                    completionHandler: nil
                )
            }
            webView.callAsyncJavaScript(
                "window.__applyZoom && window.__applyZoom(zoom);",
                arguments: ["zoom": lastZoom],
                in: nil,
                in: .page,
                completionHandler: nil
            )
            if let deferred = deferredHighlightRequest {
                deferredHighlightRequest = nil
                deferredScrollPage = nil
                executeHighlight(deferred, in: webView)
            } else if let targetPage = deferredScrollPage {
                deferredScrollPage = nil
                let index = max(0, targetPage - 1)
                webView.callAsyncJavaScript(
                    "window.__scrollToPage && window.__scrollToPage(index);",
                    arguments: ["index": index],
                    in: nil,
                    in: .page,
                    completionHandler: nil
                )
            } else if savedScrollRatio > 0.001 {
                webView.callAsyncJavaScript(
                    "const max = Math.max(0, document.documentElement.scrollHeight - window.innerHeight); window.scrollTo(0, max * ratio);",
                    arguments: ["ratio": savedScrollRatio],
                    in: nil,
                    in: .page,
                    completionHandler: nil
                )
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
            let syncGeometryJSON: String = {
                guard let data = try? JSONEncoder().encode(syncGeometry),
                      let str = String(data: data, encoding: .utf8) else {
                    return "[]"
                }
                return str.replacingOccurrences(of: "</", with: "<\\/")
            }()
            let selectionModelJSON: String = {
                guard let data = try? JSONEncoder().encode(selectionModel),
                      let str = String(data: data, encoding: .utf8) else {
                    return "[]"
                }
                return str.replacingOccurrences(of: "</", with: "<\\/")
            }()
            let shells = pages.map { page in
                let w = max(1, page.width)
                let h = max(1, page.height)
                let debugLayer: String = page.debugOverlaySvg.isEmpty
                    ? ""
                    : "<svg class=\"scene-debug-overlay\" viewBox=\"0 0 \(w) \(h)\" width=\"\(w)\" height=\"\(h)\" aria-hidden=\"true\">\(page.debugOverlaySvg)</svg>"
                return """
                <div class="page-shell" data-page-index="\(page.index)" data-base-width="\(w)" data-base-height="\(h)" style="width:\(w * zoom)px;height:\(h * zoom)px;">
                <div class="scene-page" data-width="\(w)" data-height="\(h)" style="width:\(w)px;height:\(h)px;transform:scale(\(zoom));transform-origin:0 0;">
                \(page.svg)
                \(debugLayer)
                </div>
                </div>
                """
            }.joined(separator: "\n")

            let cssTopInset = Self.usesNativeObscuredInsets ? 0.0 : topInset
            return """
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
            html {
              margin: 0;
              padding: 0;
              background: Canvas;
              -webkit-font-smoothing: antialiased;
            }
            body {
              margin: 0;
              padding: 0;
              min-height: 100%;
              background: transparent;
            }
            .pages {
              display: flex;
              flex-direction: column;
              align-items: center;
              gap: 24px;
              padding: calc(var(--preview-top-inset) + 24px) 24px 24px 24px;
              min-width: max-content;
              box-sizing: border-box;
            }
            .page-shell {
              background: #ffffff;
              border-radius: 2px;
              box-shadow: 0 3px 12px rgba(0, 0, 0, 0.14), 0 0 0 1px rgba(128, 128, 128, 0.22);
              flex: 0 0 auto;
              overflow: hidden;
              position: relative;
              scroll-margin-top: calc(var(--preview-top-inset) + 16px);
            }
            .scene-page {
              color-scheme: light;
              position: relative;
              flex: none;
              background: #ffffff;
              overflow: hidden;
            }
            .scene-page > svg {
              display: block;
              overflow: visible;
              -webkit-user-select: none;
              user-select: none;
            }
            .scene-page > .scene-graphics-layer,
            .scene-html-layer,
            .scene-html-group {
              position: absolute;
              left: 0;
              top: 0;
              transform-origin: 0 0;
            }
            .scene-graphics-layer {
              pointer-events: none;
            }
            .scene-html-layer {
              width: 100%;
              height: 100%;
              pointer-events: none;
              overflow: hidden;
            }
            .scene-html-group {
              width: 0;
              height: 0;
              overflow: visible;
              pointer-events: none;
            }
            .scene-preview-text {
              -webkit-user-select: text;
              user-select: text;
              cursor: text;
              pointer-events: auto;
            }
            .scene-preview-text[data-selectable="false"] {
              -webkit-user-select: none;
              user-select: none;
              pointer-events: none;
            }
            .scene-html-text {
              overflow: visible;
              pointer-events: none;
            }
            .scene-page:not([data-mounted="true"]) foreignObject.scene-html-text {
              visibility: hidden;
            }
            .scene-column-layer {
              position: relative;
              width: 0;
              height: 0;
              overflow: visible;
              pointer-events: none;
            }
            .scene-text-column {
              position: absolute;
              writing-mode: vertical-rl;
              text-orientation: upright;
              white-space: pre;
              text-align: start;
              -webkit-user-select: text;
              user-select: text;
              pointer-events: auto;
              cursor: text;
              font-synthesis: none;
              font-weight: 400;
              transform-origin: center;
            }
            .scene-text-column[data-selectable="false"] {
              -webkit-user-select: none;
              user-select: none;
              pointer-events: none;
            }
            .scene-missing-glyph {
              color: #d90000;
            }
            .scene-debug-overlay {
              position: absolute;
              inset: 0;
              pointer-events: none;
              z-index: 8;
              overflow: visible;
            }
            .preview-sync-layer {
              position: absolute;
              inset: 0;
              pointer-events: none;
              z-index: 10;
            }
            .preview-sync-highlight {
              position: absolute;
              background: var(--preview-sync-fill);
              outline: 1.5px solid var(--preview-sync-outline);
              border-radius: 4px;
              pointer-events: none;
            }
            </style>
            </head>
            <body>
            <div class="pages">
            \(shells)
            </div>
            <script>
            // Split SVG foreignObject HTML layers into sibling DOM layers to avoid
            // WebKit foreignObject positioning/compositing bugs (matches web/js/preview/browser_page.js).
            (function mountAllBrowserPages() {
              document.querySelectorAll('.scene-page').forEach((shell) => {
                const svg = shell.firstElementChild;
                if (!svg || svg.tagName.toLowerCase() !== 'svg') {
                  shell.dataset.mounted = 'true';
                  return;
                }
                const debugOverlay = shell.querySelector(':scope > svg.scene-debug-overlay');
                const batches = Array.from(svg.querySelectorAll('foreignObject.scene-html-text'));
                if (!batches.length) {
                  shell.dataset.mounted = 'true';
                  return;
                }
                const pageW = Number(shell.dataset.width) || 646;
                const pageH = Number(shell.dataset.height) || 460;
                const fragment = document.createDocumentFragment();
                let start = { node: svg, offset: 0 };
                function graphics(endNode, endOffset) {
                  const range = document.createRange();
                  range.setStart(start.node, start.offset);
                  range.setEnd(endNode, endOffset);
                  let content = range.cloneContents();
                  if (!content.hasChildNodes()) return;
                  const layer = svg.cloneNode(false);
                  layer.classList.add('scene-graphics-layer');
                  layer.setAttribute('role', 'presentation');
                  layer.removeAttribute('aria-label');
                  for (const child of Array.from(content.childNodes)) {
                    if (child.nodeName === 'defs') child.remove();
                  }
                  for (let ancestor = range.commonAncestorContainer; ancestor && ancestor !== svg; ancestor = ancestor.parentNode) {
                    const wrapper = ancestor.cloneNode(false);
                    wrapper.append(content);
                    content = wrapper;
                  }
                  const defs = svg.querySelector('defs');
                  if (defs) layer.append(defs.cloneNode(true));
                  layer.append(content);
                  fragment.append(layer);
                }
                for (const batch of batches) {
                  const parent = batch.parentNode;
                  const offset = Array.from(parent.childNodes).indexOf(batch);
                  graphics(parent, offset);
                  const ancestors = [];
                  for (let n = parent; n && n !== svg; n = n.parentNode) ancestors.unshift(n);
                  const layer = document.createElement('div');
                  layer.className = 'scene-html-layer';
                  layer.style.width = pageW + 'px';
                  layer.style.height = pageH + 'px';
                  let target = layer;
                  for (const ancestor of ancestors) {
                    const wrapper = document.createElement('div');
                    wrapper.className = 'scene-html-group';
                    const matrix = ancestor.getAttribute('transform')?.match(/^matrix\\(([^)]+)\\)$/);
                    if (matrix) wrapper.style.transform = 'matrix(' + matrix[1].trim().split(/[ ,]+/).join(',') + ')';
                    const opacity = ancestor.getAttribute('opacity');
                    if (opacity !== null) wrapper.style.opacity = opacity;
                    const clip = ancestor.getAttribute('clip-path')?.match(/^url\\(#(.+)\\)$/);
                    const rect = clip && Array.from(svg.querySelectorAll('clipPath')).find((n) => n.id === clip[1])?.firstElementChild;
                    if (rect) {
                      const x = Number(rect.getAttribute('x')), y = Number(rect.getAttribute('y'));
                      const right = x + Number(rect.getAttribute('width')), bottom = y + Number(rect.getAttribute('height'));
                      wrapper.style.clipPath = 'polygon(' + x + 'px ' + y + 'px,' + right + 'px ' + y + 'px,' + right + 'px ' + bottom + 'px,' + x + 'px ' + bottom + 'px)';
                    }
                    target.append(wrapper);
                    target = wrapper;
                  }
                  if (batch.firstElementChild) {
                    target.append(batch.firstElementChild.cloneNode(true));
                  }
                  fragment.append(layer);
                  start = { node: parent, offset: offset + 1 };
                }
                graphics(svg, svg.childNodes.length);
                shell.replaceChildren(fragment);
                if (debugOverlay) shell.appendChild(debugOverlay);
                shell.dataset.mounted = 'true';
              });
            })();
            window.__setDebugOverlays = function(overlays) {
              const SVG_NS = 'http://www.w3.org/2000/svg';
              document.querySelectorAll('.page-shell').forEach((pageShell) => {
                const idx = Number(pageShell.dataset.pageIndex);
                const scenePage = pageShell.querySelector('.scene-page');
                if (!scenePage) return;
                scenePage.querySelector(':scope > svg.scene-debug-overlay')?.remove();
                const markup = Array.isArray(overlays) ? overlays[idx] : '';
                if (!markup) return;
                const w = Number(scenePage.dataset.width) || 646;
                const h = Number(scenePage.dataset.height) || 460;
                const svg = document.createElementNS(SVG_NS, 'svg');
                svg.setAttribute('class', 'scene-debug-overlay');
                svg.setAttribute('viewBox', '0 0 ' + w + ' ' + h);
                svg.setAttribute('width', String(w));
                svg.setAttribute('height', String(h));
                svg.setAttribute('aria-hidden', 'true');
                svg.innerHTML = markup;
                const syncLayer = scenePage.querySelector(':scope > .preview-sync-layer');
                if (syncLayer) {
                  scenePage.insertBefore(svg, syncLayer);
                } else {
                  scenePage.appendChild(svg);
                }
              });
            };
            window.__applyTopInset = function(px) {
              const inset = Math.max(0, Number(px) || 28);
              document.documentElement.style.setProperty('--preview-top-inset', inset + 'px');
            };
            window.__applyHighlightColors = function(fill, outline) {
              if (fill) document.documentElement.style.setProperty('--preview-sync-fill', fill);
              if (outline) document.documentElement.style.setProperty('--preview-sync-outline', outline);
            };
            window.__applyZoom = function(z) {
              const zoom = Math.max(0.05, Math.min(4.0, Number(z) || 1.0));
              document.querySelectorAll('.page-shell').forEach((el) => {
                const bw = Number(el.dataset.baseWidth) || 646;
                const bh = Number(el.dataset.baseHeight) || 460;
                el.style.width = (bw * zoom) + 'px';
                el.style.height = (bh * zoom) + 'px';
                const page = el.querySelector('.scene-page');
                if (page) page.style.transform = 'scale(' + zoom + ')';
              });
            };
            let __programmaticScrollUntil = 0;
            window.__scrollToPage = function(idx) {
              const target = document.querySelector('.page-shell[data-page-index="' + idx + '"]');
              if (target) {
                __programmaticScrollUntil = Date.now() + 500;
                target.scrollIntoView({ behavior: 'smooth', block: 'start' });
              }
            };
            (function() {
              const shells = Array.from(document.querySelectorAll('.page-shell'));
              if (!shells.length || typeof IntersectionObserver === 'undefined') return;
              const ratios = new Map();
              let lastReported = -1;
              const observer = new IntersectionObserver((entries) => {
                for (const entry of entries) {
                  ratios.set(Number(entry.target.dataset.pageIndex), entry.intersectionRatio);
                }
                if (Date.now() < __programmaticScrollUntil) return;
                let bestIdx = 0;
                let bestRatio = -1;
                for (const [idx, r] of ratios.entries()) {
                  if (r > bestRatio) {
                    bestRatio = r;
                    bestIdx = idx;
                  }
                }
                const pageNum = bestIdx + 1;
                if (bestRatio > 0 && pageNum !== lastReported) {
                  lastReported = pageNum;
                  window.webkit?.messageHandlers?.previewPageChanged?.postMessage(pageNum);
                }
              }, { threshold: [0, 0.1, 0.25, 0.5, 0.75, 1.0] });
              shells.forEach((s) => observer.observe(s));
            })();

            // Bidirectional Editor <-> Preview sync (Go to Preview highlights & Go to Source hit-testing)
            window.__syncGeometry = \(syncGeometryJSON);
            window.__selectionEntries = \(selectionModelJSON);

            // Reading-order preview text selection & copy (matches web/js/preview/selection.js)
            const __previewSelectionAPI = (function installPreviewSelection() {
              const root = document.querySelector('.pages');
              const rawEntries = Array.isArray(window.__selectionEntries) ? window.__selectionEntries : [];
              const entries = rawEntries.map((e, idx) => ({
                id: String(e.id ?? ''),
                index: idx,
                text: String(e.text ?? ''),
                suffix: String(e.suffix ?? ''),
                breakAfter: Boolean(e.breakAfter),
                source: e.source ?? null,
              }));
              const byId = new Map(entries.map((e) => [e.id, e]));
              const model = { entries, byId };
              if (!root || !entries.length) {
                return {
                  getSelectedText: () => '',
                  getSelectedSources: () => [],
                };
              }

              root.tabIndex = 0;
              const graphemes = typeof Intl !== 'undefined' && typeof Intl.Segmenter === 'function'
                ? new Intl.Segmenter(undefined, { granularity: 'grapheme' })
                : null;

              function snap(text, offset, end) {
                offset = Math.max(0, Math.min(text.length, offset));
                if (!graphemes || offset === 0 || offset === text.length) return offset;
                for (const part of graphemes.segment(text)) {
                  const next = part.index + part.segment.length;
                  if (offset > part.index && offset < next) return end ? next : part.index;
                }
                return offset;
              }

              function previewSelectionText(a, b) {
                if (a.index > b.index || (a.index === b.index && a.offset > b.offset)) [a, b] = [b, a];
                const parts = [];
                for (let i = a.index; i <= b.index; i += 1) {
                  const n = model.entries[i];
                  const start = snap(n.text, i === a.index ? a.offset : 0, false);
                  const end = snap(n.text, i === b.index ? b.offset : n.text.length, true);
                  if (end > start) parts.push(n.text.slice(start, end) + (end === n.text.length ? n.suffix : ''));
                  if (i < b.index && n.breakAfter) parts.push('\\n');
                }
                return parts.join('');
              }

              function previewRunEndpoint(mapping, offset, end = false) {
                let remaining = Math.max(0, offset);
                for (let i = 0; i < mapping.length; i += 1) {
                  const [id, length] = mapping[i];
                  if (remaining < length || (remaining === length && (end || i === mapping.length - 1))) {
                    const entry = model.byId.get(id);
                    return entry && { index: entry.index, offset: Math.min(remaining, length) };
                  }
                  remaining -= length;
                }
                return null;
              }

              function endpoint(node, offset, end = false) {
                if (!node) return null;
                if (node === root || node === document.body || node === document.documentElement) {
                  const entry = offset === 0 ? model.entries[0] : model.entries[model.entries.length - 1];
                  return entry && { index: entry.index, offset: offset === 0 ? 0 : entry.text.length };
                }
                const run = (node.nodeType === 1 ? node : node.parentElement)?.closest('[data-scene-run]');
                if (run && root.contains(run)) {
                  let runOffset;
                  if (node === run.firstChild && node.nodeType === 3) {
                    runOffset = offset;
                  } else {
                    const before = document.createRange();
                    before.setStart(run, 0);
                    before.setEnd(node, offset);
                    const fragment = before.cloneContents();
                    runOffset = fragment.textContent.length;
                    for (const marker of fragment.querySelectorAll('[data-missing-original], [data-source-original]')) {
                      if (marker.textContent) {
                        const original = marker.dataset.sourceOriginal ?? marker.dataset.missingOriginal ?? '';
                        runOffset += original.length - marker.textContent.length;
                      }
                    }
                  }
                  return previewRunEndpoint(JSON.parse(run.dataset.sceneRun), runOffset, end);
                }
                let element = (node.nodeType === 1 ? node : node.parentElement)?.closest('[data-scene-text]');
                if (!element && node.nodeType === 1 && root.contains(node)) {
                  const child = node.childNodes[offset] ?? node.childNodes[offset - 1];
                  const selector = '[data-scene-text]:not([data-selectable="false"]), [data-scene-run]:not([data-selectable="false"])';
                  const candidates = child?.nodeType === 1
                    ? [child, ...child.querySelectorAll(selector)].filter((e) => e.matches(selector))
                    : [];
                  element = offset < node.childNodes.length ? candidates[0] : candidates[candidates.length - 1];
                  offset = offset < node.childNodes.length ? 0 : (element?.textContent?.length ?? 0);
                  if (element?.dataset?.sceneRun) {
                    return previewRunEndpoint(JSON.parse(element.dataset.sceneRun), offset, end);
                  }
                }
                if (!element || !root.contains(element)) return null;
                const entry = model.byId.get(element.dataset.sceneText);
                if (node.nodeType === 3 && node.parentElement !== element) {
                  const before = document.createRange();
                  before.setStart(element, 0);
                  before.setEnd(node, offset);
                  const fragment = before.cloneContents();
                  offset = fragment.textContent.length;
                  for (const marker of fragment.querySelectorAll('[data-missing-original], [data-source-original]')) {
                    if (marker.textContent) {
                      const original = marker.dataset.sourceOriginal ?? marker.dataset.missingOriginal ?? '';
                      offset += original.length - marker.textContent.length;
                    }
                  }
                }
                return entry && { index: entry.index, offset: node.nodeType === 3 ? offset : (offset === 0 ? 0 : entry.text.length) };
              }

              function resolveSelectionEndpoints() {
                const selection = window.getSelection();
                if (!selection || selection.isCollapsed || !selection.rangeCount) return null;
                const range = selection.getRangeAt(0);
                if (!root.contains(range.commonAncestorContainer) && !range.intersectsNode(root)) return null;
                const forward = range.startContainer === selection.anchorNode && range.startOffset === selection.anchorOffset;
                const a = endpoint(selection.anchorNode, selection.anchorOffset, !forward);
                const b = endpoint(selection.focusNode, selection.focusOffset, forward);
                if (!a || !b) return null;
                return { a, b };
              }

              document.addEventListener('copy', (event) => {
                const resolved = resolveSelectionEndpoints();
                if (!resolved || !event.clipboardData) return;
                event.clipboardData.setData('text/plain', previewSelectionText(resolved.a, resolved.b));
                event.preventDefault();
              });

              root.addEventListener('pointerdown', (event) => {
                if (event.button === 0 && !event.shiftKey &&
                    !event.target?.closest?.('[data-scene-text][data-selectable="true"], [data-scene-run][data-selectable="true"]')) {
                  window.getSelection()?.removeAllRanges();
                }
              });

              document.addEventListener('keydown', (event) => {
                if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'a') {
                  event.preventDefault();
                  const range = document.createRange();
                  range.selectNodeContents(root);
                  const selection = window.getSelection();
                  selection?.removeAllRanges();
                  selection?.addRange(range);
                }
              });

              return {
                getSelectedText() {
                  const resolved = resolveSelectionEndpoints();
                  if (!resolved) return '';
                  return previewSelectionText(resolved.a, resolved.b);
                },
                getSelectedSources() {
                  const resolved = resolveSelectionEndpoints();
                  if (!resolved) return [];
                  let { a, b } = resolved;
                  if (a.index > b.index || (a.index === b.index && a.offset > b.offset)) [a, b] = [b, a];
                  let startIdx = a.index;
                  let endIdx = b.index;
                  if (startIdx < endIdx && a.offset >= model.entries[startIdx].text.length) startIdx += 1;
                  if (endIdx > startIdx && b.offset === 0) endIdx -= 1;
                  if (startIdx === endIdx && a.offset >= b.offset) return [];
                  const sources = [];
                  const seen = new Set();
                  for (let i = startIdx; i <= endIdx; i += 1) {
                    const src = model.entries[i]?.source;
                    if (!src || src.line == null) continue;
                    const key = (src.file ?? '') + ':' + src.line + ':' + (src.charIndex ?? '');
                    if (!seen.has(key)) {
                      seen.add(key);
                      sources.push({ file: src.file ?? null, line: src.line, charIndex: src.charIndex ?? null });
                    }
                  }
                  return sources;
                },
              };
            })();
            window.__getPreviewSelectionText = () => __previewSelectionAPI.getSelectedText();
            window.__lastContextClientPoint = null;
            document.addEventListener('contextmenu', (e) => {
              window.__lastContextClientPoint = { x: e.clientX, y: e.clientY };
            }, true);

            window.__clearPreviewHighlights = function() {
              document.querySelectorAll('.preview-sync-layer').forEach((el) => el.remove());
            };

            function __mergeSyncHighlightRects(items) {
              if (!Array.isArray(items) || !items.length) return [];
              const norm = items
                .filter((item) => item && Number.isFinite(item.x) && Number.isFinite(item.y))
                .map((item) => ({
                  x: item.x,
                  y: item.y,
                  size: Number.isFinite(item.size) && item.size > 0 ? item.size : 20,
                  scaleX: Number.isFinite(item.scaleX) && item.scaleX > 0 ? item.scaleX : 1,
                }));
              if (!norm.length) return [];

              const colBuckets = [];
              for (const item of norm) {
                let bestBucket = null;
                let bestDx = Infinity;
                for (const bucket of colBuckets) {
                  const minSize = Math.min(item.size, bucket.avgSize);
                  const maxSize = Math.max(item.size, bucket.avgSize);
                  const minW = Math.min(item.size * item.scaleX, bucket.avgWidth);
                  if (maxSize / minSize > 1.25) continue;
                  if (Math.max(item.scaleX, bucket.avgScaleX) / Math.min(item.scaleX, bucket.avgScaleX) > 1.35) continue;
                  const dx = Math.abs(item.x - bucket.meanX);
                  const xTol = Math.max(minW * 0.35, 3);
                  if (dx <= xTol && dx < bestDx) {
                    bestDx = dx;
                    bestBucket = bucket;
                  }
                }
                if (bestBucket) {
                  const n = bestBucket.items.length;
                  bestBucket.meanX = (bestBucket.meanX * n + item.x) / (n + 1);
                  bestBucket.avgSize = (bestBucket.avgSize * n + item.size) / (n + 1);
                  bestBucket.avgScaleX = (bestBucket.avgScaleX * n + item.scaleX) / (n + 1);
                  bestBucket.avgWidth = bestBucket.avgSize * bestBucket.avgScaleX;
                  bestBucket.items.push(item);
                } else {
                  colBuckets.push({
                    meanX: item.x,
                    avgSize: item.size,
                    avgScaleX: item.scaleX,
                    avgWidth: item.size * item.scaleX,
                    items: [item],
                  });
                }
              }

              const multiSpans = [];
              const singletons = [];
              for (const bucket of colBuckets) {
                bucket.items.sort((a, b) => a.y - b.y);
                let current = [bucket.items[0]];
                for (let i = 1; i < bucket.items.length; i += 1) {
                  const prev = bucket.items[i - 1];
                  const curr = bucket.items[i];
                  if (curr.y - prev.y <= Math.max(prev.size, curr.size) * 1.75) {
                    current.push(curr);
                  } else {
                    if (current.length > 1) multiSpans.push(current);
                    else singletons.push(current[0]);
                    current = [curr];
                  }
                }
                if (current.length > 1) multiSpans.push(current);
                else singletons.push(current[0]);
              }

              const rowBuckets = [];
              for (const item of singletons) {
                let bestBucket = null;
                let bestDy = Infinity;
                for (const bucket of rowBuckets) {
                  const minSize = Math.min(item.size, bucket.avgSize);
                  const maxSize = Math.max(item.size, bucket.avgSize);
                  if (maxSize / minSize > 1.25) continue;
                  const dy = Math.abs(item.y - bucket.meanY);
                  if (dy <= Math.max(minSize * 0.28, 3) && dy < bestDy) {
                    bestDy = dy;
                    bestBucket = bucket;
                  }
                }
                if (bestBucket) {
                  const n = bestBucket.items.length;
                  bestBucket.meanY = (bestBucket.meanY * n + item.y) / (n + 1);
                  bestBucket.avgSize = (bestBucket.avgSize * n + item.size) / (n + 1);
                  bestBucket.items.push(item);
                } else {
                  rowBuckets.push({ meanY: item.y, avgSize: item.size, items: [item] });
                }
              }

              const allSpans = [...multiSpans];
              for (const bucket of rowBuckets) {
                bucket.items.sort((a, b) => a.x - b.x);
                let current = [bucket.items[0]];
                for (let i = 1; i < bucket.items.length; i += 1) {
                  const prev = bucket.items[i - 1];
                  const curr = bucket.items[i];
                  const gapLimit = Math.max(prev.size * prev.scaleX, curr.size * curr.scaleX) * 1.75;
                  if (curr.x - prev.x <= gapLimit) {
                    current.push(curr);
                  } else {
                    allSpans.push(current);
                    current = [curr];
                  }
                }
                allSpans.push(current);
              }

              const rects = allSpans.map((span) => {
                let left = Infinity, right = -Infinity, top = Infinity, bottom = -Infinity;
                for (const item of span) {
                  const halfW = item.size * item.scaleX * 0.54;
                  const halfH = item.size * 0.54;
                  if (item.x - halfW < left) left = item.x - halfW;
                  if (item.x + halfW > right) right = item.x + halfW;
                  if (item.y - halfH < top) top = item.y - halfH;
                  if (item.y + halfH > bottom) bottom = item.y + halfH;
                }
                return { left, top, width: Math.max(1, right - left), height: Math.max(1, bottom - top) };
              });

              rects.sort((a, b) => {
                const aCenterX = a.left + a.width / 2;
                const bCenterX = b.left + b.width / 2;
                if (Math.abs(aCenterX - bCenterX) > 4) return bCenterX - aCenterX;
                return a.top - b.top;
              });
              return rects;
            }

            window.__highlightPreviewTargets = function(targets, activeFile, showOverlay) {
              window.__clearPreviewHighlights();
              const geometry = window.__syncGeometry || [];
              if (!targets || !targets.length || !geometry.length) return false;

              const targetKeys = new Set();
              const fallbackKeys = new Set();
              const lineWildcardFiles = new Set();
              const lineWildcardFallback = new Set();
              for (const t of targets) {
                const f = t.file ?? activeFile ?? '';
                if (t.charIndex == null) {
                  lineWildcardFiles.add(f + ':' + t.line);
                  lineWildcardFallback.add(String(t.line));
                } else {
                  targetKeys.add(f + ':' + t.line + ':' + t.charIndex);
                  fallbackKeys.add(t.line + ':' + t.charIndex);
                }
              }

              const matched = geometry.filter((item) => {
                if (item.line == null) return false;
                const itemFile = item.file ?? activeFile ?? '';
                if (lineWildcardFiles.has(itemFile + ':' + item.line)) return true;
                if (!item.file && lineWildcardFallback.has(String(item.line))) return true;
                if (item.charIndex == null) return false;
                if (targetKeys.has(itemFile + ':' + item.line + ':' + item.charIndex)) return true;
                if (!item.file && fallbackKeys.has(item.line + ':' + item.charIndex)) return true;
                return false;
              });
              if (!matched.length) return false;

              const byPage = new Map();
              for (const item of matched) {
                if (!byPage.has(item.pageIndex)) byPage.set(item.pageIndex, []);
                byPage.get(item.pageIndex).push(item);
              }

              let firstHighlightEl = null;
              let firstShell = null;
              for (const [pageIndex, items] of byPage.entries()) {
                const pageShell = document.querySelector('.page-shell[data-page-index="' + pageIndex + '"]');
                const scenePage = pageShell?.querySelector('.scene-page');
                if (!pageShell || !scenePage) continue;
                if (!firstShell) firstShell = pageShell;
                if (showOverlay) {
                  const layer = document.createElement('div');
                  layer.className = 'preview-sync-layer';
                  for (const rect of __mergeSyncHighlightRects(items)) {
                    const box = document.createElement('div');
                    box.className = 'preview-sync-highlight';
                    box.style.left = rect.left + 'px';
                    box.style.top = rect.top + 'px';
                    box.style.width = rect.width + 'px';
                    box.style.height = rect.height + 'px';
                    layer.appendChild(box);
                    if (!firstHighlightEl) firstHighlightEl = box;
                  }
                  scenePage.appendChild(layer);
                }
              }

              const scrollTarget = firstHighlightEl || firstShell;
              if (scrollTarget) {
                __programmaticScrollUntil = Date.now() + 600;
                scrollTarget.scrollIntoView({ behavior: 'smooth', block: 'center', inline: 'center' });
              }
              return true;
            };

            function __resolveSourcesFromSelection() {
              const modelSources = __previewSelectionAPI.getSelectedSources();
              if (modelSources.length) return modelSources;
              const sel = window.getSelection();
              if (!sel || sel.isCollapsed || sel.rangeCount === 0) return [];
              const range = sel.getRangeAt(0);
              const rects = Array.from(range.getClientRects()).filter((r) => r.width > 0.5 && r.height > 0.5);
              if (!rects.length) return [];

              const geometry = window.__syncGeometry || [];
              const found = [];
              const seen = new Set();
              const shells = Array.from(document.querySelectorAll('.page-shell'));
              for (const shell of shells) {
                const pageIdx = Number(shell.dataset.pageIndex);
                const scenePage = shell.querySelector('.scene-page');
                if (!scenePage) continue;
                const pageRect = scenePage.getBoundingClientRect();
                const baseW = Number(shell.dataset.baseWidth) || 646;
                const scale = pageRect.width / baseW;
                if (!(scale > 0)) continue;

                const pageRects = rects.filter((r) =>
                  r.right >= pageRect.left && r.left <= pageRect.right &&
                  r.bottom >= pageRect.top && r.top <= pageRect.bottom
                );
                if (!pageRects.length) continue;

                for (const item of geometry) {
                  if (item.pageIndex !== pageIdx || item.line == null) continue;
                  const cx = pageRect.left + item.x * scale;
                  const cy = pageRect.top + item.y * scale;
                  const pad = (Number(item.size) || 20) * scale * 0.45;
                  const hits = pageRects.some((r) =>
                    cx >= r.left - pad && cx <= r.right + pad &&
                    cy >= r.top - pad && cy <= r.bottom + pad
                  );
                  if (hits) {
                    const key = (item.file ?? '') + ':' + item.line + ':' + (item.charIndex ?? '');
                    if (!seen.has(key)) {
                      seen.add(key);
                      found.push({ file: item.file ?? null, line: item.line, charIndex: item.charIndex ?? null });
                    }
                  }
                }
              }
              return found;
            }

            function __resolveSourcesAtPoint(clientX, clientY) {
              const shells = Array.from(document.querySelectorAll('.page-shell'));
              const geometry = window.__syncGeometry || [];
              for (const shell of shells) {
                const scenePage = shell.querySelector('.scene-page');
                if (!scenePage) continue;
                const rect = scenePage.getBoundingClientRect();
                if (clientX < rect.left || clientX > rect.right || clientY < rect.top || clientY > rect.bottom) continue;
                const pageIdx = Number(shell.dataset.pageIndex);
                const baseW = Number(shell.dataset.baseWidth) || 646;
                const scale = rect.width / baseW;
                if (!(scale > 0)) continue;
                const px = (clientX - rect.left) / scale;
                const py = (clientY - rect.top) / scale;

                let best = null;
                let bestDist = Infinity;
                for (const item of geometry) {
                  if (item.pageIndex !== pageIdx || item.line == null) continue;
                  const dx = item.x - px;
                  const dy = item.y - py;
                  const dist = Math.hypot(dx, dy);
                  const maxDist = Math.max((Number(item.size) || 20) * 1.15, 24);
                  if (dist <= maxDist && dist < bestDist) {
                    bestDist = dist;
                    best = item;
                  }
                }
                if (best) {
                  return [{ file: best.file ?? null, line: best.line, charIndex: best.charIndex ?? null }];
                }
              }
              return [];
            }

            function __postGoToSource(sources) {
              if (!sources || !sources.length) return;
              window.__clearPreviewHighlights();
              window.webkit?.messageHandlers?.previewGoToSource?.postMessage(JSON.stringify(sources));
            }

            window.__triggerGoToSourceFromContextMenu = function() {
              let sources = __resolveSourcesFromSelection();
              if (!sources.length && window.__lastContextClientPoint) {
                sources = __resolveSourcesAtPoint(window.__lastContextClientPoint.x, window.__lastContextClientPoint.y);
              }
              if (sources.length) {
                window.getSelection()?.removeAllRanges();
                __postGoToSource(sources);
              }
            };

            document.addEventListener('dblclick', (e) => {
              let sources = __resolveSourcesFromSelection();
              if (!sources.length) {
                sources = __resolveSourcesAtPoint(e.clientX, e.clientY);
              }
              if (sources.length) {
                __postGoToSource(sources);
              }
            });

            document.addEventListener('mousedown', (e) => {
              if (e.button === 0) {
                window.__clearPreviewHighlights();
              }
            });

            document.addEventListener('keydown', (e) => {
              if (e.key === 'Escape') {
                window.__clearPreviewHighlights();
              }
            });
            </script>
            </body>
            </html>
            """
        }
    }
}
