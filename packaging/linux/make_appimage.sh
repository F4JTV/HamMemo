#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Makes the AppImage of HamMemo: one file that runs on Ubuntu 22.04 and later, and on the other
# x86_64 distributions of the same age (glibc 2.35), without installing anything.
#
# Usage: packaging/linux/make_appimage.sh [options]
#   --qt-version SPEC  official Qt downloaded with aqtinstall: 6.8 (latest 6.8 LTS, default), 6.11,
#                      or an exact version such as 6.8.3
#   --qt DIR           use an installed Qt instead, its folder (~/Qt/6.8.3/gcc_64) or its qmake
#   --native           build on this machine instead of in an Ubuntu 22.04 container, with the Qt of
#                      the distribution unless --qt is given. The result then needs the glibc of
#                      this machine (2.39 on Ubuntu 24.04)
#   --engine NAME      podman or docker (default: the first one that works)
#
# Needs podman (sudo apt install podman) or docker. Qt, the container image and the AppImage
# runtime are kept in ~/.cache/hammemo-appimage for the next builds.
#
# Result: dist/HamMemo-<version>-x86_64.AppImage and its SHA-256 sum.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_GLIBC=2.35
# Static AppImage runtime (no libfuse2 needed), pinned release and checksum.
RUNTIME_TAG=20251108
RUNTIME_SHA256=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d
RUNTIME_URL="https://github.com/AppImage/type2-runtime/releases/download/$RUNTIME_TAG/runtime-x86_64"
IMAGE=localhost/hammemo-appimage-build:22.04-1

die() { echo "Error: $*" >&2; exit 1; }
note() { echo "==> $*"; }

MODE=container QT_SPEC=6.8 QT_GIVEN="" ENGINE=""
while [ $# -gt 0 ]; do
    case "$1" in
        --qt-version) [ $# -ge 2 ] || die "--qt-version needs a value"; QT_SPEC="$2"; shift ;;
        --qt) [ $# -ge 2 ] || die "--qt needs a folder"; QT_GIVEN="$(realpath "$2")"; shift ;;
        --native) MODE=native ;;
        --engine) [ $# -ge 2 ] || die "--engine needs podman or docker"; ENGINE="$2"; shift ;;
        --in-container) MODE=inside ;;
        -h|--help) sed -n '3,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown option $1 (see --help)" ;;
    esac
    shift
done
[ "$(uname -m)" = x86_64 ] || die "this script makes x86_64 AppImages, on an x86_64 machine"
VERSION="$(sed -n 's/^ *VERSION \([0-9.]*\)$/\1/p' "$ROOT/CMakeLists.txt" | head -1)"
[ -n "$VERSION" ] || die "no VERSION found in CMakeLists.txt"

if [ "$MODE" = container ]; then
    CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/hammemo-appimage"
    mkdir -p "$CACHE"
    if [ -z "$ENGINE" ]; then
        for candidate in podman docker; do
            if command -v "$candidate" > /dev/null && "$candidate" info > /dev/null 2>&1; then
                ENGINE="$candidate"; break
            fi
        done
        [ -n "$ENGINE" ] || die "no working podman or docker: sudo apt install podman (or use --native)"
    fi
    if ! "$ENGINE" image inspect "$IMAGE" > /dev/null 2>&1; then
        note "Preparing the Ubuntu 22.04 build image"
        "$ENGINE" build -t "$IMAGE" - <<'EOF'
FROM docker.io/library/ubuntu:22.04
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential ca-certificates cmake curl file ninja-build patchelf python3 python3-pip squashfs-tools xauth xvfb \
    libdbus-1-3 libegl-dev libfontconfig1 libfreetype6 libgl-dev libglib2.0-0 libgl1-mesa-dri libgtk-3-0 libice6 libopengl0 libsm6 \
    libvulkan-dev libwayland-client0 libwayland-cursor0 libwayland-egl1 libwayland-server0 libx11-xcb1 libxcb-cursor0 libxcb-glx0 \
    libxcb-icccm4 libxcb-image0 libxcb-keysyms1 libxcb-randr0 libxcb-render-util0 libxcb-render0 libxcb-shape0 libxcb-shm0 \
    libxcb-sync1 libxcb-util1 libxcb-xfixes0 libxcb-xinerama0 libxcb-xkb1 libxcb1 libxkbcommon-dev libxkbcommon-x11-0 libxkbcommon0 \
    && pip3 install "aqtinstall==3.3.0" "cmake>=3.21"
EOF
    fi
    ARGS=(--in-container --qt-version "$QT_SPEC")
    MOUNTS=(-v "$ROOT:/src" -v "$CACHE:/cache")
    if [ -n "$QT_GIVEN" ]; then
        MOUNTS+=(-v "$QT_GIVEN:/qt:ro")
        ARGS+=(--qt /qt)
    fi
    "$ENGINE" run --rm "${MOUNTS[@]}" -w /src "$IMAGE" /src/packaging/linux/make_appimage.sh "${ARGS[@]}"
    # Under docker the container writes as root.
    [ "$ENGINE" != docker ] || "$ENGINE" run --rm -v "$ROOT:/src" "$IMAGE" chown -R "$(id -u):$(id -g)" /src/build-appimage /src/dist
    exit 0
fi

# --- From here on: the build itself ------------------------------------------------------------
for tool in cmake patchelf mksquashfs curl objdump python3; do
    command -v "$tool" > /dev/null || die "$tool not found (sudo apt install cmake patchelf squashfs-tools curl binutils python3)"
done
BUILD="$ROOT/build-appimage"
APPDIR="$BUILD/AppDir"
CACHE="/cache"
[ "$MODE" = inside ] || CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/hammemo-appimage"
mkdir -p "$CACHE" "$ROOT/dist"

if [ -n "$QT_GIVEN" ]; then
    QMAKE="$QT_GIVEN"
    [ -d "$QMAKE" ] && QMAKE="$QT_GIVEN/bin/qmake"
elif [ "$MODE" = inside ]; then
    case "$QT_SPEC" in
        *.*.*) QT_EXACT="$QT_SPEC" ;;
        *) QT_EXACT="$(aqt list-qt linux desktop --spec "$QT_SPEC" --latest-version)" ;;
    esac
    [ -n "$QT_EXACT" ] || die "no Qt release for $QT_SPEC"
    if [ ! -x "$CACHE/Qt/$QT_EXACT/gcc_64/bin/qmake" ]; then
        note "Downloading Qt $QT_EXACT"
        aqt install-qt linux desktop "$QT_EXACT" linux_gcc_64 -O "$CACHE/Qt"
    fi
    QMAKE="$CACHE/Qt/$QT_EXACT/gcc_64/bin/qmake"
else
    QMAKE="$(command -v qmake6 || echo /usr/lib/qt6/bin/qmake)"
fi
[ -x "$QMAKE" ] || die "no qmake at $QMAKE"
QT_PREFIX="$("$QMAKE" -query QT_INSTALL_PREFIX)"

note "Building HamMemo $VERSION with Qt $("$QMAKE" -query QT_VERSION)"
rm -rf "$BUILD"
GENERATOR=()
command -v ninja > /dev/null && GENERATOR=(-G Ninja)
cmake -S "$ROOT" -B "$BUILD" "${GENERATOR[@]}" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_PREFIX_PATH="$QT_PREFIX" > /dev/null
cmake --build "$BUILD" --parallel
DESTDIR="$APPDIR" cmake --install "$BUILD" --strip > /dev/null

LIMIT=()
[ "$MODE" = inside ] && LIMIT=(--max-glibc "$TARGET_GLIBC")
python3 "$ROOT/packaging/linux/appimage_deploy.py" --appdir "$APPDIR" --qmake "$QMAKE" --qml-dir "$ROOT/qml" "${LIMIT[@]}"
ln -sf usr/bin/hammemo "$APPDIR/AppRun"
cp "$APPDIR/usr/share/applications/hammemo.desktop" "$APPDIR/hammemo.desktop"
cp "$APPDIR/usr/share/icons/hicolor/256x256/apps/hammemo.png" "$APPDIR/hammemo.png"
ln -sf hammemo.png "$APPDIR/.DirIcon"

note "Starting the bundled program once"
LOG="$BUILD/start.log"
STATUS=0
HAMMEMO_DATA_DIR="$BUILD/start-data" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software timeout 6 "$APPDIR/AppRun" > "$LOG" 2>&1 || STATUS=$?
if [ "$STATUS" != 124 ] || grep -qE "is not installed|failed to load|unavailable|Could not" "$LOG"; then
    cat "$LOG" >&2
    die "the bundled program does not start (status $STATUS)"
fi

RUNTIME="$CACHE/runtime-$RUNTIME_TAG"
if ! echo "$RUNTIME_SHA256  $RUNTIME" | sha256sum --check --status 2> /dev/null; then
    note "Downloading the AppImage runtime"
    curl -fsSL --retry 3 -o "$RUNTIME" "$RUNTIME_URL"
    echo "$RUNTIME_SHA256  $RUNTIME" | sha256sum --check --status || die "the AppImage runtime has an unexpected checksum"
fi
OUT="$ROOT/dist/HamMemo-$VERSION-x86_64.AppImage"
rm -f "$BUILD/app.squashfs"
mksquashfs "$APPDIR" "$BUILD/app.squashfs" -root-owned -noappend -comp zstd -Xcompression-level 19 -quiet -no-progress
cat "$RUNTIME" "$BUILD/app.squashfs" > "$OUT"
chmod +x "$OUT"
(cd "$ROOT/dist" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256")
note "AppImage: $OUT ($(du -h "$OUT" | cut -f1))"
