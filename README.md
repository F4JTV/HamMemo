# HamMemo

Amateur radio memo, converters and calculators for Windows, Linux and Android.
Works offline. The interface is in French.

![Band limits and band plan](docs/desktop.png)

| ![Band](docs/phone-band.png) | ![ERP](docs/phone-erp.png) | ![Calculators](docs/phone-convert.png) |
|---|---|---|

## What it does

**Bands** – limits, status, maximum power and band plan of every amateur band, for metropolitan
France, the French overseas territories and the three ITU regions. Type a frequency to see whether
it is allowed and what the band plan puts there.

**Memo** – Q codes, RST, CW abbreviations, Morse, emission classes, French call signs and rules,
digital mode and satellite frequencies, NCDXF beacons (with the one transmitting now), CTCSS and DCS,
DXCC entities with prefix lookup, coaxial cables, connectors, pinouts and the exam formulas. Basic
electronics come with calculators: Ohm, dividers, reactance, resonance, RLC, RC filters, attenuators,
transformers, wire resistance, component markings.

**Convert** – dBi and dBd, dBm, dBW, watts and volts, decibels and ratios, S-meter, wavelength, units,
wire antennas, Yagi, SWR, cable loss, λ/4 and λ/2 lines, air coils, toroids, locator with distance and
bearing, link budget, noise and sensitivity, safety distance.

**Coordinates** – one position in decimal degrees, degrees and minutes, degrees, minutes and seconds,
UTM (UPS near the poles), MGRS, Lambert 93, Lambert II étendu, the DFCI grid of the forest fire
services, Maidenhead locator to 10 characters and GARS. Type it in any of them or take the position
of the device. Lambert II étendu and DFCI are on the NTF datum: the conversion uses the IGN grid
gr3df97a, as the IGN does.

**ERP** – ERP and EIRP from the transmitter power, the cable loss and the antenna gain, checked
against the French limits of the band. Station settings can be saved as profiles.

**Personal** – notes and frequencies, favourites, export and import as a JSON file. The search covers
everything, personal notes included.

## Build

Qt 6.4 or later on Linux, 6.5 or later on Windows, 6.8 or later for Android. The scripts write to
`dist/` and describe their options with `--help` (in the first lines of the file for Windows).
The *Qt Positioning* module is optional: without it the coordinates page has no "Ma position"
button. With the Qt online installer, tick it under the Qt version (desktop and Android).

| Target | Command | Result |
|---|---|---|
| Ubuntu, Debian | `packaging/linux/make_deb.sh --install-deps` | `hammemo_1.0.0_ubuntu24.04_amd64.deb` |
| Other Linux | `packaging/linux/make_appimage.sh` | `HamMemo-1.0.0-x86_64.AppImage` |
| Windows | `packaging\windows\build_windows.bat` | installer and portable zip |
| Android | `packaging/android/build_android.sh` | signed APK |

- **deb**: made for the distribution it is built on, whose name is in the file name.
- **AppImage**: built in an Ubuntu 22.04 container (podman or docker), so that it also runs on older
  distributions. `--native` builds without a container, for systems at least as recent as yours.
- **Windows**: run it from the *x64 Native Tools Command Prompt for VS 2022*. It finds the newest Qt
  in `C:\Qt`. The installer needs [Inno Setup 6](https://jrsoftware.org/isinfo.php).
- **Android**: needs Qt for Android, the desktop Qt of the same version and a JDK. `--setup-sdk`
  installs the SDK and NDK packages, `--new-key` makes a release key. Without one, the APK gets the
  debug key of the computer.

To only build and run on Linux: `packaging/linux/build_linux.sh --install-deps --run`

`.github/workflows/build.yml` runs these scripts on GitHub: by hand from the *Actions* tab, or by
pushing a tag such as `v1.0.0`, which also publishes a release. To sign the APK with a permanent key,
add the secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and
`ANDROID_KEY_PASSWORD`.

## Where the data is kept

Notes, profiles, favourites and settings are in one file, `hammemo.json`:

| System | Folder |
|---|---|
| Linux | `~/.local/share/HamMemo/HamMemo/` |
| Windows, installed | `%APPDATA%\HamMemo\HamMemo\` |
| Windows, portable | `data\` next to the program, as long as `portable.txt` is there |
| Android | private storage of the application |

`HAMMEMO_DATA_DIR` selects another folder.

## Source tree

| Folder | Content |
|---|---|
| `src/core` | Formulas and number formatting, no interface code |
| `src/app` | Objects used by the interface: calculations, data, search, storage |
| `qml` | Interface |
| `data` | Reference data as JSON: bands, band plans, sheets, cables, toroids |
| `tests` | Unit tests, and a tour that opens every page and reports QML warnings |
| `packaging` | Build scripts, icons, installer |

Most corrections only need a change in `data/`. Run the tests afterwards:
`packaging/linux/build_linux.sh --tests`

## Sources

- France: ARCEP decision 12-1241 as amended by 13-1515 and 19-1412, order of 2 March 2021
- Band plans: IARU Region 1 (HF 2020, VHF handbook 10.03), Region 2 (2020), Region 3 (2024)
- Call sign prefixes: [AD1C country files](https://www.country-files.com/), MIT licence
- Digital mode frequencies: WSJT-X 3.0

The limits of the three ITU regions are those of the Radio Regulations: each country may set
narrower ones. Rules change: check the official texts before transmitting.

## Licence

GPL-3.0-or-later, see [LICENSE](LICENSE). The Barlow and B612 fonts are under the SIL Open Font
License (`assets/fonts`).
