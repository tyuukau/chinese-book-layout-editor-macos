# chinese-book-layout-editor-macos (Woodblock)

macOS app for `chinese-book-layout-editor`, reusing the `.ctex` layout engine and assets via the `chinese-book-layout-editor` submodule.

## Requirements

- **macOS 15.0** or later
- **Apple Silicon (`arm64`)** Mac

## Installing a Standalone Release (Ad-Hoc Signed)

Prebuilt `Woodblock-<version>-arm64.dmg` releases are standalone (all C/C++ rendering libraries, `render-worker`, `woodblock-engine.js`, and fallback fonts are bundled inside `Woodblock.app`) and ad-hoc signed.

On first launch after downloading from GitHub Releases, macOS Gatekeeper may display a warning because the app is not Apple notarized. To open it:

1. Drag `Woodblock.app` to `/Applications`.
2. Either open **System Settings → Privacy & Security** and click **Open Anyway**, **or** clear the quarantine flag once in Terminal:
   ```bash
   xattr -cr /Applications/Woodblock.app
   ```

## Submodule Setup

```bash
git clone --recurse-submodules https://github.com/tyuukau/chinese-book-layout-editor-macos.git
```

To update the submodule to the latest tracked branch (`feat/annotations-enhancements`):

```bash
git submodule update --remote --merge
```

## Building from Source

```bash
# Run unit tests
./scripts/build.sh --test --skip-js

# Build standalone Release app (build/Woodblock.app) and DMG (build/Woodblock-<version>-arm64.dmg)
./scripts/build.sh --release --dmg --skip-js
```

For macOS 15.0+ distribution, `.github/workflows/release.yml` builds `render-worker` and vendors Homebrew bottles on a `macos-15` runner (`minos 15.0`), then packages the standalone `Woodblock-<version>-arm64.dmg` on `v*` tags or manual `workflow_dispatch`.
