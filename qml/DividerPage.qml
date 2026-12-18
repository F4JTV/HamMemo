// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real lower: isNaN(load.value) ? r2.value : Calc.parallel([r2.value, load.value])
    readonly property real out: u.value * lower / (r1.value + lower)
    readonly property real current: u.value / (r1.value + lower)
    note: qsTr("Us = Ue · R2 / (R1 + R2). Une charge branchée sur la sortie se met en parallèle sur R2 et fait baisser Us.")

    Fields {
        NumField { id: u; label: qsTr("Tension d'entrée Ue"); text: "12"; units: Units.volt; unitIndex: 2; positive: true }
        NumField { id: r1; label: qsTr("R1, côté entrée"); text: "10"; units: Units.ohm; unitIndex: 2; positive: true }
        NumField { id: r2; label: qsTr("R2, côté masse"); text: "4,7"; units: Units.ohm; unitIndex: 2; positive: true }
        NumField { id: load; label: qsTr("Charge, facultative"); units: Units.ohm; unitIndex: 2; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Tension de sortie Us"); value: Calc.si(page.out, "V") }
        ResultRow { label: qsTr("Courant tiré de la source"); value: Calc.si(page.current, "A") }
        ResultRow { label: qsTr("Puissance dans R1"); value: Calc.si(page.current * page.current * r1.value, "W") }
        ResultRow { label: qsTr("Puissance dans R2"); value: Calc.si(page.out * page.out / r2.value, "W") }
    }
}
