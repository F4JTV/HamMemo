// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property bool byTurns: kind.current === "l"
    readonly property real radiusCm: diameter.value * 100 / 2
    readonly property real lengthCm: length.value * 100
    readonly property real henry: byTurns ? Calc.coilL(n.value, radiusCm, lengthCm) : target.value
    readonly property real turns: byTurns ? n.value : Calc.coilN(target.value, radiusCm, lengthCm)
    note: qsTr("Bobine à une couche dans l'air, calculée comme une nappe de courant : L = µ0 · π · R² · N² · K / l, avec le coefficient de Nagaoka K exact. La formule de Wheeler, N² · R² / (22,86 · R + 25,4 · l) en µH et en cm, en donne une approximation à 1 % près. Le diamètre du fil et l'écart entre spires changent un peu la valeur réelle.")
    source: qsTr("Nagaoka (1909), intégrales elliptiques complètes")
    Chips { id: kind; Layout.fillWidth: true; current: "l"; model: [{ id: "l", text: qsTr("Trouver l'inductance") }, { id: "n", text: qsTr("Trouver les spires") }] }
    Fields {
        NumField { id: n; visible: page.byTurns; label: qsTr("Nombre de spires"); text: "75"; positive: true }
        NumField { id: target; visible: !page.byTurns; label: qsTr("Inductance voulue"); text: "10"; units: Units.henry; unitIndex: 1; positive: true }
        NumField { id: diameter; label: qsTr("Diamètre moyen"); text: "16"; units: [Units.metre[0], Units.metre[1]]; positive: true }
        NumField { id: length; label: qsTr("Longueur bobinée"); text: "50"; units: [Units.metre[0], Units.metre[1]]; positive: true }
        NumField { id: f; label: qsTr("Fréquence, facultative"); units: [Units.frequency[1], Units.frequency[2]]; unitIndex: 1; positive: true }
    }
    Card {
        ResultRow { main: true; label: page.byTurns ? qsTr("Inductance") : qsTr("Nombre de spires"); value: page.byTurns ? Calc.si(page.henry, "H") : Calc.num(page.turns, 3) }
        ResultRow { label: qsTr("Longueur de fil"); value: Calc.si(Math.hypot(Math.PI * diameter.value * page.turns, length.value), "m", 3) }
        ResultRow { label: qsTr("Pas des spires, donc diamètre maximal du fil"); value: Calc.si(length.value / page.turns, "m", 3) }
        ResultRow { visible: !isNaN(f.value); label: qsTr("Réactance"); value: Calc.si(Calc.xl(f.value, page.henry), "Ω") }
    }
}
