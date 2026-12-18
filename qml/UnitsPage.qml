// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var families: ({
        length: [{ n: "mm", f: 1e-3 }, { n: "cm", f: 1e-2 }, { n: "m", f: 1 }, { n: "km", f: 1e3 }, { n: qsTr("pouce"), f: 0.0254 }, { n: qsTr("pied"), f: 0.3048 }, { n: "yard", f: 0.9144 }, { n: "mile", f: 1609.344 }, { n: qsTr("mille marin"), f: 1852 }],
        prefix: [{ n: qsTr("T, téra"), f: 1e12 }, { n: qsTr("G, giga"), f: 1e9 }, { n: qsTr("M, méga"), f: 1e6 }, { n: qsTr("k, kilo"), f: 1e3 }, { n: qsTr("unité"), f: 1 }, { n: qsTr("m, milli"), f: 1e-3 }, { n: qsTr("µ, micro"), f: 1e-6 }, { n: qsTr("n, nano"), f: 1e-9 }, { n: qsTr("p, pico"), f: 1e-12 }, { n: qsTr("f, femto"), f: 1e-15 }],
        speed: [{ n: "m/s", f: 1 }, { n: "km/h", f: 1 / 3.6 }, { n: qsTr("nœud"), f: 1852 / 3600 }, { n: "mph", f: 0.44704 }],
        energy: [{ n: "J", f: 1 }, { n: "Wh", f: 3600 }, { n: "kWh", f: 3.6e6 }, { n: "cal", f: 4.184 }]
    })
    readonly property var units: families[kind.current] ?? []
    readonly property real celsius: temperature.unitIndex === 0 ? temperature.parsed : temperature.unitIndex === 1 ? (temperature.parsed - 32) / 1.8 : temperature.parsed - 273.15
    // AWG n: diameter in mm = 0.127 * 92^((36 - n) / 39)
    readonly property real wireMm: awg.unitIndex === 0 ? 0.127 * Math.pow(92, (36 - awg.parsed) / 39) : awg.unitIndex === 1 ? awg.parsed : Math.sqrt(4 * awg.parsed / Math.PI)

    Chips { id: kind; Layout.fillWidth: true; current: "length"
        model: [{ id: "length", text: qsTr("Longueur") }, { id: "prefix", text: qsTr("Préfixes") }, { id: "awg", text: qsTr("Fil, AWG") }, { id: "temperature", text: qsTr("Température") }, { id: "speed", text: qsTr("Vitesse") }, { id: "energy", text: qsTr("Énergie") }]
        onPicked: id => { any.unitIndex = id === "length" ? 2 : id === "prefix" ? 4 : 0; any.text = "1" } }
    NumField { id: any; visible: page.units.length > 0; label: qsTr("Valeur à convertir"); text: "1"; units: page.units.length > 0 ? page.units : Units.metre; unitIndex: 2; Layout.maximumWidth: 400 }
    NumField { id: temperature; visible: kind.current === "temperature"; label: qsTr("Température"); text: "20"; units: [{ n: "°C", f: 1 }, { n: "°F", f: 1 }, { n: "K", f: 1 }]; signed: true; Layout.maximumWidth: 340 }
    NumField { id: awg; visible: kind.current === "awg"; label: qsTr("Fil"); text: "14"; units: [{ n: "AWG", f: 1 }, { n: "mm", f: 1 }, { n: "mm²", f: 1 }]; Layout.maximumWidth: 340 }

    Card {
        visible: page.units.length > 0
        Repeater {
            model: page.units
            delegate: ResultRow { required property var modelData; label: modelData.n; value: Calc.num(any.value / modelData.f, 7) }
        }
    }
    Card {
        visible: kind.current === "temperature"
        ResultRow { label: qsTr("Celsius"); value: isNaN(page.celsius) ? "—" : qsTr("%1 °C").arg(Calc.fixed(page.celsius, 2)) }
        ResultRow { label: qsTr("Fahrenheit"); value: isNaN(page.celsius) ? "—" : qsTr("%1 °F").arg(Calc.fixed(page.celsius * 1.8 + 32, 2)) }
        ResultRow { label: qsTr("Kelvin"); value: isNaN(page.celsius) ? "—" : qsTr("%1 K").arg(Calc.fixed(page.celsius + 273.15, 2)) }
    }
    Card {
        visible: kind.current === "awg"
        ResultRow { label: qsTr("Diamètre du conducteur"); value: page.wireMm > 0 ? qsTr("%1 mm").arg(Calc.num(page.wireMm)) : "—" }
        ResultRow { label: qsTr("Section"); value: page.wireMm > 0 ? qsTr("%1 mm²").arg(Calc.num(Math.PI * page.wireMm * page.wireMm / 4)) : "—" }
        ResultRow { label: "AWG"; value: page.wireMm > 0 ? Calc.fixed(36 - 39 * Math.log(page.wireMm / 0.127) / Math.log(92), 1) : "—" }
        ResultRow { label: qsTr("Résistance du cuivre"); value: page.wireMm > 0 ? qsTr("%1 Ω/km").arg(Calc.num(1.72e-8 * 1000 / (Math.PI * page.wireMm * page.wireMm / 4e6))) : "—" }
    }
}
