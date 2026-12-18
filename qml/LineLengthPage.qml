// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var choices: [qsTr("Autre, à saisir")].concat(Database.cables.map(c => c.name))
    readonly property real wave: Calc.wavelength(f.value) * vf.parsed
    note: qsTr("Longueur physique = longueur électrique × coefficient de vélocité. Une ligne λ/4 transforme l'impédance (Zc² = Ze · Zs) ; une ligne λ/2 la recopie. Le coefficient réel varie de quelques pour cent : vérifier au VNA.")
    Fields {
        NumField { id: f; label: qsTr("Fréquence"); text: "145"; units: [Units.frequency[1], Units.frequency[2], Units.frequency[3]]; unitIndex: 1; positive: true }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 200
            spacing: 4
            Txt { text: qsTr("Câble"); color: Theme.muted; font.pixelSize: Theme.small }
            Picker { id: picker; Layout.fillWidth: true; model: page.choices; currentIndex: page.choices.indexOf("RG-59"); Accessible.name: qsTr("Câble")
                onActivated: index => { if (index > 0) vf.text = Calc.plain(Database.cable(page.choices[index]).vf) } }
        }
        NumField { id: vf; label: qsTr("Coefficient de vélocité"); text: "0,66"; positive: true; onEdited: picker.currentIndex = 0 }
        NumField { id: n; label: qsTr("Quarts d'onde"); text: "1"; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Longueur à couper"); value: Calc.si(page.wave / 4 * n.value, "m") }
        ResultRow { label: "λ / 4"; value: Calc.si(page.wave / 4, "m") }
        ResultRow { label: "λ / 2"; value: Calc.si(page.wave / 2, "m") }
        ResultRow { label: qsTr("λ dans le câble"); value: Calc.si(page.wave, "m") }
    }
    Card {
        title: qsTr("Transformateur quart d'onde")
        Fields {
            NumField { id: ze; label: qsTr("Impédance d'entrée"); text: "50"; unit: "Ω"; positive: true }
            NumField { id: zs; label: qsTr("Impédance de sortie"); text: "112,5"; unit: "Ω"; positive: true }
        }
        ResultRow { label: qsTr("Impédance de la ligne"); value: Calc.si(Calc.quarterWaveZ(ze.value, zs.value), "Ω") }
    }
}
