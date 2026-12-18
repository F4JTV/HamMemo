// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real dbi: gain.unitIndex === 0 ? gain.parsed : gain.parsed + Calc.dipoleGain
    note: qsTr("dBi : gain par rapport à l'antenne isotrope. dBd : par rapport au dipôle demi-onde, qui a 2,15 dBi. Le cours de l'examen retient 2,14 dB, l'écart est sans conséquence. Le dBm est une puissance : il se combine au gain d'antenne pour donner une PIRE, sur la page PAR.")

    NumField { id: gain; label: qsTr("Gain de l'antenne"); text: "8"; units: [{ n: "dBi", f: 1 }, { n: "dBd", f: 1 }]; signed: true; Layout.maximumWidth: 340 }
    Card {
        ResultRow { main: true; label: gain.unitIndex === 0 ? qsTr("Par rapport au dipôle") : qsTr("Par rapport à l'isotrope")
            value: isNaN(page.dbi) ? "—" : gain.unitIndex === 0 ? qsTr("%1 dBd").arg(Calc.fixed(page.dbi - Calc.dipoleGain, 2)) : qsTr("%1 dBi").arg(Calc.fixed(page.dbi, 2)) }
        ResultRow { label: qsTr("Rapport de puissance / isotrope"); value: Calc.num(Calc.dbToPower(page.dbi)) }
        ResultRow { label: qsTr("Rapport de puissance / dipôle"); value: Calc.num(Calc.dbToPower(page.dbi - Calc.dipoleGain)) }
    }
    ActionButton { text: qsTr("Calculer une PAR"); onClicked: Shell.open("link", "") }
}
