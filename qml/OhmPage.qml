// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property int filled: [u, i, r, p].filter(f => !isNaN(f.value)).length
    readonly property var out: Calc.ohm(u.value, i.value, r.value, p.value)
    note: qsTr("U = R · I et P = U · I. Remplissez deux cases, les deux autres se calculent.")

    Fields {
        NumField { id: u; label: qsTr("Tension U"); text: "13,8"; units: Units.volt; unitIndex: 2; positive: true }
        NumField { id: i; label: qsTr("Courant I"); text: "20"; units: Units.ampere; unitIndex: 2; positive: true }
        NumField { id: r; label: qsTr("Résistance R"); units: Units.ohm; unitIndex: 1; positive: true }
        NumField { id: p; label: qsTr("Puissance P"); units: Units.watt; unitIndex: 2; positive: true }
    }
    Notice { text: page.filled > 2 ? qsTr("Gardez deux valeurs et videz les autres cases.") : page.filled < 2 ? qsTr("Il faut deux valeurs.") : ""; kind: page.filled > 2 ? "bad" : "info" }
    Card {
        visible: page.filled === 2
        ResultRow { label: qsTr("Tension"); value: Calc.si(page.out.u, "V") }
        ResultRow { label: qsTr("Courant"); value: Calc.si(page.out.i, "A") }
        ResultRow { label: qsTr("Résistance"); value: Calc.si(page.out.r, "Ω") }
        ResultRow { label: qsTr("Puissance"); value: Calc.si(page.out.p, "W") }
    }
}
