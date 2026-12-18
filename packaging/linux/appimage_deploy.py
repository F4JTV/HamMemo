#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Fills the AppDir of HamMemo. Called by make_appimage.sh once the program is in APPDIR/usr/bin.

  usr/plugins       Qt plugins of a desktop: X11, Wayland, input methods, images
  usr/qml           QML modules the interface imports, found with qmlimportscanner
  usr/lib           Qt and the libraries they need, except those of EXCLUDED below
  usr/translations  Qt's own French texts (file dialog, standard buttons)
  usr/bin/qt.conf   so that Qt looks for all of this inside the AppDir

Every file gets a RUNPATH relative to itself, so no LD_LIBRARY_PATH is needed. The C library
version the result asks for is checked at the end.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

# Left to the system: the AppImage project's exclude list (graphics drivers, X11, C library, fonts)
# and what every desktop since 2022 provides (GLib, D-Bus).
EXCLUDED = set("""
ld-linux-x86-64.so.2 libBrokenLocale.so.1 libanl.so.1 libc.so.6 libdl.so.2 libm.so.6 libmvec.so.1 libnss_compat.so.2
libnss_dns.so.2 libnss_files.so.2 libpthread.so.0 libresolv.so.2 librt.so.1 libutil.so.1 libstdc++.so.6 libgcc_s.so.1
libGL.so.1 libEGL.so.1 libGLX.so.0 libGLdispatch.so.0 libOpenGL.so.0 libGLESv2.so.2 libdrm.so.2 libgbm.so.1 libglapi.so.0
libX11.so.6 libX11-xcb.so.1 libxcb.so.1 libxcb-dri2.so.0 libxcb-dri3.so.0 libvulkan.so.1 libwayland-client.so.0 libwayland-egl.so.1
libasound.so.2 libfontconfig.so.1 libfreetype.so.6 libharfbuzz.so.0 libexpat.so.1 libfribidi.so.0 libz.so.1 libcom_err.so.2
libICE.so.6 libSM.so.6 libusb-1.0.so.0 libuuid.so.1 libgpg-error.so.0 libp11-kit.so.0 libdbus-1.so.3 libgmp.so.10
libglib-2.0.so.0 libgobject-2.0.so.0 libgio-2.0.so.0 libgmodule-2.0.so.0 libgthread-2.0.so.0 libsystemd.so.0 libudev.so.1
""".split())
PLUGINS = {
    "platforms": ["libqxcb.so", "libqwayland.so", "libqwayland-generic.so", "libqwayland-egl.so", "libqoffscreen.so"],
    "xcbglintegrations": None, "egldeviceintegrations": [], "platforminputcontexts": None,
    "wayland-shell-integration": None, "wayland-decoration-client": None, "wayland-graphics-integration-client": None,
    "imageformats": ["libqjpeg.so", "libqico.so", "libqgif.so"],
    "position": ["libqtposition_geoclue2.so"],         # the position of the device, through GeoClue
}


def run(*args, **kw):
    return subprocess.run([str(a) for a in args], check=True, capture_output=True, text=True, **kw).stdout


def die(text):
    sys.exit(f"Error: {text}")


def is_elf(path):
    with open(path, "rb") as f:
        return f.read(4) == b"\x7fELF"


def copy(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(os.path.realpath(src), dst)
    dst.chmod(0o755 if is_elf(dst) else 0o644)


def needed(path):
    return re.findall(r"^\s+NEEDED\s+(\S+)", run("objdump", "-p", path), re.M)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--appdir", required=True)
    p.add_argument("--qmake", required=True)
    p.add_argument("--qml-dir", required=True)
    p.add_argument("--max-glibc", default="")
    a = p.parse_args()
    appdir = Path(a.appdir).resolve()
    usr = appdir / "usr"
    qt = dict(line.split(":", 1) for line in run(a.qmake, "-query").splitlines() if ":" in line)
    plugins, qml, libs = (Path(qt[k]) for k in ("QT_INSTALL_PLUGINS", "QT_INSTALL_QML", "QT_INSTALL_LIBS"))
    print(f"==> Qt {qt['QT_VERSION']} from {qt['QT_INSTALL_PREFIX']}")

    for folder, names in PLUGINS.items():
        source = plugins / folder
        for name in names if names is not None else sorted(x.name for x in source.glob("*.so")) if source.is_dir() else []:
            if (source / name).is_file():
                copy(source / name, usr / "plugins" / folder / name)
    if not (usr / "plugins/platforms/libqxcb.so").is_file():
        die("Qt's X11 plugin (libqxcb.so) not found")
    if not list((usr / "plugins/platforms").glob("libqwayland*")):
        print("    no Wayland plugin in this Qt: on Wayland the program will use XWayland")

    scanner = next((Path(qt[k]) / "qmlimportscanner" for k in ("QT_INSTALL_LIBEXECS", "QT_HOST_LIBEXECS", "QT_INSTALL_BINS")
                    if k in qt and (Path(qt[k]) / "qmlimportscanner").is_file()), None)
    if scanner is None:
        die("qmlimportscanner not found")
    modules = {m["path"] for m in json.loads(run(scanner, "-rootPath", a.qml_dir, "-importPath", qml)) if m.get("path")}
    # Loaded by the controls and the file dialog at run time, unseen by the scanner.
    modules |= {str(qml / extra) for extra in ("QtQuick/Window", "QtQml/WorkerScript", "QtQml/Models", "Qt/labs/folderlistmodel",
                                               "QtQuick/Controls", "QtQuick/Controls/Basic", "QtQuick/Controls/impl", "QtQuick/Controls/Basic/impl",
                                               "QtQuick/Dialogs/quickimpl") if (qml / extra).is_dir()}
    styles = {"Fusion", "Imagine", "Material", "Universal", "iOS", "macOS", "Windows", "FluentWinUI3", "designer"}
    for module in sorted(modules):
        source = Path(module)
        if not source.is_relative_to(qml) or styles & set(source.relative_to(qml).parts):
            continue
        for f in sorted(source.iterdir()):
            if f.is_file() and f.suffix in ("", ".so", ".qml", ".js", ".qmltypes", ".png"):
                copy(f, usr / "qml" / f.relative_to(qml))
        for sub in ("impl", "quickimpl", "qml", "images", "+dark"):
            if (source / sub).is_dir() and not styles & {sub}:
                for f in sorted((source / sub).rglob("*")):
                    if f.is_file() and not styles & set(f.relative_to(source).parts):
                        copy(f, usr / "qml" / f.relative_to(qml))
    top = qml / "builtins.qmltypes"
    if top.is_file():
        copy(top, usr / "qml/builtins.qmltypes")
        if (qml / "jsroot.qmltypes").is_file():
            copy(qml / "jsroot.qmltypes", usr / "qml/jsroot.qmltypes")

    for name in ("qtbase_fr.qm", "qtdeclarative_fr.qm"):
        f = Path(qt["QT_INSTALL_TRANSLATIONS"]) / name
        if f.is_file():
            copy(f, usr / "translations" / name)
    (usr / "bin/qt.conf").write_text("[Paths]\nPrefix = ..\nPlugins = plugins\nQmlImports = qml\nQml2Imports = qml\nTranslations = translations\nLibraries = lib\n")

    # Libraries, following every dependency
    known = {}
    for line in run("/sbin/ldconfig", "-p").splitlines()[1:]:
        m = re.match(r"\s+(\S+) \(([^)]*)\) => (\S+)", line)
        if m and "x86-64" in m.group(2):
            known.setdefault(m.group(1), m.group(3))

    def elves():
        return [f for f in sorted(usr.rglob("*")) if f.is_file() and not f.is_symlink() and is_elf(f)]

    def private_dirs(original):
        """Folders a system library names in its own RUNPATH (libproxy keeps its backend in one)."""
        found = re.findall(r"^\s+(?:RUNPATH|RPATH)\s+(\S+)", run("objdump", "-p", original), re.M)
        return [Path(d.replace("$ORIGIN", str(Path(original).parent))) for entry in found for d in entry.split(":")]

    queue, done, system, missing = elves(), set(), set(), set()
    origin = {}                                      # bundled copy -> where it came from
    while queue:
        current = queue.pop()
        for so in needed(current):
            if so in done:
                continue
            done.add(so)
            if so in EXCLUDED:
                system.add(so)
                continue
            source = libs / so if (libs / so).is_file() else Path(known[so]) if so in known else None
            if source is None and current in origin:
                source = next((d / so for d in private_dirs(origin[current]) if (d / so).is_file()), None)
            if source is None:
                missing.add(so)
                continue
            copy(source, usr / "lib" / so)
            origin[usr / "lib" / so] = os.path.realpath(source)
            queue.append(usr / "lib" / so)
    # A plugin whose libraries are absent here could not load anywhere: leave it out.
    for f in list((usr / "plugins").rglob("*.so")):
        lost = missing & set(needed(f))
        if lost:
            print(f"    {f.name} left out, {', '.join(sorted(lost))} not found")
            f.unlink()
            missing -= lost
    if missing:
        die("libraries not found: " + ", ".join(sorted(missing)))

    for f in elves():
        path = "$ORIGIN" if f.parent == usr / "lib" else "$ORIGIN/" + os.path.relpath(usr / "lib", f.parent)
        subprocess.run(["patchelf", "--set-rpath", path, str(f)], check=True)

    highest, culprit = (0,), None
    for f in elves():
        for v in re.findall(r"\bGLIBC_([0-9.]+)\b", run("objdump", "-p", f)):
            parsed = tuple(int(x) for x in v.split("."))
            if parsed > highest:
                highest, culprit = parsed, f.relative_to(appdir)
    version = ".".join(map(str, highest))
    count = len(list((usr / "lib").iterdir()))
    print(f"    {count} libraries bundled, left to the system: {' '.join(sorted(system))}")
    print(f"==> Needs glibc {version} or later (from {culprit})")
    if a.max_glibc and highest > tuple(int(x) for x in a.max_glibc.split(".")):
        die(f"the target is glibc {a.max_glibc}: build in the container (without --native)")


main()
