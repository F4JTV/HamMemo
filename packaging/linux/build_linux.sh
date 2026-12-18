#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Builds HamMemo with the Qt of the distribution (Ubuntu 24.04 or later, Debian 12 or later).
#
# Usage: packaging/linux/build_linux.sh [options]
#   --install-deps  install the build dependencies with apt first (uses sudo)
#   --tests         also build and run the tests (the interface tour needs xvfb)
#   --clean         start from an empty build directory
#   --run           start the program once built
#
# Result: build/hammemo
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUILD="$ROOT/build"
DEPS=0 TESTS=OFF CLEAN=0 RUN=0
die() { echo "Error: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
    case "$1" in
        --install-deps) DEPS=1 ;;
        --tests) TESTS=ON ;;
        --clean) CLEAN=1 ;;
        --run) RUN=1 ;;
        -h|--help) sed -n '3,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown option $1 (see --help)" ;;
    esac
    shift
done

if [ "$DEPS" = 1 ]; then
    SUDO=""
    [ "$(id -u)" = 0 ] || SUDO=sudo
    $SUDO apt-get update
    $SUDO apt-get install -y build-essential cmake ninja-build dpkg-dev fakeroot libgl-dev \
        qt6-base-dev qt6-declarative-dev qt6-declarative-dev-tools qml6-module-qtqml qml6-module-qtqml-models \
        qml6-module-qtqml-workerscript qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-dialogs \
        qml6-module-qtquick-layouts qml6-module-qtquick-shapes qml6-module-qtquick-templates qml6-module-qtquick-window \
        qml6-module-qt-labs-folderlistmodel qt6-positioning-dev libqt6positioning6-plugins xvfb
fi
command -v cmake > /dev/null || die "cmake not found: run with --install-deps"
GENERATOR=()
command -v ninja > /dev/null && GENERATOR=(-G Ninja)

[ "$CLEAN" = 0 ] || rm -rf "$BUILD"
cmake -S "$ROOT" -B "$BUILD" "${GENERATOR[@]}" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DHAMMEMO_BUILD_TESTS="$TESTS"
cmake --build "$BUILD" --parallel

if [ "$TESTS" = ON ]; then
    if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || ! command -v xvfb-run > /dev/null; then
        ctest --test-dir "$BUILD" --output-on-failure
    else
        xvfb-run -a -s "-screen 0 1400x1000x24" ctest --test-dir "$BUILD" --output-on-failure
    fi
fi
echo "Built: $BUILD/hammemo"
[ "$RUN" = 0 ] || exec "$BUILD/hammemo"
