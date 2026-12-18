#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Builds the signed Android package of HamMemo: dist/HamMemo-1.0.0-android-arm64-v8a.apk
#
# Usage: packaging/android/build_android.sh [options]
#   --abis LIST     architectures, "arm64-v8a" by default; for instance "arm64-v8a;armeabi-v7a;x86_64"
#   --setup-sdk     first install the Android SDK packages this build needs (about 3 GB)
#   --new-key FILE  make a release key in FILE, print how to use it and stop
#   --install       install the APK on the phone connected over USB (adb)
#   --clean         start from an empty build directory
#
# Environment, only when the default does not fit:
#   QT_ANDROID_ROOT   Qt version folder, the newest ~/Qt/6.* with android_arm64_v8a by default
#   ANDROID_SDK_ROOT  ~/Android/Sdk by default
#   ANDROID_NDK_ROOT  by default the NDK of the SDK that fits Qt: r27c, or r26b for Qt 6.8
#   JAVA_HOME         JDK 17 or 21, searched in /usr/lib/jvm by default
#
# Signature: with QT_ANDROID_KEYSTORE_PATH, QT_ANDROID_KEYSTORE_ALIAS, QT_ANDROID_KEYSTORE_STORE_PASS
# and QT_ANDROID_KEYSTORE_KEY_PASS set, the APK is signed with that key. Otherwise it is signed with
# the debug key of this computer, which is enough for your own phone. Android refuses an update
# signed with another key: the previous version must then be uninstalled first.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUILD="$ROOT/build-android"
DIST="$ROOT/dist"
ABIS="arm64-v8a" SETUP=0 NEW_KEY="" INSTALL=0 CLEAN=0
die() { echo "Error: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
    case "$1" in
        --abis) [ $# -ge 2 ] || die "--abis needs a list"; ABIS="${2//,/;}"; shift ;;
        --setup-sdk) SETUP=1 ;;
        --new-key) [ $# -ge 2 ] || die "--new-key needs a file name"; NEW_KEY="$2"; shift ;;
        --install) INSTALL=1 ;;
        --clean) CLEAN=1 ;;
        -h|--help) sed -n '3,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown option $1 (see --help)" ;;
    esac
    shift
done

# --- Java ----------------------------------------------------------------------------------------
if [ -z "${JAVA_HOME:-}" ]; then
    for dir in /usr/lib/jvm/java-21-openjdk-* /usr/lib/jvm/java-17-openjdk-*; do
        if [ -x "$dir/bin/javac" ]; then JAVA_HOME="$dir"; break; fi
    done
fi
[ -x "${JAVA_HOME:-}/bin/javac" ] || die "JDK 17 or 21 not found: sudo apt install openjdk-21-jdk, or set JAVA_HOME"
export JAVA_HOME

if [ -n "$NEW_KEY" ]; then
    [ ! -e "$NEW_KEY" ] || die "$NEW_KEY already exists"
    "$JAVA_HOME/bin/keytool" -genkeypair -v -keystore "$NEW_KEY" -alias hammemo -keyalg RSA -keysize 4096 -validity 10000
    cat <<TEXT

Keep $NEW_KEY and its password in a safe place: without them, no update can be published. Then:
  export QT_ANDROID_KEYSTORE_PATH="$(realpath "$NEW_KEY")" QT_ANDROID_KEYSTORE_ALIAS=hammemo
  read -rsp "Password: " QT_ANDROID_KEYSTORE_STORE_PASS; export QT_ANDROID_KEYSTORE_STORE_PASS
  export QT_ANDROID_KEYSTORE_KEY_PASS="\$QT_ANDROID_KEYSTORE_STORE_PASS"
  packaging/android/build_android.sh
TEXT
    exit 0
fi

# --- Qt: the Android libraries, and the desktop Qt of the same version for its tools ---------------
folder_of() { case "$1" in armeabi-v7a) echo android_armv7 ;; *) echo "android_${1//-/_}" ;; esac; }
IFS=';' read -ra ABI_LIST <<< "$ABIS"
FIRST="$(folder_of "${ABI_LIST[0]}")"
if [ -z "${QT_ANDROID_ROOT:-}" ]; then
    for dir in $(ls -d "$HOME"/Qt/6.* 2> /dev/null | sort -rV); do
        if [ -x "$dir/$FIRST/bin/qt-cmake" ]; then QT_ANDROID_ROOT="$dir"; break; fi
    done
fi
[ -n "${QT_ANDROID_ROOT:-}" ] || die "no Qt for Android with $FIRST in ~/Qt: add it with ~/Qt/MaintenanceTool, or set QT_ANDROID_ROOT"
for abi in "${ABI_LIST[@]}"; do
    [ -x "$QT_ANDROID_ROOT/$(folder_of "$abi")/bin/qt-cmake" ] || die "$QT_ANDROID_ROOT has no Qt for $abi ($(folder_of "$abi"))"
done
QT_HOST=""
for dir in gcc_64 gcc_arm64 linux_gcc_64 linux_gcc_arm64; do
    if [ -d "$QT_ANDROID_ROOT/$dir/bin" ]; then QT_HOST="$QT_ANDROID_ROOT/$dir"; break; fi
done
[ -n "$QT_HOST" ] || die "$QT_ANDROID_ROOT has no desktop Qt (gcc_64): its tools are needed to build for Android"
QT_VERSION="$(basename "$QT_ANDROID_ROOT")"
[ "$(printf '%s\n' 6.8 "$QT_VERSION" | sort -V | head -1)" = 6.8 ] || die "Qt $QT_VERSION is too old for Android: 6.8 or later is needed"

# The NDK and SDK versions each Qt release is built and tested with.
case "$QT_VERSION" in
    6.8*) NDK_VERSION=26.1.10909125 PLATFORM=android-34 BUILD_TOOLS=34.0.0 ;;
    *) NDK_VERSION=27.2.12479018 PLATFORM=android-36 BUILD_TOOLS=36.0.0 ;;
esac

# --- Android SDK and NDK -------------------------------------------------------------------------
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
if [ "$SETUP" = 1 ]; then
    SDKMANAGER="$(ls "$ANDROID_SDK_ROOT"/cmdline-tools/*/bin/sdkmanager 2> /dev/null | sort -V | tail -1 || true)"
    [ -n "$SDKMANAGER" ] || SDKMANAGER="$(command -v sdkmanager || true)"
    [ -n "$SDKMANAGER" ] || die "sdkmanager not found. Download the \"command line tools only\" archive from
https://developer.android.com/studio and unpack it as $ANDROID_SDK_ROOT/cmdline-tools/latest"
    "$SDKMANAGER" --sdk_root="$ANDROID_SDK_ROOT" "platform-tools" "platforms;$PLATFORM" "build-tools;$BUILD_TOOLS" "ndk;$NDK_VERSION"
    unset ANDROID_NDK_ROOT
fi
[ -d "$ANDROID_SDK_ROOT/platforms" ] || die "no Android SDK in $ANDROID_SDK_ROOT: run with --setup-sdk, or set ANDROID_SDK_ROOT"
if [ -z "${ANDROID_NDK_ROOT:-}" ]; then
    ANDROID_NDK_ROOT="$ANDROID_SDK_ROOT/ndk/$NDK_VERSION"
    if [ ! -d "$ANDROID_NDK_ROOT" ]; then
        ANDROID_NDK_ROOT="$(ls -d "$ANDROID_SDK_ROOT"/ndk/* 2> /dev/null | sort -V | tail -1 || true)"
        [ -z "$ANDROID_NDK_ROOT" ] || echo "Warning: NDK $NDK_VERSION not found, using $ANDROID_NDK_ROOT" >&2
    fi
fi
[ -f "$ANDROID_NDK_ROOT/build/cmake/android.toolchain.cmake" ] || die "no Android NDK: run with --setup-sdk, or set ANDROID_NDK_ROOT"
export ANDROID_NDK_ROOT

VERSION="$(sed -n 's/^ *VERSION \([0-9.]*\)$/\1/p' "$ROOT/CMakeLists.txt" | head -1)"
[ -n "$VERSION" ] || die "no VERSION found in CMakeLists.txt"
PATH="$PATH:$HOME/Qt/Tools/CMake/bin:$HOME/Qt/Tools/Ninja"
command -v cmake > /dev/null || die "cmake not found"
command -v ninja > /dev/null || die "ninja not found"

# --- Signature -----------------------------------------------------------------------------------
if [ -z "${QT_ANDROID_KEYSTORE_PATH:-}" ]; then
    export QT_ANDROID_KEYSTORE_PATH="$HOME/.android/debug.keystore" QT_ANDROID_KEYSTORE_ALIAS=androiddebugkey
    export QT_ANDROID_KEYSTORE_STORE_PASS=android QT_ANDROID_KEYSTORE_KEY_PASS=android
    if [ ! -f "$QT_ANDROID_KEYSTORE_PATH" ]; then
        mkdir -p "$HOME/.android"
        "$JAVA_HOME/bin/keytool" -genkeypair -keystore "$QT_ANDROID_KEYSTORE_PATH" -alias androiddebugkey \
            -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
    fi
    echo "Signing with the debug key of this computer ($QT_ANDROID_KEYSTORE_PATH)."
else
    [ -f "$QT_ANDROID_KEYSTORE_PATH" ] || die "keystore not found: $QT_ANDROID_KEYSTORE_PATH"
    [ -n "${QT_ANDROID_KEYSTORE_ALIAS:-}" ] || die "QT_ANDROID_KEYSTORE_ALIAS is not set"
fi

# --- Build ---------------------------------------------------------------------------------------
echo "HamMemo $VERSION, Qt $QT_VERSION, $ABIS, NDK $(basename "$ANDROID_NDK_ROOT")"
[ "$CLEAN" = 0 ] || rm -rf "$BUILD"
"$QT_ANDROID_ROOT/$FIRST/bin/qt-cmake" -S "$ROOT" -B "$BUILD" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DQT_HOST_PATH="$QT_HOST" \
    -DANDROID_SDK_ROOT="$ANDROID_SDK_ROOT" \
    -DANDROID_NDK_ROOT="$ANDROID_NDK_ROOT" \
    -DQT_ANDROID_ABIS="$ABIS" \
    -DQT_ANDROID_SIGN_APK=ON
cmake --build "$BUILD" --parallel --target apk

APK="$(find "$BUILD" -name '*.apk' -path '*/outputs/apk/*' -name '*-signed.apk' ! -name '*unsigned*' -printf '%T@ %p\n' | sort -n | tail -1 | cut -d' ' -f2-)"
[ -n "$APK" ] || die "the build left no signed APK under $BUILD"
mkdir -p "$DIST"
OUTPUT="$DIST/HamMemo-$VERSION-android-${ABIS//;/_}.apk"
cp "$APK" "$OUTPUT"
echo "Android: $OUTPUT"

if [ "$INSTALL" = 1 ]; then
    ADB="$ANDROID_SDK_ROOT/platform-tools/adb"
    [ -x "$ADB" ] || ADB="$(command -v adb || true)"
    [ -n "$ADB" ] || die "adb not found: run with --setup-sdk"
    "$ADB" install -r "$OUTPUT"
fi
