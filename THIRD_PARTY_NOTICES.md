# Third-Party Notices

This project incorporates and adapts code, color themes, and dynamically linked open-source libraries from the following projects:

## CotEditor

- **Website**: https://coteditor.com
- **Repository**: https://github.com/coteditor/CotEditor
- **Copyright**: © 2004–2007 nakamuxu, © 2014–2026 1024jp
- **License**: Apache License, Version 2.0

### Components Used / Adapted
- Bundled color theme palettes in `ChineseBookLayoutEditor/Resources/Themes/*.theme` (adapted from CotEditor's built-in themes, retaining original author `"1024jp"` and `"Apache-2.0"` metadata).
- Adapted AppKit/SwiftUI editor and appearance patterns (`LayoutManager`, `LineNumberView`, `EditorTextView`, `AntialiasingText`, `ThemeView`, and `ThemeManager`).
- Adapted Find & Replace engine, regex syntax highlighter, and floating Find panel (`TextFind`, `FindProgress`, `TextFinder`, `TextFinderSettings`, `RegexHighlighting`, `FindPanelController`, `FindPanelContentViewController`, `FindPanelFieldView`, `FindPanelResultView`, `FindPanelButtonView`, `FindSettingsView`, `RegularExpressionReferenceView`, and `FindProgressView`).

### Apache License, Version 2.0 Notice
Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at:

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.

---

## Bundled Native Rendering Libraries

Standalone builds of Woodblock bundle `Contents/Helpers/render-worker` together with its dynamically linked C/C++ runtime libraries in `Contents/Frameworks/` (and header-only `nlohmann/json`).

> **LGPL Notice:** All LGPL-licensed libraries listed below are dynamically linked as separate `.dylib` files in `Contents/Frameworks/` so users can inspect or replace them in accordance with the LGPL.

### LGPL / Dual-Licensed Libraries

| Library | Bundled Dylib(s) | License | Website |
|---|---|---|---|
| **Cairo** | `libcairo.2.dylib`, `libcairo-gobject.2.dylib` | LGPL-2.1-only OR MPL-1.1 | https://cairographics.org/ |
| **librsvg** | `librsvg-2.2.dylib` | LGPL-2.1-or-later | https://wiki.gnome.org/Projects/LibRsvg |
| **Pango** | `libpango-1.0.0.dylib`, `libpangocairo-1.0.0.dylib`, `libpangoft2-1.0.0.dylib` | LGPL-2.0-or-later | https://www.gtk.org/docs/architecture/pango |
| **GLib** | `libglib-2.0.0.dylib`, `libgobject-2.0.0.dylib`, `libgio-2.0.0.dylib`, `libgmodule-2.0.0.dylib` | LGPL-2.1-or-later | https://docs.gtk.org/glib/ |
| **gdk-pixbuf** | `libgdk_pixbuf-2.0.0.dylib` | LGPL-2.1-or-later | https://gtk.org |
| **GNU FriBidi** | `libfribidi.0.dylib` | LGPL-2.1-or-later | https://github.com/fribidi/fribidi |
| **GNU gettext (libintl)** | `libintl.8.dylib` | LGPL-2.1-or-later | https://www.gnu.org/software/gettext/ |
| **libdatrie** | `libdatrie.1.dylib` | LGPL-2.1-or-later | https://github.com/tlwg/libdatrie |
| **libthai** | `libthai.0.dylib` | LGPL-2.1-or-later | https://linux.thai.net/projects/libthai |
| **Graphite2** | `libgraphite2.3.dylib` | MIT OR MPL-2.0 OR LGPL-2.1-or-later | https://graphite.sil.org/ |

### Apache-2.0 Libraries

| Library | Bundled Dylib(s) | License | Website |
|---|---|---|---|
| **QPDF** | `libqpdf.30.dylib` | Apache-2.0 | https://qpdf.sourceforge.io/ |
| **OpenSSL 3** | `libcrypto.3.dylib` | Apache-2.0 | https://openssl-library.org |

### MIT / BSD / Permissive Libraries

| Library | Bundled Dylib(s) | License | Website |
|---|---|---|---|
| **HarfBuzz** | `libharfbuzz.0.dylib` | MIT | https://github.com/harfbuzz/harfbuzz |
| **FreeType** | `libfreetype.6.dylib` | FTL (FreeType License) | https://www.freetype.org/ |
| **libpng** | `libpng16.16.dylib` | libpng-2.0 | https://www.libpng.org/pub/png/libpng.html |
| **libjpeg-turbo** | `libjpeg.8.dylib` | IJG AND Zlib AND BSD-3-Clause | https://www.libjpeg-turbo.org/ |
| **Brotli** | `libbrotlicommon.1.dylib`, `libbrotlidec.1.dylib` | MIT | https://github.com/google/brotli |
| **Fontconfig** | `libfontconfig.1.dylib` | HPND-sell-variant AND MIT AND Unicode-3.0 | https://wiki.freedesktop.org/www/Software/fontconfig/ |
| **PCRE2** | `libpcre2-8.0.dylib` | BSD-3-Clause | https://www.pcre.org/ |
| **Pixman** | `libpixman-1.0.dylib` | MIT | https://cairographics.org/ |
| **libX11 / XCB** | `libX11.6.dylib`, `libXau.6.dylib`, `libXdmcp.6.dylib`, `libXext.6.dylib`, `libXrender.1.dylib`, `libxcb.1.dylib`, `libxcb-render.0.dylib`, `libxcb-shm.0.dylib` | MIT | https://www.x.org/ |
| **nlohmann/json** | Header-only (compiled into `render-worker`) | MIT | https://json.nlohmann.me/ |
