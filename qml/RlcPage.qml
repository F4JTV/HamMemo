// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var result: Calc.rlc(f.value, isNaN(r.value) ? 0 : r.value, l.value, c.value)
    note: qsTr("Z = √(R² + (ZL - ZC)²). Déphasage positif : circuit inductif, la tension est en avance sur le courant. Laissez vide un élément absent.")
    Fields {
        NumField { id: f; label: qsTr("Fréquence"); text: "14"; units: Units.frequency; unitIndex: 2; positive: true }
        NumField { id: r; label: qsTr("Résistance R"); text: "100"; units: Units.ohm; unitIndex: 1 }
        NumField { id: l; label: qsTr("Bobine L"); text: "5,684"; units: Units.henry; unitIndex: 1; positive: true }
        NumField { id: c; label: qsTr("Condensateur C"); text: "3,789"; units: Units.farad; unitIndex: 1; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Impédance"); value: Calc.si(page.result.z, "Ω") }
        ResultRow { label: qsTr("Déphasage"); value: isNaN(page.result.phase) ? "—" : qsTr("%1°").arg(Calc.fixed(page.result.phase, 2)) }
        ResultRow { label: qsTr("Écriture complexe"); value: isNaN(page.result.x) ? "—" : qsTr("%1 %2 j%3 Ω").arg(Calc.num(isNaN(r.value) ? 0 : r.value)).arg(page.result.x < 0 ? "−" : "+").arg(Calc.num(Math.abs(page.result.x))) }
        ResultRow { label: "ZL"; value: Calc.si(page.result.xl, "Ω") }
        ResultRow { label: "ZC"; value: Calc.si(page.result.xc, "Ω") }
    }
}
