#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Makes the Debian package of HamMemo for the distribution it runs on. The distribution is part of
# the file name, because the package uses its Qt: dist/hammemo_1.0.0_ubuntu24.04_amd64.deb
#
# Usage: packaging/linux/make_deb.sh [--install-deps] [--tests] [--clean]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUILD="$ROOT/build-deb"
DIST="$ROOT/dist"
die() { echo "Error: $*" >&2; exit 1; }
case "${1:-}" in -h|--help) sed -n '3,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; exit 0 ;; esac

command -v dpkg-deb > /dev/null || die "this script needs a Debian or Ubuntu system"
for option in "$@"; do
    case "$option" in
        --install-deps|--tests|--clean) ;;
        *) die "unknown option $option (see --help)" ;;
    esac
done
if [ $# -gt 0 ]; then
    "$ROOT/packaging/linux/build_linux.sh" "$@"      # dependencies and tests
fi
for tool in cmake dpkg-shlibdeps; do
    command -v "$tool" > /dev/null || die "$tool not found: run with --install-deps"
done

# shellcheck disable=SC1091
. /etc/os-release
[ -n "${VERSION_ID:-}" ] || die "no VERSION_ID in /etc/os-release (rolling distribution?): use the AppImage"
DISTRO="$ID$VERSION_ID"
ARCH="$(dpkg --print-architecture)"
VERSION="$(sed -n 's/^ *VERSION \([0-9.]*\)$/\1/p' "$ROOT/CMakeLists.txt" | head -1)"
[ -n "$VERSION" ] || die "no VERSION found in CMakeLists.txt"

# A build of its own, without the test code.
GENERATOR=()
command -v ninja > /dev/null && GENERATOR=(-G Ninja)
rm -rf "$BUILD"
cmake -S "$ROOT" -B "$BUILD" "${GENERATOR[@]}" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build "$BUILD" --parallel
STAGE="$BUILD/stage"
DESTDIR="$STAGE" cmake --install "$BUILD" --strip

# --- Dependencies: the libraries, then the packages owning the QML modules the interface imports -
mkdir -p "$BUILD/debian" "$STAGE/DEBIAN"
echo "Source: hammemo" > "$BUILD/debian/control"
SHLIBS="$(cd "$BUILD" && dpkg-shlibdeps -O --ignore-missing-info "$STAGE/usr/bin/hammemo" 2> /dev/null | sed -n 's/^shlibs:Depends=//p')"
[ -n "$SHLIBS" ] || die "dpkg-shlibdeps found no library"

QMAKE="$(command -v qmake6 || command -v qmake || true)"
[ -n "$QMAKE" ] || QMAKE=/usr/lib/qt6/bin/qmake
QML_DIR="$("$QMAKE" -query QT_INSTALL_QML)"
SCANNER="$("$QMAKE" -query QT_INSTALL_LIBEXECS)/qmlimportscanner"
[ -x "$SCANNER" ] || die "qmlimportscanner not found (package qt6-declarative-dev-tools)"
MODULES="$("$SCANNER" -rootPath "$ROOT/qml" -importPath "$QML_DIR" | sed -n 's/^ *"path": "\(.*\)",\{0,1\}$/\1/p' | sort -u)"
# The file dialog drawn by Qt, used when the desktop has none of its own, loads these by itself.
MODULES="$MODULES
$QML_DIR/Qt/labs/folderlistmodel
$QML_DIR/QtQuick/Window
$QML_DIR/QtQuick/Controls"
QML_PACKAGES=""
while read -r dir; do
    [ -f "$dir/qmldir" ] || continue
    owner="$(dpkg -S "$dir/qmldir" 2> /dev/null | head -1 | cut -d: -f1)"
    [ -n "$owner" ] && QML_PACKAGES="$QML_PACKAGES $owner"
done <<< "$MODULES"
QML_PACKAGES="$(echo "$QML_PACKAGES" | tr ' ' '\n' | sort -u | sed '/^$/d' | paste -sd, | sed 's/,/, /g')"
[ -n "$QML_PACKAGES" ] || die "no QML package found"
# The position of the device goes through the GeoClue plugin of Qt Positioning; without it the
# button is hidden, so it is only recommended.
POSITION_PACKAGES=""
if objdump -p "$STAGE/usr/bin/hammemo" 2> /dev/null | grep -q 'NEEDED.*libQt6Positioning'; then
    owner="$(dpkg -S "$("$QMAKE" -query QT_INSTALL_PLUGINS)/position/libqtposition_geoclue2.so" 2> /dev/null | head -1 | cut -d: -f1)"
    POSITION_PACKAGES=", ${owner:-libqt6positioning6-plugins}, geoclue-2.0"
fi

SIZE="$(du -ks "$STAGE/usr" | cut -f1)"
cat > "$STAGE/DEBIAN/control" <<EOF
Package: hammemo
Version: $VERSION~$DISTRO
Section: hamradio
Priority: optional
Architecture: $ARCH
Maintainer: SDR++ Community <noreply@users.noreply.github.com>
Installed-Size: $SIZE
Depends: $SHLIBS, $QML_PACKAGES
Recommends: qt6-wayland, qt6-translations-l10n$POSITION_PACKAGES
Description: amateur radio memo, converters and calculators
 Band limits by ITU region and French territory, IARU band plans, operating
 codes, useful frequencies, DXCC entities, coaxial cables and electronics
 formulas, with more than thirty calculators: radiated power against the legal
 limits, antennas, lines, coils, locators, link budget, safety distance.
 .
 Works offline. The interface is in French.
EOF
mkdir -p "$STAGE/usr/share/doc/hammemo"
cat > "$STAGE/usr/share/doc/hammemo/copyright" <<EOF
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: HamMemo

Files: *
Copyright: SDR++ Community
License: GPL-3+
 On Debian systems, the full text of the GNU General Public License version 3
 is in /usr/share/common-licenses/GPL-3.

Files: data/cty.csv
Copyright: 1994- Jim Reisert AD1C
License: MIT

Files: assets/fonts/*
Copyright: The Barlow Project Authors, The B612 Project Authors
License: OFL-1.1
EOF
find "$STAGE/usr" -type d -exec chmod 755 {} +
find "$STAGE/usr/share" -type f -exec chmod 644 {} +

mkdir -p "$DIST"
DEB="$DIST/hammemo_${VERSION}_${DISTRO}_${ARCH}.deb"
dpkg-deb --root-owner-group --build "$STAGE" "$DEB" > /dev/null
echo "Package: $DEB"
dpkg-deb --field "$DEB" Version Depends
echo "Install it with: sudo apt install $DEB"
