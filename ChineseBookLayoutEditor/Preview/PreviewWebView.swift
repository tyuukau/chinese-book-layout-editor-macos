import AppKit
import SwiftUI
import WebKit

private final class ZoomablePreviewWebView: WKWebView {
    var onZoomDelta: ((Double) -> Void)?

    override func magnify(with event: NSEvent) {
        let factor = 1.0 + Double(event.magnification)
        if factor.isFinite, factor > 0 {
            onZoomDelta?(factor)
        }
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
    let fontFaceCSS: String
    let zoom: Double
    let revision: Int
    let sourceKey: String
    let topInset: Double
    let requestedScrollPage: Int?
    let onVisiblePageChanged: (Int) -> Void
    let onZoomChanged: (Double) -> Void
    let onHandledScrollRequest: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onVisiblePageChanged: onVisiblePageChanged,
            onZoomChanged: onZoomChanged
        )
    }

    func makeNSView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: Coordinator.pageMessageName)

        let config = WKWebViewConfiguration()
        config.userContentController = contentController

        let webView = ZoomablePreviewWebView(frame: .zero, configuration: config)
        webView.underPageBackgroundColor = .textBackgroundColor
        webView.allowsMagnification = false
        webView.navigationDelegate = context.coordinator
        webView.onZoomDelta = { [weak coordinator = context.coordinator] factor in
            coordinator?.handleInteractiveZoom(factor: factor)
        }

        context.coordinator.webView = webView
        context.coordinator.applyObscuredInsets(topInset, on: webView)
        context.coordinator.loadIfNeeded(
            pages: pages,
            fontFaceCSS: fontFaceCSS,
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
        context.coordinator.loadIfNeeded(
            pages: pages,
            fontFaceCSS: fontFaceCSS,
            zoom: zoom,
            revision: revision,
            sourceKey: sourceKey,
            topInset: topInset
        )
        context.coordinator.applyZoomIfNeeded(zoom)
        context.coordinator.applyTopInsetIfNeeded(topInset)

        if let targetPage = requestedScrollPage {
            context.coordinator.scrollToPage(targetPage)
            DispatchQueue.main.async {
                onHandledScrollRequest()
            }
        }
    }

    static func dismantleNSView(_ nsView: WKWebView, coordinator: Coordinator) {
        nsView.configuration.userContentController.removeScriptMessageHandler(forName: Coordinator.pageMessageName)
    }

    @MainActor
    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        static let pageMessageName = "previewPageChanged"

        var onVisiblePageChanged: (Int) -> Void
        var onZoomChanged: (Double) -> Void
        weak var webView: WKWebView?

        private var lastLoadedRevision: Int = -1
        private var lastSourceKey: String = ""
        private var lastZoom: Double = 1.0
        private var lastTopInset: Double = 32.0
        private var savedScrollRatio: Double = 0.0
        private var isDocumentReady = false

        init(
            onVisiblePageChanged: @escaping (Int) -> Void,
            onZoomChanged: @escaping (Double) -> Void
        ) {
            self.onVisiblePageChanged = onVisiblePageChanged
            self.onZoomChanged = onZoomChanged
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
            fontFaceCSS: String,
            zoom: Double,
            revision: Int,
            sourceKey: String,
            topInset: Double
        ) {
            guard revision != lastLoadedRevision, let webView else { return }
            let switchedSource = !lastSourceKey.isEmpty && sourceKey != lastSourceKey
            lastLoadedRevision = revision
            lastSourceKey = sourceKey
            lastZoom = zoom
            lastTopInset = topInset

            if switchedSource {
                savedScrollRatio = 0.0
                isDocumentReady = false
                let html = Self.buildHTML(pages: pages, fontFaceCSS: fontFaceCSS, zoom: zoom, topInset: topInset)
                webView.loadHTMLString(html, baseURL: nil)
            } else if isDocumentReady {
                webView.evaluateJavaScript(
                    "(() => { const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight); return window.scrollY / max; })()"
                ) { [weak self] result, _ in
                    Task { @MainActor [weak self] in
                        guard let self, let webView = self.webView else { return }
                        if let ratio = result as? Double, ratio.isFinite {
                            self.savedScrollRatio = max(0, min(1, ratio))
                        }
                        self.isDocumentReady = false
                        let html = Self.buildHTML(pages: pages, fontFaceCSS: fontFaceCSS, zoom: zoom, topInset: self.lastTopInset)
                        webView.loadHTMLString(html, baseURL: nil)
                    }
                }
            } else {
                isDocumentReady = false
                let html = Self.buildHTML(pages: pages, fontFaceCSS: fontFaceCSS, zoom: zoom, topInset: topInset)
                webView.loadHTMLString(html, baseURL: nil)
            }
        }

        func applyZoomIfNeeded(_ zoom: Double) {
            guard abs(zoom - lastZoom) > 0.001, let webView else { return }
            lastZoom = zoom
            if isDocumentReady {
                webView.evaluateJavaScript("window.__applyZoom && window.__applyZoom(\(zoom));")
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
                webView.evaluateJavaScript("window.__applyTopInset && window.__applyTopInset(\(topInset));")
            }
        }

        func scrollToPage(_ oneBasedPage: Int) {
            guard let webView, isDocumentReady else { return }
            let index = max(0, oneBasedPage - 1)
            webView.evaluateJavaScript("window.__scrollToPage && window.__scrollToPage(\(index));")
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isDocumentReady = true
            applyObscuredInsets(lastTopInset, on: webView)
            if !Self.usesNativeObscuredInsets {
                webView.evaluateJavaScript("window.__applyTopInset && window.__applyTopInset(\(lastTopInset));")
            }
            webView.evaluateJavaScript("window.__applyZoom && window.__applyZoom(\(lastZoom));")
            if savedScrollRatio > 0.001 {
                let ratio = savedScrollRatio
                webView.evaluateJavaScript(
                    "(() => { const max = Math.max(0, document.documentElement.scrollHeight - window.innerHeight); window.scrollTo(0, max * \(ratio)); })()"
                )
            }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == Self.pageMessageName else { return }
            if let page = message.body as? Int, page >= 1 {
                onVisiblePageChanged(page)
            } else if let num = message.body as? NSNumber, num.intValue >= 1 {
                onVisiblePageChanged(num.intValue)
            }
        }

        private static func buildHTML(pages: [PreviewPageSVG], fontFaceCSS: String, zoom: Double, topInset: Double) -> String {
            let shells = pages.map { page in
                let w = max(1, page.width)
                let h = max(1, page.height)
                return """
                <div class="page-shell" data-page-index="\(page.index)" data-base-width="\(w)" data-base-height="\(h)" style="width:\(w * zoom)px;height:\(h * zoom)px;">
                <div class="scene-page" data-width="\(w)" data-height="\(h)" style="width:\(w)px;height:\(h)px;transform:scale(\(zoom));transform-origin:0 0;">
                \(page.svg)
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
            .scene-missing-glyph {
              color: #d90000;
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
                if (!svg || svg.tagName.toLowerCase() !== 'svg') return;
                const batches = Array.from(svg.querySelectorAll('foreignObject.scene-html-text'));
                if (!batches.length) return;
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
              });
            })();
            window.__applyTopInset = function(px) {
              const inset = Math.max(0, Number(px) || 32);
              document.documentElement.style.setProperty('--preview-top-inset', inset + 'px');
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
            </script>
            </body>
            </html>
            """
        }
    }
}
