#!/bin/bash
# Build the release binary and stage the .deb. Usage: packaging/build-deb.sh [OUTDIR]  (default: dist)
# Version: <workspace version>~git.<short commit of THIS repository>, so every package says which source it is.
set -euo pipefail
cd "$(dirname "$0")/.."
. packaging/app.env
OUT="${1:-dist}"; mkdir -p "$OUT"
COMMIT="$(git rev-parse --short HEAD 2>/dev/null || echo "${GITHUB_SHA:0:7}")"; COMMIT="${COMMIT:-unknown}"
VERSION="$(grep -m1 '^version' Cargo.toml | sed -n 's/.*= *"\([^"]*\)".*/\1/p')"
PKG_VERSION="${VERSION:-0.0.0}~git.${COMMIT}"
ARCH="$(dpkg --print-architecture)"
# Interface translations: embed the craft-i18n catalogs at the commit craft-i18n.rev pins,
# so the .deb is not English only. A caller may set CRAFT_I18N_DIR to a checkout instead.
if [ -z "${CRAFT_I18N_DIR:-}" ]; then
    I18N_TMP="$(mktemp -d)"
    trap 'rm -rf "$ST" "$I18N_TMP"' EXIT
    git init -q "$I18N_TMP"
    git -C "$I18N_TMP" remote add origin https://github.com/storytold/craft-i18n
    git -C "$I18N_TMP" fetch -q --depth 1 origin "$(tr -d '[:space:]' < craft-i18n.rev)"
    git -C "$I18N_TMP" checkout -q FETCH_HEAD
    export CRAFT_I18N_DIR="$I18N_TMP"
    export CRAFT_I18N_REQUIRED=1
fi
cargo build --release -p "$PKG_NAME" ${FEATURES:+--features "$FEATURES"}
BIN="target/release/$BINARY"
[ -x "$BIN" ] || { echo "build-deb: $BIN missing" >&2; exit 1; }
ST="$(mktemp -d)"; trap 'rm -rf "$ST"' EXIT
mkdir -p "$ST/DEBIAN" "$ST/usr/bin" "$ST/usr/share/applications" "$ST/usr/share/metainfo" "$ST/usr/share/doc/$APP_ID"
install -m755 "$BIN" "$ST/usr/bin/$EXEC_NAME"
cp "packaging/linux/$APP_ID.desktop" "$ST/usr/share/applications/$APP_ID.desktop"
sed -e "s/@VERSION@/$PKG_VERSION/" -e "s/@DATE@/$(date -u +%Y-%m-%d)/" "packaging/linux/$APP_ID.metainfo.xml" > "$ST/usr/share/metainfo/$APP_ID.metainfo.xml"
for size in 16 24 32 48 64 96 128 256 512; do
    src="packaging/icons/$size/$APP_ID.png"
    [ -f "$src" ] && { mkdir -p "$ST/usr/share/icons/hicolor/${size}x${size}/apps"; cp "$src" "$ST/usr/share/icons/hicolor/${size}x${size}/apps/$APP_ID.png"; }
done
for lic in LICENSE LICENSE-MIT LICENSE-APACHE NOTICE; do [ -f "$lic" ] && cp "$lic" "$ST/usr/share/doc/$APP_ID/"; done
cat > "$ST/DEBIAN/control" <<CTL
Package: $APP_ID
Version: $PKG_VERSION
Architecture: $ARCH
Maintainer: Sankasi <noreply@sankasi.com>
Section: $SECTION
Priority: optional
Depends: libc6 (>= 2.35), libgcc-s1, libxkbcommon0, libxkbcommon-x11-0, libvulkan1 | libegl1
Recommends: libwayland-client0, libx11-6, libx11-xcb1, libxcursor1, libxi6
Homepage: https://sankasi.com
Description: $DISPLAY
 Part of Sankasi OS.
CTL
DEB="$OUT/${APP_ID}_${PKG_VERSION}_${ARCH}.deb"
dpkg-deb --build --root-owner-group "$ST" "$DEB" >/dev/null
echo "$DEB"
