# Agent Rules

## 1. Build & Verification
- Always run `./scripts/build.sh --test` (or `--skip-cpp --skip-js` for Swift-only edits) after editing app code, and only report tests or builds as passing if run after the final edit with zero failures.

## 2. macOS App Icon Refresh
- After updating `AppIcon.icon`, refresh macOS's icon cache with `/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f <path-to-.app>` (and `killall Dock` if the Dock still shows the old cached icon).

## 3. Branching, Worktrees & Parallel Agents
When asked to work on a new branch (or when other agents may be working concurrently):
- **Use an isolated worktree branched from `main`:** Do not switch branches in the primary `main` checkout. Create a sibling worktree instead:
  `git worktree add ../chinese-book-layout-editor-macos-<slug> -b <branch-name> main`
- **Keep JS builds isolated to the worktree:** If rebuilding `woodblock-engine.js` while in a worktree, pass `--outfile=<worktree>/ChineseBookLayoutEditor/Resources/woodblock-engine.js` to `esbuild` (rather than `npm run build:woodblock-engine`, which writes directly into the primary `main` checkout).
- **Rebase onto `main` before merging:** Once implementation and tests pass in the worktree, run `git rebase main` inside the worktree to incorporate any commits landed by other agents, resolve conflicts there, and re-run `./scripts/build.sh --test` (with `--skip-cpp --skip-js` if JS was already bundled into the worktree).
- **Squash-merge cleanly into `main`:** Verify `git status` in the `main` checkout is completely clean (if another agent has uncommitted/staged changes on `main`, wait or ask the user instead of touching them). Then run `git merge --squash <branch-name>` and `git commit` on `main`.
- **Re-verify & clean up:** Run `./scripts/build.sh --test` (or `--skip-cpp --skip-js` for Swift-only changes) on `main` after the squash-merge, then remove the worktree (`git worktree remove <worktree-path>`) and delete the merged branch (`git branch -D <branch-name>`).

## 4. UI Chrome Short Names
Use these short names when referring to window chrome across the three split panes:

- **Sidebar** (`SidebarViewController`, `sidebarItem`):
  - `sidebar-titlebar`: Window titlebar section over the sidebar (left of `.sidebarTrackingSeparator`).
  - `sidebar-tabbar`: Segmented control switching Files / Search / Problems / Inspector.
  - `sidebar-files` / `sidebar-outline`: Files and Outline `.sourceList` panes (`ProjectFilesOutlineViewController`, `DocumentOutlineViewController`).
- **Editor** (`TextEditorViewController`, `textItem`):
  - `editor-titlebar`: Window titlebar section over the editor (between `.sidebarTrackingSeparator` and `previewTrackingSeparator`; holds title/actions in `.unified`, or merged `editorTabs` + `tabActions` in `.unifiedCompact`).
  - `editor-accessory`: Top-aligned `NSSplitViewItemAccessoryViewController` below `editor-titlebar`, composed of:
    - `editor-tabbar`: `EditorTabBarView` (28pt; shown here in `.unified`, merged into `editor-titlebar` in `.unifiedCompact`).
    - `editor-toolsbar`: `EditorToolsBarView` (28pt formatting/snippet bar).
  - `editor-statusbar`: Bottom `StatusBarView` (24pt).
- **Preview** (`PreviewViewController`, `previewItem`):
  - `preview-titlebar`: Window titlebar section over the preview (right of `previewTrackingSeparator`; Render, Export, Toggle Preview).
  - `preview-accessory`: Top-aligned `NSSplitViewItemAccessoryViewController` below `preview-titlebar`, hosting `PreviewToolbarView` (28pt page nav, zoom, Fit, debug).
