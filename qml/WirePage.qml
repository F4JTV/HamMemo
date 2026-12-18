// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var metals: [{ n: qsTr("Cuivre"), r: 1.7e-8, mu: 1 }, { n: qsTr("Cuivre écroui"), r: 1.8e-8, mu: 1 }, { n: qsTr("Aluminium"), r: 2.78e-8, mu: 1 }, { n: qsTr("Argent"), r: 1.6e-8, mu: 1 }, { n: qsTr("Laiton"), r: 5e-8, mu: 1 }, { n: qsTr("Bronze"), r: 5e-8, mu: 1 }]
    readonly property var metal: metals[picker.currentIndex]
    readonly property var out: Calc.wire(length.value, diameter.value, metal.r, f.value, metal.mu)
    note: qsTr("En haute fréquence, le courant ne circule que dans une fine couche en surface : δ = √(ρ / (π · f · µ)). Résistance en courant alternatif par la solution exacte (fonctions de Bessel) pour un fil rond, droit et isolé ; l'effet de proximité des spires n'est pas compté.")
    source: qsTr("Résistivités du cours F6GPX / F6KGL")
    Fields {
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 200
            spacing: 4
            Txt { text: qsTr("Métal"); color: Theme.muted; font.pixelSize: Theme.small }
            Picker { id: picker; Layout.fillWidth: true; model: page.metals; textRole: "n"; currentIndex: 1; Accessible.name: qsTr("Métal") }
        }
        NumField { id: length; label: qsTr("Longueur"); text: "3,76"; units: Units.metre; unitIndex: 2; positive: true }
        NumField { id: diameter; label: qsTr("Diamètre du fil"); text: "0,5"; units: Units.metre; unitIndex: 0; positive: true }
        NumField { id: f; label: qsTr("Fréquence, facultative"); text: "3,18"; units: Units.frequency; unitIndex: 2; positive: true }
    }
    Card {
        ResultRow { label: qsTr("Résistance en continu"); value: Calc.si(page.out.dc, "Ω") }
        ResultRow { visible: !isNaN(page.out.depth); label: qsTr("Épaisseur de peau"); value: Calc.si(page.out.depth, "m", 3) }
        ResultRow { visible: !isNaN(page.out.ac); main: true; label: qsTr("Résistance à cette fréquence"); value: Calc.si(page.out.ac, "Ω") }
    }
}
