#!/usr/bin/env bash
set -euo pipefail

# Unified 3-piece build & standalone packaging script for Woodblock (macOS):
#   1. Compile C++ native PDF/SVG worker (server/native/build/render-worker)
#   2. Compile JS layout/scene engine bundle (Resources/woodblock-engine.js)
#   3. Compile Swift macOS app, bundle default fonts + THIRD_PARTY_NOTICES.md +
#      render-worker + all non-system dylibs (rewritten to @executable_path/@loader_path),
#      ad-hoc sign, verify, and export build/Woodblock.app (and optional arm64 DMG).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [[ -z "${ENGINE_ROOT:-}" ]]; then
  if [[ -d "${APP_ROOT}/chinese-book-layout-editor" ]]; then
    ENGINE_ROOT="$(cd "${APP_ROOT}/chinese-book-layout-editor" && pwd)"
  elif [[ -d "${APP_ROOT}/../chinese-book-layout-editor" ]]; then
    ENGINE_ROOT="$(cd "${APP_ROOT}/../chinese-book-layout-editor" && pwd)"
  else
    echo "Error: Could not locate chinese-book-layout-editor (checked submodule and sibling)." >&2
    exit 1
  fi
fi

ENGINE_SHA="$(git -C "${ENGINE_ROOT}" rev-parse --short HEAD 2>/dev/null || echo unknown)"
echo "==> Engine root: ${ENGINE_ROOT} (${ENGINE_SHA})"

export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-15.0}"

CONFIGURATION="Debug"
ACTION="build"
SCHEME="ChineseBookLayoutEditor"
SKIP_CPP=0
SKIP_JS=0
CREATE_DMG=0
STRICT_MINOS=0
EXPORT_WORKER_DIR=""
PREBUILT_WORKER_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --release) CONFIGURATION="Release" ;;
    --debug) CONFIGURATION="Debug" ;;
    --test)
      ACTION="test"
      SCHEME="ChineseBookLayoutEditorTests"
      CONFIGURATION="Debug"
      ;;
    --skip-cpp) SKIP_CPP=1 ;;
    --skip-js) SKIP_JS=1 ;;
    --dmg) CREATE_DMG=1 ;;
    --strict-minos) STRICT_MINOS=1 ;;
    --export-worker-dir)
      shift
      EXPORT_WORKER_DIR="${1:?Missing directory for --export-worker-dir}"
      ;;
    --prebuilt-worker-dir)
      shift
      PREBUILT_WORKER_DIR="${1:?Missing directory for --prebuilt-worker-dir}"
      ;;
    -h|--help)
      cat <<EOF
Usage: $0 [options]
  --debug                       Build Debug configuration (default)
  --release                     Build Release configuration and export build/Woodblock.app
  --test                        Run ChineseBookLayoutEditorTests
  --skip-cpp                    Skip compiling C++ render-worker
  --skip-js                     Skip rebuilding JS woodblock-engine.js
  --dmg                         Create build/Woodblock-<version>-arm64.dmg (with --release)
  --strict-minos                Fail verification if any binary/dylib minos > MACOSX_DEPLOYMENT_TARGET
  --export-worker-dir <dir>     Compile & vendor render-worker + dylibs into <dir> and exit
  --prebuilt-worker-dir <dir>   Use prebuilt Helpers/render-worker & Frameworks/*.dylib from <dir>
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

BREW_PREFIX="$(brew --prefix 2>/dev/null || echo /opt/homebrew)"

vendor_worker_into() {
  local worker_src="$1"
  local helpers_dir="$2"
  local frameworks_dir="$3"

  if [[ ! -x "${worker_src}" ]]; then
    echo "Error: render-worker binary not found or not executable at ${worker_src}" >&2
    return 1
  fi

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
        if [[ -f "${BREW_PREFIX}/lib/${base}" ]]; then
          resolved_dep="${BREW_PREFIX}/lib/${base}"
        elif [[ -f "/opt/homebrew/lib/${base}" ]]; then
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
}

verify_macho_set() {
  local target_minos="$1"
  local strict="$2"
  shift 2
  local files=("$@")

  local leaked
  leaked="$(otool -L "${files[@]}" | grep -E '/opt/homebrew|/usr/local|@rpath' || true)"
  if [[ -n "${leaked}" ]]; then
    echo "Error: Found unrelocated external library references:" >&2
    echo "${leaked}" >&2
    return 1
  fi

  local non_arm64
  non_arm64="$(file "${files[@]}" | grep -v 'arm64' || true)"
  if [[ -n "${non_arm64}" ]]; then
    echo "Error: Found non-arm64 binaries/dylibs:" >&2
    echo "${non_arm64}" >&2
    return 1
  fi

  python3 - "${target_minos}" "${strict}" "${files[@]}" <<'PY'
import re, subprocess, sys

target_str = sys.argv[1]
strict = sys.argv[2] == "1"
files = sys.argv[3:]

def parse_ver(v):
    parts = [int(p) for p in v.split(".")]
    while len(parts) < 3:
        parts.append(0)
    return tuple(parts)

target_ver = parse_ver(target_str)
max_ver = (0, 0, 0)
max_str = "0.0"
exceeding = []

for path in files:
    out = subprocess.check_output(["otool", "-l", path], text=True)
    m = re.search(r"cmd LC_BUILD_VERSION.*?minos\s+([0-9.]+)", out, re.S)
    if not m:
        continue
    v_str = m.group(1)
    v = parse_ver(v_str)
    if v > max_ver:
        max_ver = v
        max_str = v_str
    if v > target_ver:
        exceeding.append((path, v_str))

print(f"==> Verified {len(files)} Mach-O files: arm64 OK, zero external refs, max minos={max_str} (target={target_str})")
if exceeding:
    print(f"==> Note: {len(exceeding)} file(s) have minos > {target_str} (e.g., {exceeding[0][0]}: {exceeding[0][1]})")
    if strict:
        print("Error: --strict-minos enabled and minos exceeds target.", file=sys.stderr)
        sys.exit(1)
PY
}

# Piece 1: Compile C++ render-worker
if [[ "$SKIP_CPP" -eq 0 && -z "${PREBUILT_WORKER_DIR}" ]]; then
  echo "==> [1/3] Compiling C++ render-worker (MACOSX_DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET})..."
  if [[ "${CONFIGURATION}" == "Release" || -n "${EXPORT_WORKER_DIR}" ]]; then
    make -C "${ENGINE_ROOT}/server/native" -B
  else
    make -C "${ENGINE_ROOT}/server/native"
  fi
fi

# Export-only mode (used by CI Job 1 on macos-15 to produce minos 15.0 native worker + dylibs)
if [[ -n "${EXPORT_WORKER_DIR}" ]]; then
  echo "==> Exporting standalone render-worker and vendored dylibs to ${EXPORT_WORKER_DIR}..."
  rm -rf "${EXPORT_WORKER_DIR}"
  vendor_worker_into \
    "${ENGINE_ROOT}/server/native/build/render-worker" \
    "${EXPORT_WORKER_DIR}/Helpers" \
    "${EXPORT_WORKER_DIR}/Frameworks"
  verify_macho_set "${MACOSX_DEPLOYMENT_TARGET}" "${STRICT_MINOS}" \
    "${EXPORT_WORKER_DIR}/Helpers/render-worker" \
    "${EXPORT_WORKER_DIR}/Frameworks/"*.dylib
  echo "==> Exported native worker bundle: ${EXPORT_WORKER_DIR}"
  exit 0
fi

# Piece 2: Compile JS woodblock-engine.js & sync CTEX metadata Swift constants
if [[ "$SKIP_JS" -eq 0 ]]; then
  echo "==> [2/3] Bundling JS woodblock-engine.js & syncing CTEX metadata..."
  if [[ ! -d "${ENGINE_ROOT}/node_modules" ]]; then
    echo "==> Installing engine JS dependencies (npm ci)..."
    npm --prefix "${ENGINE_ROOT}" ci
  fi
  npm --prefix "${ENGINE_ROOT}" run build:woodblock-engine -- \
    --outfile="${APP_ROOT}/ChineseBookLayoutEditor/Resources/woodblock-engine.js"
  node "${APP_ROOT}/scripts/sync-ctex-metadata.mjs" \
    "${ENGINE_ROOT}" \
    "${APP_ROOT}/ChineseBookLayoutEditor/Syntax/CtexLanguageMetadata.generated.swift"
fi

# Piece 3: Compile Swift app (or run tests)
echo "==> [3/3] Running xcodebuild ${ACTION} (${SCHEME}, ${CONFIGURATION})..."
XCODE_ARGS=(
  -project "${APP_ROOT}/ChineseBookLayoutEditor.xcodeproj"
  -scheme "${SCHEME}"
  -configuration "${CONFIGURATION}"
  -derivedDataPath "${APP_ROOT}/DerivedData"
)
if [[ "${CONFIGURATION}" == "Release" ]]; then
  XCODE_ARGS+=(
    "ARCHS=arm64"
    "ONLY_ACTIVE_ARCH=NO"
    "MACOSX_DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET}"
  )
fi
xcodebuild "${XCODE_ARGS[@]}" "${ACTION}"

# Package helper binary, dylibs, notices, and default fonts into the built .app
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

  # 2. Bundle third-party open-source notices
  if [[ -f "${APP_ROOT}/THIRD_PARTY_NOTICES.md" ]]; then
    cp -f "${APP_ROOT}/THIRD_PARTY_NOTICES.md" "${app_bundle}/Contents/Resources/THIRD_PARTY_NOTICES.md"
  fi

  # 3. Bundle render-worker and vendored dylibs (prebuilt or local)
  if [[ -n "${PREBUILT_WORKER_DIR}" ]]; then
    echo "==> Copying prebuilt render-worker and Frameworks from ${PREBUILT_WORKER_DIR}..."
    rm -rf "${helpers_dir}" "${frameworks_dir}"
    mkdir -p "${helpers_dir}" "${frameworks_dir}"
    cp -f "${PREBUILT_WORKER_DIR}/Helpers/render-worker" "${helpers_dir}/render-worker"
    chmod 755 "${helpers_dir}/render-worker"
    cp -f "${PREBUILT_WORKER_DIR}/Frameworks/"*.dylib "${frameworks_dir}/"
    chmod 755 "${frameworks_dir}/"*.dylib
  elif [[ -x "${worker_src}" ]]; then
    rm -rf "${helpers_dir}" "${frameworks_dir}"
    vendor_worker_into "${worker_src}" "${helpers_dir}" "${frameworks_dir}"
  fi

  # Re-sign the app bundle after adding helpers/frameworks/fonts/notices
  codesign --force --deep --sign - "${app_bundle}" 2>/dev/null
}

create_dmg() {
  local app_bundle="$1"
  local out_dir="$2"
  local version
  version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${app_bundle}/Contents/Info.plist")"
  local dmg_name="Woodblock-${version}-arm64.dmg"
  local dmg_path="${out_dir}/${dmg_name}"
  local staging
  staging="$(mktemp -d)"

  cp -R "${app_bundle}" "${staging}/Woodblock.app"
  ln -s /Applications "${staging}/Applications"

  rm -f "${dmg_path}" "${dmg_path}.sha256"
  hdiutil create \
    -volname "Woodblock" \
    -srcfolder "${staging}" \
    -ov \
    -format UDZO \
    "${dmg_path}" >/dev/null
  rm -rf "${staging}"

  (cd "${out_dir}" && shasum -a 256 "${dmg_name}" > "${dmg_name}.sha256")
  echo "==> Standalone DMG ready: ${dmg_path}"
  echo "==> SHA-256: $(cat "${dmg_path}.sha256")"
}

BUILT_APP="${APP_ROOT}/DerivedData/Build/Products/${CONFIGURATION}/ChineseBookLayoutEditor.app"
if [[ -d "${BUILT_APP}" ]]; then
  echo "==> Packaging standalone assets (fonts, notices, render-worker, vendored dylibs)..."
  bundle_standalone_assets "${BUILT_APP}"

  if [[ "${CONFIGURATION}" == "Release" && "${ACTION}" == "build" ]]; then
    OUT_DIR="${APP_ROOT}/build"
    OUT_APP="${OUT_DIR}/Woodblock.app"
    mkdir -p "${OUT_DIR}"
    rm -rf "${OUT_APP}"
    cp -R "${BUILT_APP}" "${OUT_APP}"

    verify_macho_set "${MACOSX_DEPLOYMENT_TARGET}" "${STRICT_MINOS}" \
      "${OUT_APP}/Contents/MacOS/ChineseBookLayoutEditor" \
      "${OUT_APP}/Contents/Helpers/render-worker" \
      "${OUT_APP}/Contents/Frameworks/"*.dylib
    codesign --verify --deep --strict "${OUT_APP}"
    echo "==> Standalone app ready: ${OUT_APP}"

    if [[ "${CREATE_DMG}" -eq 1 ]]; then
      create_dmg "${OUT_APP}" "${OUT_DIR}"
    fi
  fi
fi

echo "==> Done."
