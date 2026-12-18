// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property bool rc: kind.current === "rc"
    readonly property real cut: rc ? Calc.rc(r.value, c.value) : Calc.rl(r.value, l.value)
    readonly property real tau: rc ? r.value * c.value : l.value / r.value
    note: qsTr("À la fréquence de coupure, le signal est atténué de 3 dB ; la pente est de 6 dB par octave. Après 5 constantes de temps, un condensateur est chargé à plus de 99 %.")
    Chips { id: kind; Layout.fillWidth: true; current: "rc"; model: [{ id: "rc", text: "RC" }, { id: "rl", text: "RL" }] }
    Fields {
        NumField { id: r; label: qsTr("Résistance"); text: "250"; units: Units.ohm; unitIndex: 1; positive: true }
        NumField { id: c; visible: page.rc; label: qsTr("Condensateur"); text: "400"; units: Units.farad; unitIndex: 0; positive: true }
        NumField { id: l; visible: !page.rc; label: qsTr("Bobine"); text: "10"; units: Units.henry; unitIndex: 1; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Fréquence de coupure"); value: Calc.si(page.cut, "Hz") }
        ResultRow { label: qsTr("Constante de temps"); value: Calc.si(page.tau, "s") }
        ResultRow { label: qsTr("Charge complète, 5 constantes de temps"); value: Calc.si(5 * page.tau, "s") }
    }
}
