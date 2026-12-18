// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real ratio: kind.current === "turns" ? ns.value / np.value : Math.sqrt(zs.value / zp.value)
    note: qsTr("Transformateur sans perte : N = ns / np. La tension est multipliée par N, le courant divisé par N, l'impédance multipliée par N².")
    Chips { id: kind; Layout.fillWidth: true; current: "turns"; model: [{ id: "turns", text: qsTr("Par les spires") }, { id: "z", text: qsTr("Par les impédances") }] }
    Fields {
        NumField { id: np; visible: kind.current === "turns"; label: qsTr("Spires au primaire"); text: "2"; positive: true }
        NumField { id: ns; visible: kind.current === "turns"; label: qsTr("Spires au secondaire"); text: "14"; positive: true }
        NumField { id: zp; label: qsTr("Impédance au primaire"); text: "50"; units: Units.ohm; unitIndex: 1; positive: true }
        NumField { id: zs; visible: kind.current === "z"; label: qsTr("Impédance au secondaire"); text: "2450"; units: Units.ohm; unitIndex: 1; positive: true }
        NumField { id: up; label: qsTr("Tension au primaire, facultative"); units: Units.volt; unitIndex: 2; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Rapport d'impédance"); value: page.ratio > 0 ? (page.ratio >= 1 ? qsTr("1 : %1").arg(Calc.num(page.ratio * page.ratio)) : qsTr("%1 : 1").arg(Calc.num(1 / (page.ratio * page.ratio)))) : "—" }
        ResultRow { label: qsTr("Rapport de spires N"); value: Calc.num(page.ratio) }
        ResultRow { label: qsTr("Impédance ramenée au secondaire"); value: Calc.si(zp.value * page.ratio * page.ratio, "Ω") }
        ResultRow { visible: !isNaN(up.value); label: qsTr("Tension au secondaire"); value: Calc.si(up.value * page.ratio, "V") }
    }
}
