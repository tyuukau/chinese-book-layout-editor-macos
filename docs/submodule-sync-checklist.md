# Submodule Feature Sync Checklist

When `chinese-book-layout-editor` (the pinned Git submodule) receives a new feature, use this runbook to keep `chinese-book-layout-editor-macos` cleanly in sync.

## Standard Sync Workflow

```bash
# 1. Update the submodule pointer to latest main
git submodule update --remote chinese-book-layout-editor

# 2. Rebuild C++ render-worker, bundle woodblock-engine.js, regenerate
#    CtexLanguageMetadata.generated.swift, and run all macOS unit tests
./scripts/build.sh --test

# 3. Commit the submodule pointer and generated outputs together
git add chinese-book-layout-editor \
        ChineseBookLayoutEditor/Resources/woodblock-engine.js \
        ChineseBookLayoutEditor/Syntax/CtexLanguageMetadata.generated.swift
git commit -m "chore(submodule): sync chinese-book-layout-editor to $(git -C chinese-book-layout-editor rev-parse --short HEAD)"
```

> **Note:** `scripts/build.sh` defaults to the pinned submodule (`./chinese-book-layout-editor`) to match GitHub Actions (`release.yml`). To test against an unpushed sibling checkout during local development, pass `ENGINE_ROOT=../chinese-book-layout-editor ./scripts/build.sh ...`.

---

## What Auto-Syncs Automatically

Running `./scripts/build.sh` (without `--skip-cpp` / `--skip-js`) automatically updates:
- **Engine runtime (`woodblock-engine.js` + `render-worker`):** CTEX parsing, layout, pagination, PDF/SVG rendering, diagnostics, autocomplete, hover documentation, source-sync, preview text selection, debug overlay, and glyph coverage.
- **Generated Swift metadata (`CtexLanguageMetadata.generated.swift`):**
  - `CtexSyntax.swift` (`.keywords`, ref-taking `.variables`, named color `.values`)
  - `CtexHoverPopoverController.swift` (`structuralKeywordTokens`)
  - `CtexOutlineAndMetrics.swift` (`nonBodyDirectiveCommands`)
  - `GlyphInspector.swift` (`nonTextCommands`)
  - `CodeFolding.swift` (`headingLevels`)
  - `FishtailSetupPickerPopoverView.swift` (`fishtailShapes`, `fishtailCutouts`, `defaultTopCircleRadius`/`Height`)

`SubmoduleSyncAuditTests` automatically verifies metadata freshness against `commands.json`, fishtail rendering parity, toolbar snippet validity, and annotation picker mark validity on every `./scripts/build.sh --test`.

---

## Remaining Manual Touchpoints

Check these only when the submodule change introduces one of the following:

1. **New native macOS UI / Popovers / Toolbar snippets**
   - New visual setup designers (like Font Setup or Fishtail Setup) require native SwiftUI/AppKit views + `WoodblockJSEngine.swift` wrappers.
   - New toolbar snippets live in `ChineseBookLayoutEditor/Editor/EditorToolsBarView.swift`.
   - New annotation marks (`\m[...]`) require adding their icon and ID to `ChineseBookLayoutEditor/Editor/AnnotationPickerPopoverView.swift`.
2. **New top-level `pageModel` / `segment` fields (inside submodule)**
   - If a feature adds a new visual layer to `pageModel` (similar to `meipiItems` / `sidenoteItems`), ensure `hashVisualLayoutItem()` and `extractPageSyncSignature()` in `chinese-book-layout-editor/scripts/woodblock-engine-entry.js` hash it so incremental PDF preview caching does not serve stale pages.
3. **New default bundled fonts or C++ library dependencies (rare)**
   - New fallback fonts in `assets/fonts/` → add to the copy loop in `scripts/build.sh` (`bundle_standalone_assets`).
   - New Homebrew C++ dependencies → add to `brew install` in `.github/workflows/release.yml`.
   - New C++ `render-worker` JSON IPC fields → update `ChineseBookLayoutEditor/Preview/NativeRenderWorkerClient.swift`.
4. **New Web/Node globals used by JS engine (rare)**
   - `JavaScriptCore` shims live in `WoodblockJSEngine.swift` (`minimalURLShim`) and `woodblock-engine-entry.js` (`TextEncoder`, `structuredClone`). Any missing global fails immediately in `./scripts/build.sh --test`.
