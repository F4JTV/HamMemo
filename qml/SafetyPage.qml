// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var duties: ({ ssb: 0.2, ssbp: 0.5, cw: 0.4, fm: 1 })
    readonly property real average: eirp.value * (duties[mode.current] ?? 1) * Math.min(1, isNaN(tx.parsed) ? 1 : tx.parsed / 100)
    readonly property real ground: reflect.current === "yes" ? 1.6 : 1
    readonly property real distance: Calc.safeDistance(average, f.value, ground)
    readonly property real nearField: Calc.wavelength(f.value) / (2 * Math.PI)
    onArgumentChanged: {
        const a = argument.split(";")
        if (a.length === 2 && Number(a[0]) > 0) {
            eirp.unitIndex = 2
            eirp.setValue(Number(a[0]))
            f.unitIndex = 1
            f.setValue(Number(a[1]))
        }
    }
    source: qsTr("Décret 2002-775, niveaux de référence du public (recommandation 1999/519/CE)")
    note: qsTr("d = √(30 · PIRE) / E, dans l'axe du rayonnement maximal. La PIRE est moyennée sur 6 minutes, comme le prévoit le texte. Les rapports cycliques sont des valeurs usuelles.")

    Fields {
        NumField { id: eirp; label: qsTr("PIRE en crête"); text: "500"; units: Units.watt; unitIndex: 2; positive: true }
        NumField { id: f; label: qsTr("Fréquence"); text: "145"; units: [Units.frequency[1], Units.frequency[2], Units.frequency[3]]; unitIndex: 1; positive: true }
        NumField { id: tx; label: qsTr("Temps d'émission sur 6 minutes"); text: "100"; unit: "%"; positive: true }
    }
    Txt { text: qsTr("Mode"); color: Theme.muted; font.pixelSize: Theme.small }
    Chips { id: mode; Layout.fillWidth: true; current: "fm"; model: [{ id: "fm", text: qsTr("FM, numérique : 100 %") }, { id: "cw", text: qsTr("CW : 40 %") }, { id: "ssbp", text: qsTr("BLU compressée : 50 %") }, { id: "ssb", text: qsTr("BLU : 20 %") }] }
    Txt { text: qsTr("Réflexion du sol, champ × 1,6"); color: Theme.muted; font.pixelSize: Theme.small }
    Chips { id: reflect; Layout.fillWidth: true; current: "yes"; model: [{ id: "yes", text: qsTr("Comptée, par prudence") }, { id: "no", text: qsTr("Ignorée") }] }
    Card {
        ResultRow { main: true; label: qsTr("Distance minimale du public"); value: Calc.si(page.distance, "m", 3) }
        ResultRow { label: qsTr("Champ limite à cette fréquence"); value: isNaN(Calc.fieldLimit(f.value)) ? "—" : qsTr("%1 V/m").arg(Calc.num(Calc.fieldLimit(f.value), 3)) }
        ResultRow { label: qsTr("PIRE moyenne"); value: Calc.si(page.average, "W") }
        ResultRow { label: qsTr("Champ à 10 m"); value: isNaN(page.average) ? "—" : qsTr("%1 V/m").arg(Calc.num(Calc.field(page.average, 10, page.ground), 3)) }
    }
    Notice {
        visible: page.distance < page.nearField
        kind: "bad"
        text: qsTr("À moins de %1 de l'antenne (λ / 2π), la formule de champ lointain ne s'applique pas : garder au moins cette distance ou mesurer.").arg(Calc.si(page.nearField, "m", 3))
    }
}
