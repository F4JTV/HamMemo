// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real ohms: impedance.value
    readonly property var kinds: [{ n: "dBm", f: 1 }, { n: "dBW", f: 1 }, { n: "dBµV", f: 1 }, { n: "W", f: 1 }, { n: "mW", f: 1 }, { n: "µW", f: 1 }, { n: "V", f: 1 }, { n: "mV", f: 1 }, { n: "µV", f: 1 }]
    readonly property string kind: kinds[level.unitIndex].n
    readonly property real watts: {
        const v = level.parsed
        switch (kind) {
        case "dBm": return Calc.dbmToW(v)
        case "dBW": return Calc.dbmToW(v + 30)
        case "dBµV": return Calc.vToW(Calc.dbuvToV(v), ohms)
        case "W": return v
        case "mW": return v * 1e-3
        case "µW": return v * 1e-6
        case "V": return Calc.vToW(v, ohms)
        case "mV": return Calc.vToW(v * 1e-3, ohms)
        }
        return Calc.vToW(v * 1e-6, ohms)
    }
    readonly property real dbm: Calc.wToDbm(watts)
    readonly property real volts: Calc.wToV(watts, ohms)
    note: qsTr("Tensions efficaces aux bornes de la charge. dBm = 10 · log(P / 1 mW) ; dBW = dBm - 30. Sur 50 Ω, dBµV = dBm + 107.")

    Fields {
        NumField { id: level; label: qsTr("Niveau"); text: "50"; units: page.kinds; unitIndex: 3; signed: unitIndex < 3 }
        NumField { id: impedance; label: qsTr("Impédance"); text: "50"; unit: "Ω"; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Puissance"); value: page.watts > 0 ? Calc.si(page.watts, "W") : "—" }
        ResultRow { label: "dBm"; value: isNaN(page.dbm) ? "—" : qsTr("%1 dBm").arg(Calc.fixed(page.dbm, 2)) }
        ResultRow { label: "dBW"; value: isNaN(page.dbm) ? "—" : qsTr("%1 dBW").arg(Calc.fixed(page.dbm - 30, 2)) }
        ResultRow { label: qsTr("Tension efficace"); value: page.volts > 0 ? Calc.si(page.volts, "V") : "—" }
        ResultRow { label: qsTr("Tension crête à crête"); value: page.volts > 0 ? Calc.si(page.volts * 2 * Math.SQRT2, "V") : "—" }
        ResultRow { label: "dBµV"; value: page.volts > 0 ? qsTr("%1 dBµV").arg(Calc.fixed(Calc.vToDbuv(page.volts), 2)) : "—" }
    }
    GroupCard {
        title: qsTr("Repères sur 50 Ω")
        Repeater {
            model: [[-127, qsTr("S0 en HF")], [-73, qsTr("S9 en HF, 50 µV")], [0, qsTr("1 mW")], [20, "100 mW"], [30, "1 W"], [37, "5 W"], [40, "10 W"], [50, "100 W"], [57, "500 W"]]
            delegate: SheetRow {
                required property var modelData
                required property int index
                first: index === 0
                row: [modelData[0] + " dBm", modelData[1], Calc.si(Calc.wToV(Calc.dbmToW(modelData[0]), 50), "V")]
            }
        }
    }
}
