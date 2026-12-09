#!/usr/bin/env bash
set -euo pipefail

# Unified 3-piece build & standalone packaging script for Woodblock (macOS):
#   1. Compile C++ native PDF/SVG worker (server/native/build/render-worker)
#   2. Compile JS layout/scene engine bundle (Resources/woodblock-engine.js)
#   3. Compile Swift macOS app, bundle default fonts + render-worker + all
#      non-system dylibs (rewritten to @executable_path/@loader_path), ad-hoc
#      sign, and export a standalone build/Woodblock.app (for --release).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENGINE_ROOT="$(cd "${APP_ROOT}/../chinese-book-layout-editor" && pwd)"

CONFIGURATION="Debug"
ACTION="build"
SCHEME="ChineseBookLayoutEditor"
SKIP_CPP=0
SKIP_JS=0

for arg in "$@"; do
  case "$arg" in
    --release) CONFIGURATION="Release" ;;
    --debug) CONFIGURATION="Debug" ;;
    --test)
      ACTION="test"
      SCHEME="ChineseBookLayoutEditorTests"
      CONFIGURATION="Debug"
      ;;
    --skip-cpp) SKIP_CPP=1 ;;
    --skip-js) SKIP_JS=1 ;;
    -h|--help)
      echo "Usage: $0 [--debug|--release] [--test] [--skip-cpp] [--skip-js]"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

# Piece 1: Compile C++ render-worker
if [[ "$SKIP_CPP" -eq 0 ]]; then
  echo "==> [1/3] Compiling C++ render-worker..."
  make -C "${ENGINE_ROOT}/server/native"
fi

# Piece 2: Compile JS woodblock-engine.js
if [[ "$SKIP_JS" -eq 0 ]]; then
  echo "==> [2/3] Bundling JS woodblock-engine.js..."
  npm --prefix "${ENGINE_ROOT}" run build:woodblock-engine
fi

# Piece 3: Compile Swift app (or run tests)
echo "==> [3/3] Running xcodebuild ${ACTION} (${SCHEME}, ${CONFIGURATION})..."
xcodebuild \
  -project "${APP_ROOT}/ChineseBookLayoutEditor.xcodeproj" \
  -scheme "${SCHEME}" \
  -configuration "${CONFIGURATION}" \
  -derivedDataPath "${APP_ROOT}/DerivedData" \
  "${ACTION}"

# Package helper binary, dylibs, and default fonts into the built .app
bundle_standalone_assets() {
  local app_bundle="$1"
  local worker_src="${ENGINE_ROOT}/server/native/build/render-worker"
  local fonts_src="${ENGINE_ROOT}/assets/fonts"
  local helpers_dir="${app_bundle}/Contents/Helpers"
  local frameworks_dir="${app_bundle}/Contents/Frameworks"
  local fonts_dst="${app_bundle}/Contents/Resources/fonts"

  # 1. Bundle default fallback fonts (ouyang.ttf, fangsong.ttf)
  mkdir -p "${fonts_dst}"
  for font_file in ouyang.ttf fangsong.ttf; do
    if [[ -f "${fonts_src}/${font_file}" ]]; then
      cp -f "${fonts_src}/${font_file}" "${fonts_dst}/${font_file}"
    fi
  done

  # 2. Bundle render-worker and recursively vendor all non-system dylibs
  if [[ -x "${worker_src}" ]]; then
    mkdir -p "${helpers_dir}" "${frameworks_dir}"
    local worker_dst="${helpers_dir}/render-worker"
    cp -f "${worker_src}" "${worker_dst}"
    chmod 755 "${worker_dst}"

    # Recursively copy all non-system dylibs referenced by render-worker and its dependencies
    local queue=("${worker_dst}")
    local idx=0
    while [[ $idx -lt ${#queue[@]} ]]; do
      local target="${queue[$idx]}"
      idx=$((idx + 1))

      while IFS= read -r dep; do
        [[ -z "$dep" ]] && continue
        # Skip macOS system libraries and already-relocated paths
        case "$dep" in
          /usr/lib/*|/System/Library/*|@executable_path/*|@loader_path/*) continue ;;
        esac

        local resolved_dep="$dep"
        if [[ "$dep" == @rpath/* ]]; then
          local base="${dep#@rpath/}"
          if [[ -f "/opt/homebrew/lib/${base}" ]]; then
            resolved_dep="/opt/homebrew/lib/${base}"
          else
            continue
          fi
        fi

        [[ ! -f "${resolved_dep}" ]] && continue

        local dep_name
        dep_name="$(basename "${resolved_dep}")"
        local dep_dst="${frameworks_dir}/${dep_name}"

        if [[ ! -f "${dep_dst}" ]]; then
          cp -fL "${resolved_dep}" "${dep_dst}"
          chmod 755 "${dep_dst}"
          install_name_tool -id "@loader_path/${dep_name}" "${dep_dst}" 2>/dev/null || true
          queue+=("${dep_dst}")
        fi

        if [[ "${target}" == "${worker_dst}" ]]; then
          install_name_tool -change "${dep}" "@executable_path/../Frameworks/${dep_name}" "${target}" 2>/dev/null || true
        else
          install_name_tool -change "${dep}" "@loader_path/${dep_name}" "${target}" 2>/dev/null || true
        fi
      done < <(otool -L "${target}" | tail -n +2 | awk '{print $1}')
    done

    # Ad-hoc sign vendored dylibs and render-worker
    for dylib in "${frameworks_dir}"/*.dylib; do
      [[ -f "${dylib}" ]] || continue
      codesign --force --sign - "${dylib}" 2>/dev/null
    done
    codesign --force --sign - "${worker_dst}" 2>/dev/null
  fi

  # Re-sign the app bundle after adding helpers/frameworks/fonts
  codesign --force --deep --sign - "${app_bundle}" 2>/dev/null
}

BUILT_APP="${APP_ROOT}/DerivedData/Build/Products/${CONFIGURATION}/ChineseBookLayoutEditor.app"
if [[ -d "${BUILT_APP}" ]]; then
  echo "==> Packaging standalone assets (fonts, render-worker, vendored dylibs)..."
  bundle_standalone_assets "${BUILT_APP}"

  if [[ "${CONFIGURATION}" == "Release" && "${ACTION}" == "build" ]]; then
    OUT_DIR="${APP_ROOT}/build"
    OUT_APP="${OUT_DIR}/Woodblock.app"
    mkdir -p "${OUT_DIR}"
    rm -rf "${OUT_APP}"
    cp -R "${BUILT_APP}" "${OUT_APP}"
    echo "==> Standalone app ready: ${OUT_APP}"
  fi
fi

echo "==> Done."
