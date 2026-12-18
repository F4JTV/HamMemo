// SPDX-License-Identifier: GPL-3.0-or-later
// Unit lists for NumField: n is the name shown, f the factor to the SI unit.
pragma Singleton
import QtQuick

QtObject {
    readonly property var frequency: [{ n: "Hz", f: 1 }, { n: "kHz", f: 1e3 }, { n: "MHz", f: 1e6 }, { n: "GHz", f: 1e9 }]
    readonly property var volt: [{ n: "µV", f: 1e-6 }, { n: "mV", f: 1e-3 }, { n: "V", f: 1 }, { n: "kV", f: 1e3 }]
    readonly property var ampere: [{ n: "µA", f: 1e-6 }, { n: "mA", f: 1e-3 }, { n: "A", f: 1 }]
    readonly property var ohm: [{ n: "mΩ", f: 1e-3 }, { n: "Ω", f: 1 }, { n: "kΩ", f: 1e3 }, { n: "MΩ", f: 1e6 }]
    readonly property var watt: [{ n: "µW", f: 1e-6 }, { n: "mW", f: 1e-3 }, { n: "W", f: 1 }, { n: "kW", f: 1e3 }]
    readonly property var farad: [{ n: "pF", f: 1e-12 }, { n: "nF", f: 1e-9 }, { n: "µF", f: 1e-6 }, { n: "mF", f: 1e-3 }]
    readonly property var henry: [{ n: "nH", f: 1e-9 }, { n: "µH", f: 1e-6 }, { n: "mH", f: 1e-3 }, { n: "H", f: 1 }]
    readonly property var metre: [{ n: "mm", f: 1e-3 }, { n: "cm", f: 1e-2 }, { n: "m", f: 1 }, { n: "km", f: 1e3 }]
}
