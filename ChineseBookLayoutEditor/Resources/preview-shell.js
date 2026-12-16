// Virtualized page mounting: keep off-screen pages as empty placeholder shells and
// fetch page SVGs on demand via woodblock-preview:// so neither DOM nor JS heap holds
// off-screen pages in memory.
const __SVG_NS = 'http://www.w3.org/2000/svg';

function __setDebugOverlayMarkup(scenePage, markup) {
  scenePage.querySelector(':scope > svg.scene-debug-overlay')?.remove();
  if (!markup) return;
  const w = Number(scenePage.dataset.width) || 646;
  const h = Number(scenePage.dataset.height) || 460;
  const svg = document.createElementNS(__SVG_NS, 'svg');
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
}

async function __applyDebugOverlayToScenePage(scenePage, idx, expectedGen, pageShell) {
  if (!window.__useFetchAssets) {
    const overlays = window.__debugOverlays;
    const markup = Array.isArray(overlays) ? overlays[idx] : '';
    __setDebugOverlayMarkup(scenePage, markup);
    return;
  }
  if (!window.__pageHasDebug?.[idx]) {
    __setDebugOverlayMarkup(scenePage, '');
    return;
  }
  const expectedRev = window.__debugRev || 0;
  try {
    const res = await fetch('debug-' + idx + '.svg?v=' + expectedRev);
    if ((window.__debugRev || 0) !== expectedRev) return;
    if (pageShell && expectedGen != null && Number(pageShell.dataset.mountGen) !== expectedGen) return;
    if (!res.ok) {
      __setDebugOverlayMarkup(scenePage, '');
      return;
    }
    const markup = await res.text();
    if ((window.__debugRev || 0) !== expectedRev) return;
    if (pageShell && expectedGen != null && Number(pageShell.dataset.mountGen) !== expectedGen) return;
    __setDebugOverlayMarkup(scenePage, markup);
  } catch (_) {}
}

function __splitForeignObjectLayers(scenePage, rawSvg) {
  const syncLayer = scenePage.querySelector(':scope > .preview-sync-layer');
  scenePage.innerHTML = rawSvg;
  const svg = scenePage.firstElementChild;
  if (svg && svg.tagName.toLowerCase() === 'svg') {
    const batches = Array.from(svg.querySelectorAll('foreignObject.scene-html-text'));
    if (batches.length) {
      const pageW = Number(scenePage.dataset.width) || 646;
      const pageH = Number(scenePage.dataset.height) || 460;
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
          const matrix = ancestor.getAttribute('transform')?.match(/^matrix\(([^)]+)\)$/);
          if (matrix) wrapper.style.transform = 'matrix(' + matrix[1].trim().split(/[ ,]+/).join(',') + ')';
          const opacity = ancestor.getAttribute('opacity');
          if (opacity !== null) wrapper.style.opacity = opacity;
          const clip = ancestor.getAttribute('clip-path')?.match(/^url\(#(.+)\)$/);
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
      scenePage.replaceChildren(fragment);
    }
  }
  if (syncLayer) scenePage.appendChild(syncLayer);
}

const __inflightMounts = new Map();

function __mountBrowserPage(pageShell) {
  if (!pageShell) return Promise.resolve();
  if (pageShell.dataset.mounted === 'true') return Promise.resolve();
  const existing = __inflightMounts.get(pageShell);
  if (existing) return existing;
  const scenePage = pageShell.querySelector('.scene-page');
  if (!scenePage) return Promise.resolve();
  const idx = Number(pageShell.dataset.pageIndex);
  const gen = (Number(pageShell.dataset.mountGen) || 0) + 1;
  pageShell.dataset.mountGen = String(gen);

  if (!window.__useFetchAssets) {
    const rawSvg = Array.isArray(window.__pageSVGs) ? window.__pageSVGs[idx] : '';
    if (rawSvg) {
      __splitForeignObjectLayers(scenePage, rawSvg);
      __applyDebugOverlayToScenePage(scenePage, idx, gen, pageShell);
    }
    pageShell.dataset.mounted = 'true';
    scenePage.dataset.mounted = 'true';
    return Promise.resolve();
  }

  const promise = (async () => {
    try {
      const res = await fetch('page-' + idx + '.svg');
      if (!res.ok) return;
      const rawSvg = await res.text();
      if (Number(pageShell.dataset.mountGen) !== gen) return;
      __splitForeignObjectLayers(scenePage, rawSvg);
      pageShell.dataset.mounted = 'true';
      scenePage.dataset.mounted = 'true';
      await __applyDebugOverlayToScenePage(scenePage, idx, gen, pageShell);
    } catch (_) {
    } finally {
      if (__inflightMounts.get(pageShell) === promise) {
        __inflightMounts.delete(pageShell);
      }
    }
  })();
  __inflightMounts.set(pageShell, promise);
  return promise;
}

function __unmountBrowserPage(pageShell) {
  if (!pageShell) return;
  const sel = window.getSelection();
  if (sel && !sel.isCollapsed && sel.rangeCount > 0) {
    try {
      if (sel.getRangeAt(0).intersectsNode(pageShell)) return;
    } catch (_) {}
  }
  const nextGen = (Number(pageShell.dataset.mountGen) || 0) + 1;
  pageShell.dataset.mountGen = String(nextGen);
  __inflightMounts.delete(pageShell);
  if (pageShell.dataset.mounted !== 'true') return;
  const scenePage = pageShell.querySelector('.scene-page');
  if (scenePage) {
    scenePage.replaceChildren();
    delete scenePage.dataset.mounted;
  }
  delete pageShell.dataset.mounted;
}

(function initVirtualizedPages() {
  const shells = Array.from(document.querySelectorAll('.page-shell'));
  if (!shells.length) return;
  const initialCount = Math.min(3, shells.length);
  for (let i = 0; i < initialCount; i += 1) {
    __mountBrowserPage(shells[i]);
  }
  if (typeof IntersectionObserver === 'undefined') {
    shells.forEach(__mountBrowserPage);
    return;
  }
  const mountObserver = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      if (entry.isIntersecting) {
        __mountBrowserPage(entry.target);
      } else {
        __unmountBrowserPage(entry.target);
      }
    }
  }, { rootMargin: '150% 0px' });
  shells.forEach((s) => mountObserver.observe(s));
})();

window.__refreshDebugOverlays = function(flags, rev) {
  window.__pageHasDebug = Array.isArray(flags) ? flags : [];
  window.__debugRev = Number(rev) || 0;
  document.querySelectorAll('.page-shell[data-mounted="true"]').forEach((pageShell) => {
    const idx = Number(pageShell.dataset.pageIndex);
    const scenePage = pageShell.querySelector('.scene-page');
    if (scenePage) __applyDebugOverlayToScenePage(scenePage, idx, Number(pageShell.dataset.mountGen), pageShell);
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
    __mountBrowserPage(target);
    __programmaticScrollUntil = Date.now() + 500;
    target.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }
};

(function initPageVisibilityReporter() {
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
let __syncGeometryPromise = null;

async function __ensureSyncGeometry() {
  if (Array.isArray(window.__syncGeometry)) return window.__syncGeometry;
  if (!window.__useFetchAssets) return [];
  if (!__syncGeometryPromise) {
    __syncGeometryPromise = fetch('sync.json')
      .then((r) => (r.ok ? r.json() : []))
      .then((arr) => {
        window.__syncGeometry = Array.isArray(arr) ? arr : [];
        return window.__syncGeometry;
      })
      .catch(() => {
        window.__syncGeometry = [];
        return [];
      });
  }
  return __syncGeometryPromise;
}

function __buildSelectionModel(rawEntries) {
  const list = Array.isArray(rawEntries) ? rawEntries : [];
  const entries = list.map((e, idx) => ({
    id: String(e.id ?? ''),
    index: idx,
    text: String(e.text ?? ''),
    suffix: String(e.suffix ?? ''),
    breakAfter: Boolean(e.breakAfter),
    source: e.source ?? null,
  }));
  const byId = new Map(entries.map((e) => [e.id, e]));
  return { entries, byId };
}

function __snapGraphemeOffset(graphemes, text, offset, end) {
  offset = Math.max(0, Math.min(text.length, offset));
  if (!graphemes || offset === 0 || offset === text.length) return offset;
  for (const part of graphemes.segment(text)) {
    const next = part.index + part.segment.length;
    if (offset > part.index && offset < next) return end ? next : part.index;
  }
  return offset;
}

function __adjustedOffsetInContainer(container, node, offset) {
  const before = document.createRange();
  before.setStart(container, 0);
  before.setEnd(node, offset);
  const fragment = before.cloneContents();
  let adjusted = fragment.textContent.length;
  for (const marker of fragment.querySelectorAll('[data-missing-original], [data-source-original]')) {
    if (marker.textContent) {
      const original = marker.dataset.sourceOriginal ?? marker.dataset.missingOriginal ?? '';
      adjusted += original.length - marker.textContent.length;
    }
  }
  return adjusted;
}

function __collectSelectionSources(m, a, b) {
  if (a.index > b.index || (a.index === b.index && a.offset > b.offset)) [a, b] = [b, a];
  let startIdx = a.index;
  let endIdx = b.index;
  if (startIdx < endIdx && a.offset >= m.entries[startIdx].text.length) startIdx += 1;
  if (endIdx > startIdx && b.offset === 0) endIdx -= 1;
  if (startIdx === endIdx && a.offset >= b.offset) return [];
  const sources = [];
  const seen = new Set();
  for (let i = startIdx; i <= endIdx; i += 1) {
    const src = m.entries[i]?.source;
    if (!src || src.line == null) continue;
    const key = (src.file ?? '') + ':' + src.line + ':' + (src.charIndex ?? '');
    if (!seen.has(key)) {
      seen.add(key);
      sources.push({ file: src.file ?? null, line: src.line, charIndex: src.charIndex ?? null });
    }
  }
  return sources;
}

// Reading-order preview text selection & copy (matches web/js/preview/selection.js)
const __previewSelectionAPI = (function installPreviewSelection() {
  const root = document.querySelector('.pages');
  let model = null;
  let prefetchPromise = null;

  function prefetchModel() {
    if (model) return Promise.resolve(model);
    if (Array.isArray(window.__selectionEntries)) {
      model = __buildSelectionModel(window.__selectionEntries);
      return Promise.resolve(model);
    }
    if (!window.__useFetchAssets) {
      model = { entries: [], byId: new Map() };
      return Promise.resolve(model);
    }
    if (!prefetchPromise) {
      prefetchPromise = fetch('selection.json')
        .then((r) => (r.ok ? r.json() : []))
        .then((arr) => {
          if (!model) model = __buildSelectionModel(arr);
          return model;
        })
        .catch(() => {
          if (!model) model = { entries: [], byId: new Map() };
          return model;
        });
    }
    return prefetchPromise;
  }

  function ensureModelSync() {
    if (model) return model;
    if (Array.isArray(window.__selectionEntries)) {
      model = __buildSelectionModel(window.__selectionEntries);
      return model;
    }
    if (window.__useFetchAssets) {
      prefetchModel();
    }
    return { entries: [], byId: new Map() };
  }

  if (!root) {
    return {
      getSelectedText: () => '',
      getSelectedSources: async () => [],
    };
  }

  root.tabIndex = 0;
  // Warm selection model asynchronously once idle so copy events have it ready without blocking XHR.
  if (window.__useFetchAssets) {
    setTimeout(() => { prefetchModel(); }, 0);
  }
  document.addEventListener('selectionchange', () => {
    const sel = window.getSelection();
    if (sel && !sel.isCollapsed) prefetchModel();
  });
  const graphemes = typeof Intl !== 'undefined' && typeof Intl.Segmenter === 'function'
    ? new Intl.Segmenter(undefined, { granularity: 'grapheme' })
    : null;

  function previewSelectionText(a, b) {
    const m = ensureModelSync();
    if (!m.entries.length) return '';
    if (a.index > b.index || (a.index === b.index && a.offset > b.offset)) [a, b] = [b, a];
    const parts = [];
    for (let i = a.index; i <= b.index; i += 1) {
      const n = m.entries[i];
      const start = __snapGraphemeOffset(graphemes, n.text, i === a.index ? a.offset : 0, false);
      const end = __snapGraphemeOffset(graphemes, n.text, i === b.index ? b.offset : n.text.length, true);
      if (end > start) parts.push(n.text.slice(start, end) + (end === n.text.length ? n.suffix : ''));
      if (i < b.index && n.breakAfter) parts.push('\n');
    }
    return parts.join('');
  }

  function previewRunEndpoint(mapping, offset, end = false) {
    const m = ensureModelSync();
    let remaining = Math.max(0, offset);
    for (let i = 0; i < mapping.length; i += 1) {
      const [id, length] = mapping[i];
      if (remaining < length || (remaining === length && (end || i === mapping.length - 1))) {
        const entry = m.byId.get(id);
        return entry && { index: entry.index, offset: Math.min(remaining, length) };
      }
      remaining -= length;
    }
    return null;
  }

  function endpoint(node, offset, end = false) {
    const m = ensureModelSync();
    if (!node || !m.entries.length) return null;
    if (node === root || node === document.body || node === document.documentElement) {
      const entry = offset === 0 ? m.entries[0] : m.entries[m.entries.length - 1];
      return entry && { index: entry.index, offset: offset === 0 ? 0 : entry.text.length };
    }
    const run = (node.nodeType === 1 ? node : node.parentElement)?.closest('[data-scene-run]');
    if (run && root.contains(run)) {
      const runOffset = (node === run.firstChild && node.nodeType === 3)
        ? offset
        : __adjustedOffsetInContainer(run, node, offset);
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
    const entry = m.byId.get(element.dataset.sceneText);
    if (node.nodeType === 3 && node.parentElement !== element) {
      offset = __adjustedOffsetInContainer(element, node, offset);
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
    } else if (event.button === 0) {
      prefetchModel();
    }
  });

  document.addEventListener('keydown', (event) => {
    if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'a') {
      event.preventDefault();
      prefetchModel();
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
    async getSelectedSources() {
      const m = await prefetchModel();
      if (!m.entries.length) return [];
      const resolved = resolveSelectionEndpoints();
      if (!resolved) return [];
      return __collectSelectionSources(m, resolved.a, resolved.b);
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

function __groupSyncItemsIntoVerticalSpans(norm) {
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
  return { multiSpans, singletons };
}

function __groupSingletonsIntoHorizontalSpans(singletons) {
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

  const spans = [];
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
        spans.push(current);
        current = [curr];
      }
    }
    spans.push(current);
  }
  return spans;
}

function __boundingRectForSyncSpan(span) {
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
}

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

  const { multiSpans, singletons } = __groupSyncItemsIntoVerticalSpans(norm);
  const allSpans = [...multiSpans, ...__groupSingletonsIntoHorizontalSpans(singletons)];
  const rects = allSpans.map(__boundingRectForSyncSpan);

  rects.sort((a, b) => {
    const aCenterX = a.left + a.width / 2;
    const bCenterX = b.left + b.width / 2;
    if (Math.abs(aCenterX - bCenterX) > 4) return bCenterX - aCenterX;
    return a.top - b.top;
  });
  return rects;
}

window.__highlightPreviewTargets = async function(targets, activeFile, showOverlay) {
  window.__clearPreviewHighlights();
  const geometry = await __ensureSyncGeometry();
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
    if (!pageShell) continue;
    await __mountBrowserPage(pageShell);
    const scenePage = pageShell.querySelector('.scene-page');
    if (!scenePage) continue;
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

function __pageGeometryMetrics(shell) {
  const scenePage = shell.querySelector('.scene-page');
  if (!scenePage) return null;
  const rect = scenePage.getBoundingClientRect();
  const baseW = Number(shell.dataset.baseWidth) || 646;
  const scale = rect.width / baseW;
  if (!(scale > 0)) return null;
  return { pageIdx: Number(shell.dataset.pageIndex), rect, scale };
}

async function __resolveSourcesFromSelection() {
  const modelSources = await __previewSelectionAPI.getSelectedSources();
  if (modelSources.length) return modelSources;
  const sel = window.getSelection();
  if (!sel || sel.isCollapsed || sel.rangeCount === 0) return [];
  const range = sel.getRangeAt(0);
  const rects = Array.from(range.getClientRects()).filter((r) => r.width > 0.5 && r.height > 0.5);
  if (!rects.length) return [];

  const geometry = await __ensureSyncGeometry();
  const found = [];
  const seen = new Set();
  for (const shell of document.querySelectorAll('.page-shell')) {
    const metrics = __pageGeometryMetrics(shell);
    if (!metrics) continue;
    const { pageIdx, rect: pageRect, scale } = metrics;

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

async function __resolveSourcesAtPoint(clientX, clientY) {
  const geometry = await __ensureSyncGeometry();
  for (const shell of document.querySelectorAll('.page-shell')) {
    const metrics = __pageGeometryMetrics(shell);
    if (!metrics) continue;
    const { pageIdx, rect, scale } = metrics;
    if (clientX < rect.left || clientX > rect.right || clientY < rect.top || clientY > rect.bottom) continue;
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

window.__triggerGoToSourceFromContextMenu = async function() {
  let sources = await __resolveSourcesFromSelection();
  if (!sources.length && window.__lastContextClientPoint) {
    sources = await __resolveSourcesAtPoint(window.__lastContextClientPoint.x, window.__lastContextClientPoint.y);
  }
  if (sources.length) {
    window.getSelection()?.removeAllRanges();
    __postGoToSource(sources);
  }
};

document.addEventListener('dblclick', async (e) => {
  let sources = await __resolveSourcesFromSelection();
  if (!sources.length) {
    sources = await __resolveSourcesAtPoint(e.clientX, e.clientY);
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

(function initScrollGlass() {
  const glass = document.querySelector('.preview-scroll-glass');
  if (!glass) return;
  let rafScheduled = false;
  function updateScrollGlass() {
    rafScheduled = false;
    const progress = Math.max(0, Math.min(1, window.scrollY / 24));
    glass.style.opacity = String(progress);
  }
  window.__updateScrollGlass = updateScrollGlass;
  window.addEventListener('scroll', () => {
    if (!rafScheduled) {
      rafScheduled = true;
      requestAnimationFrame(updateScrollGlass);
    }
  }, { passive: true });
  updateScrollGlass();
})();
