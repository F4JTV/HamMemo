// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var names: Database.toroids.map(t => t.name).concat([qsTr("Autre, AL à saisir")])
    readonly property bool custom: picker.currentIndex === names.length - 1
    readonly property real al: custom ? own.value : Database.toroids[picker.currentIndex].al
    readonly property bool byTurns: kind.current === "l"
    readonly property real exact: Calc.toroidN(target.value, al)
    readonly property real turns: byTurns ? Math.round(n.value) : Math.max(1, Math.round(exact))
    readonly property real henry: Calc.toroidL(turns, al)
    note: qsTr("L = AL · N², avec AL en nH par spire au carré. Chaque passage du fil dans le trou compte pour une spire. Tolérance : ± 5 % pour la poudre de fer (T), ± 20 à 25 % pour les ferrites (FT).")
    source: qsTr("Micrometals, Fair-Rite, valeurs typiques")
    Chips { id: kind; Layout.fillWidth: true; current: "n"; model: [{ id: "n", text: qsTr("Trouver les spires") }, { id: "l", text: qsTr("Trouver l'inductance") }] }
    Fields {
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 200
            Layout.alignment: Qt.AlignTop
            spacing: 4
            Txt { text: qsTr("Tore"); color: Theme.muted; font.pixelSize: Theme.small }
            Picker { id: picker; Layout.fillWidth: true; model: page.names; currentIndex: page.names.indexOf("T50-2"); Accessible.name: qsTr("Tore") }
        }
        NumField { id: own; visible: page.custom; label: "AL"; text: "100"; unit: "nH/N²"; positive: true }
        NumField { id: target; visible: !page.byTurns; label: qsTr("Inductance voulue"); text: "2,5"; units: Units.henry; unitIndex: 1; positive: true }
        NumField { id: n; visible: page.byTurns; label: qsTr("Nombre de spires"); text: "20"; positive: true }
        NumField { id: f; label: qsTr("Fréquence, facultative"); units: [Units.frequency[1], Units.frequency[2]]; unitIndex: 1; positive: true }
    }
    Card {
        ResultRow { main: true; label: page.byTurns ? qsTr("Inductance") : qsTr("Nombre de spires"); value: page.byTurns ? Calc.si(page.henry, "H") : Calc.num(page.turns) }
        ResultRow { visible: !page.byTurns; label: qsTr("Inductance avec ce nombre entier"); value: Calc.si(page.henry, "H") }
        ResultRow { label: "AL"; value: qsTr("%1 nH/N²").arg(Calc.num(page.al)) }
        ResultRow { visible: !isNaN(f.value); label: qsTr("Réactance"); value: Calc.si(Calc.xl(f.value, page.henry), "Ω") }
    }
}
