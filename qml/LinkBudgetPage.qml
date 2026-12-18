// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real loss: Calc.freeSpaceLoss(km.value, f.value)
    readonly property real received: Calc.wToDbm(eirp.value) - loss + (isNaN(gain.parsed) ? 0 : gain.parsed) - (isNaN(rxLoss.parsed) ? 0 : rxLoss.parsed)
    readonly property bool vhf: f.value >= 30e6
    readonly property real margin: received - sensitivity.parsed
    readonly property real half: km.value / 2
    readonly property real horizon: Calc.horizon(h1.value, h2.value)
    readonly property real clearance: 0.6 * Calc.fresnel(f.value, half, half) + Calc.bulge(half, half)
    onArgumentChanged: {
        const a = argument.split(";")
        if (a.length === 2 && Number(a[0]) > 0) {
            eirp.unitIndex = 2
            eirp.setValue(Number(a[0]))
            f.unitIndex = 1
            f.setValue(Number(a[1]))
        }
    }
    note: qsTr("Propagation en espace libre, en vue directe : le relief, la végétation et les bâtiments ajoutent leurs propres pertes. Horizon calculé avec un rayon terrestre de 4/3. En HF, la propagation ionosphérique ne suit pas ce calcul.")

    Fields {
        NumField { id: eirp; label: qsTr("PIRE de l'émetteur"); text: "100"; units: Units.watt; unitIndex: 2; positive: true }
        NumField { id: f; label: qsTr("Fréquence"); text: "145"; units: [Units.frequency[1], Units.frequency[2], Units.frequency[3]]; unitIndex: 1; positive: true }
        NumField { id: km; label: qsTr("Distance"); text: "40"; unit: "km"; positive: true }
        NumField { id: gain; label: qsTr("Gain de l'antenne de réception"); text: "2,15"; unit: "dBi"; signed: true }
        NumField { id: rxLoss; label: qsTr("Pertes à la réception"); text: "1"; unit: "dB" }
        NumField { id: sensitivity; label: qsTr("Niveau nécessaire au récepteur"); text: "-120"; unit: "dBm"; signed: true }
        NumField { id: h1; label: qsTr("Hauteur de l'antenne d'émission"); text: "20"; unit: "m" }
        NumField { id: h2; label: qsTr("Hauteur de l'antenne de réception"); text: "10"; unit: "m" }
    }
    Card {
        ResultRow { main: true; label: qsTr("Niveau reçu"); value: isNaN(page.received) ? "—" : qsTr("%1 dBm, %2").arg(Calc.fixed(page.received, 1)).arg(Calc.dbmToS(page.received, page.vhf).text) }
        ResultRow { label: qsTr("Marge"); value: isNaN(page.margin) ? "—" : qsTr("%1 dB").arg(Calc.fixed(page.margin, 1)); valueColor: page.margin < 0 ? Theme.bad : Theme.good }
        ResultRow { label: qsTr("Affaiblissement en espace libre"); value: isNaN(page.loss) ? "—" : qsTr("%1 dB").arg(Calc.fixed(page.loss, 1)) }
        ResultRow { label: qsTr("Horizon radio"); value: isNaN(page.horizon) ? "—" : qsTr("%1 km").arg(Calc.fixed(page.horizon, 1)) }
        ResultRow { label: qsTr("Rayon de Fresnel à mi-parcours"); value: Calc.si(Calc.fresnel(f.value, page.half, page.half), "m", 3) }
        ResultRow { label: qsTr("Dégagement à mi-parcours"); detail: qsTr("60 % de Fresnel et courbure de la Terre"); value: Calc.si(page.clearance, "m", 3) }
    }
    Notice {
        visible: page.vhf && km.value > page.horizon
        kind: "bad"
        text: qsTr("La distance dépasse l'horizon radio (%1 km) : sans relief favorable, le niveau réel sera bien plus bas.").arg(Calc.fixed(page.horizon, 1))
    }
}
