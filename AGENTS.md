# Agent Rules

## 1. Build & Verification
- Always run `./scripts/build.sh --test` (or `--skip-cpp --skip-js` for Swift-only edits) after editing app code, and only report tests or builds as passing if run after the final edit with zero failures.

## 2. macOS App Icon Refresh
- After updating `AppIcon.icon`, refresh macOS's icon cache with `/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f <path-to-.app>` (and `killall Dock` if the Dock still shows the old cached icon).
