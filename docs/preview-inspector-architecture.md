# Preview Inspector Architecture & macOS 26 Toolbar Mechanics

This document explains why the Preview pane (`PreviewViewController`) was switched from a regular `NSSplitViewItem` to an Inspector (`NSSplitViewItem(inspectorWithViewController:)`), the exact AppKit mechanics behind the two bugs that motivated the switch (**misaligned divider** and **scroll pocket desync**), the visual trade-offs introduced by Inspector on macOS 26, and how scrolling under `preview-titlebar` + `preview-accessory` is implemented.

---

## 1. Window Chrome Layout

Woodblock uses a three-pane `NSSplitViewController` ([MainSplitViewController.swift](../ChineseBookLayoutEditor/Window/MainSplitViewController.swift)) with two toolbar styles in [DocumentWindowController.swift](../ChineseBookLayoutEditor/Window/DocumentWindowController.swift):

- **Unified (`.unified`):** `editor-tabbar` sits inside `editor-accessory` (above `editor-toolsbar`); `editor-titlebar` holds document title + standard toolbar buttons.
- **Compact (`.unifiedCompact`):** `editor-tabbar` (`ToolbarItemID.editorTabs`) and its `+` / menu controls (`ToolbarItemID.tabActions`) are merged directly into `editor-titlebar`, flanked by two tracking separators:

```text
| sidebar-titlebar | [.sidebarTrackingSeparator] | editorTabs | tabActions | [preview separator] | Render | Export | Toggle |
```

---

## 2. Baseline at `d2b8434` & the Mechanism Behind the Two Bugs

At `d2b8434` (immediately before the Inspector commits), `previewItem` is a regular content pane (`NSSplitViewItem(viewController: previewViewController)`) paired with a manual `NSTrackingSeparatorToolbarItem(identifier: "previewTrackingSeparator", splitView: splitView, dividerIndex: 1)`.

Hosting a variable-width custom view (`editor-tabbar`) inside `editor-titlebar` in `.unifiedCompact` mode exposed two AppKit bugs on macOS 26:

### Bug 1: Misaligned Toolbar Divider & Trailing `Show / Toggle Preview` Overflow (`>>`)

1. **How AppKit tracks dividers and budgets toolbar sections:**
   - AppKit's `NSToolbar` treats `.sidebarTrackingSeparator` and `.inspectorTrackingSeparator` as first-class section boundaries backed by `NSSplitViewController`'s `.sidebar` and `.inspector` roles. `NSTitlebarContainerView` aligns the separator directly to the split divider and allocates a protected trailing toolbar section for the inspector.
   - A manual `NSTrackingSeparatorToolbarItem(dividerIndex: 1)` on a regular content pane does **not** carry the `.inspector` role. AppKit budgets the middle and trailing toolbar items together in a single content toolbar region rather than an isolated trailing section.
2. **Why the divider drifts and `Show / Toggle Preview` gets pushed into `>>`:**
   - Because `editor-tabbar` dynamically updates `editorTabsWidthConstraint` inside `editor-titlebar`, the manual tracking separator competes with `editorTabs` + `tabActions` + `Render` + `Export` for horizontal toolbar space.
   - This causes the toolbar divider to misalign relative to the **Editor | Preview** split divider (especially during resize or Preview collapse/expand), logs Auto Layout warnings, and crowds the rightmost `Show / Toggle Preview` button into the overflow chevron (`>>`).

### Bug 2: Scroll Pocket (`NSScrollPocket`) Desync — Direct Consequence of Bug 1

Live macOS 26 AppKit hierarchy inspection (`1280 pt` window, `editor = [268..774]`, `W_ed = 506 pt`, `div1 = 774.0`) revealed that Bug 1 and Bug 2 share a **single root cause**:

1. **Exact horizontal overhead inside `editor-titlebar`:**
   - Left margin after `sidebar` divider (`268..272`): `4.0 pt`
   - `editorTabs` viewer wrapper overhead (`272..276`): `4.0 pt`
   - `tabActions` macOS 26 Liquid Glass `NSToolbarItemViewer`: `40.0 pt`
   - `previewTrackingSeparator` left half (`770..774` of a `9.0 pt` viewer): `4.0 pt`
   - **Total floor = `52.0 pt`** → maximum aligned width is `W_tabs,max = W_ed - 52.0 pt`.
2. **Causal chain when `W_tabs > W_ed - 52.0 pt`:**
   - **When aligned (`Δ = 0.0 pt`):** `NSTitlebarBackgroundView` spawns **zero** fallback pockets—each pane's scroll view owns its single clean `NSScrollPocket`, even across a full Preview collapse → uncollapse cycle.
   - **The instant `editorTabs` pushes the manual separator rightward (`Δ > 0`, e.g., `sep = [802..803]` vs `div1 = 774.0`):** AppKit breaks the titlebar-section binding and **spawns duplicate fallback `NSScrollPocket`s directly inside both `NSTitlebarBackgroundView`s** (`owner=NSTitlebarBackgroundView`) on top of the panes' own `NSScrollPocket`s.
   - In `d2b8434`, `computeCompactTabsWidth()` subtracts only `56 pt` (`28 + 28`, leaving `4 pt` slack) and `leadingToolbarChromeMaxX()` underestimates the `44 pt` `toggleSidebar` glass viewer by `~10 pt` when Sidebar is collapsed—making `Δ > 0` easy to trigger.

---

## 3. Why `.inspectorTrackingSeparator` Required the Switch to Inspector

Apple's system `NSToolbarItem.Identifier.inspectorTrackingSeparator` resolves both the misaligned divider / trailing `Show / Toggle Preview` overflow and the split-section coordination—**but AppKit strictly requires the trailing `NSSplitViewItem` to have `.behavior == .inspector`** (`NSSplitViewItem(inspectorWithViewController:)`). Pairing `.inspectorTrackingSeparator` with a regular `NSSplitViewItem(viewController:)` is unsupported by AppKit.

---

## 4. Inspector Trade-Offs on macOS 26 & How Scroll-Under Was Restored

Switching `previewItem` to `NSSplitViewItem(inspectorWithViewController:)` introduced two macOS 26 Liquid Glass side effects:

```mermaid
flowchart TD
    W["_NSSplitViewItemViewWrapper (previewItem)"] --> G["NSGlassEffectView (full height 0..H)"]
    G --> CH["_ContentHolderView"]
    CH --> P["PreviewViewController.view (safeAreaInsets.top = 94pt / 68pt)"]
    CH --> A["_NSSplitViewItemAccessoryViewWrapper (preview-accessory, 28pt)"]
    P --> WV["ZoomablePreviewWebView (WKWebView, full height 0..H)"]
    WV --> F["WKFlippedView (out-of-process CALayerHost)"]
    WV --> SP["NSScrollPocket (top 94pt if obscuredContentInsets=94; top 66pt if 0)"]
```

1. **Forced `NSGlassEffectView` chrome:**
   - AppKit always wraps `.inspector` items in `NSGlassEffectView`; there is no public API to remove it while keeping `.inspector` behavior.
   - Opaque `.textBackgroundColor` layers on Preview clashed with Inspector glass, so on macOS 26+ Preview's container, `PreviewPlaceholderView`, and `ZoomablePreviewWebView.underPageBackgroundColor` were made transparent (`.clear`) so white book pages float natively on Inspector glass.
2. **`WKWebView` scrolling under `preview-titlebar` + `preview-accessory`:**
   - Setting `webView.obscuredContentInsets.top = view.safeAreaInsets.top` (`94pt` in `.unified`, `68pt` in `.unifiedCompact`) caused WebKit to expand its internal `NSScrollPocket` across **both** `preview-accessory` and `preview-titlebar`, masking scrolled pages out before they passed visibly behind the bars.
   - An AppKit `NSVisualEffectView` placed above `WKWebView` inside Inspector's `NSGlassEffectView` also cannot blur `WKWebView`'s out-of-process `CALayerHost`.
   - **Solution:** Keep `webView.obscuredContentInsets = NSEdgeInsetsZero` on macOS 26+, drive resting top clearance and `scroll-margin-top` via CSS `--preview-top-inset`, and render a fixed in-WebView `.preview-scroll-glass` overlay (`-webkit-backdrop-filter: blur(22px) saturate(180%)`, adaptive Light/Dark tint, crisp `1px` hairline bottom border, exact `height: var(--preview-top-inset)`) that stays invisible at `scrollY == 0` and fades in smoothly over `scrollY = 0..24px`.

---

## 5. Commit Timeline on `main`

The three Preview Inspector commits sit at the top of `main` above `d2b8434` (oldest → newest):

1. **`5f4a3eb` — Use inspector split item for Preview and fix tab bar layout warning**
   - Switched `previewItem` to `NSSplitViewItem(inspectorWithViewController:)` + `allowsFullHeightLayout = true` and `.inspectorTrackingSeparator` to fix the misaligned divider and trailing `Show / Toggle Preview` overflow.
2. **`843c113` — Use native Inspector glass for Preview and fix compact tab bar divider drag**
   - Made Preview transparent on macOS 26+ so white pages float natively on Inspector's `NSGlassEffectView`, and kept `editorTabsWidthConstraint` flexible (`.defaultHigh`, non-animated) so divider tracking stays aligned with `.inspectorTrackingSeparator`.
3. **`3189dd9` (`tag: v0.1.2`) — Enable Preview inspector scroll-under-toolbar with in-WebView frosted glass overlay**
   - Zeroed `WKWebView.obscuredContentInsets`, restored CSS `--preview-top-inset`, and added `.preview-scroll-glass` (`-webkit-backdrop-filter`) for crisp frosted scroll-under behind `preview-titlebar` + `preview-accessory`.

---

## 6. Why We Stayed on Inspector (Empirical Experiment Summary)

We tested reverting Preview to a regular content pane (`NSSplitViewItem(viewController:)` + manual `NSTrackingSeparatorToolbarItem(dividerIndex: 1)`) with exact `NSToolbarItemViewer` width measurement (`W_tabs <= W_ed - actualOverhead`, `.defaultHigh` non-animated width constraint, `.high` visibility priority on `Toggle Preview`). Even with static `Δ = 0.0 pt` alignment and `0` fallback pockets in steady state, three macOS 26 AppKit limitations remained:

1. **Animated Sidebar toggle (`sidebarItem.animator().isCollapsed.toggle()`) flashes `NSScrollPocket`:** Because `collapseBehavior = .preferResizingSiblingsWithFixedSplitView` shifts `div1` (`774 ↔ 640`) across every animation frame, any sub-frame lag between AppKit's animation curve and `updateCompactTabsWidth()` briefly detaches the manual separator and flashes duplicate fallback `NSScrollPocket`s unless Sidebar animation is disabled altogether.
2. **Collapsed Preview produces two titlebar backgrounds:** When Preview collapses, the manual `previewTrackingSeparator` still splits `NSTitlebarBackgroundView` between Editor and the trailing Preview buttons (`Render`, `Export`, `Toggle Preview`), leaving two distinct titlebar backgrounds and a ~`4 pt` razor margin before overflowing `Render`/`Export` into `>>`.
3. **Zero native margin of safety:** Any `+1 pt` underestimate in `computeCompactTabsWidth()` immediately shifts the manual divider rightward and spawns duplicate `NSScrollPocket`s—whereas `.inspectorTrackingSeparator` enforces a hard `NSTitlebarContainerBlockingView` boundary natively.

For these reasons, `main` keeps Preview as `NSSplitViewItem(inspectorWithViewController:)` + `.inspectorTrackingSeparator` + the in-WebView `.preview-scroll-glass` overlay.
