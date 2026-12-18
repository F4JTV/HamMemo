// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var pi: Calc.pad(db.value, z.value, true)
    readonly property var tee: Calc.pad(db.value, z.value, false)
    readonly property real kept: Calc.dbToPower(-db.value)
    note: qsTr("Résistances non inductives (pas de bobinées). La puissance dissipée se répartit surtout sur les premières résistances côté émetteur.")
    Fields {
        NumField { id: db; label: qsTr("Atténuation"); text: "20"; unit: "dB"; positive: true }
        NumField { id: z; label: qsTr("Impédance"); text: "50"; unit: "Ω"; positive: true }
        NumField { id: w; label: qsTr("Puissance à l'entrée, facultative"); units: Units.watt; unitIndex: 2; positive: true }
    }
    Card {
        title: qsTr("En π")
        ResultRow { label: qsTr("Deux résistances vers la masse"); value: Calc.si(page.pi.side, "Ω") }
        ResultRow { label: qsTr("Résistance en série"); value: Calc.si(page.pi.middle, "Ω") }
    }
    Card {
        title: qsTr("En T")
        ResultRow { label: qsTr("Deux résistances en série"); value: Calc.si(page.tee.side, "Ω") }
        ResultRow { label: qsTr("Résistance vers la masse"); value: Calc.si(page.tee.middle, "Ω") }
    }
    Card {
        visible: !isNaN(w.value)
        ResultRow { label: qsTr("Puissance à la sortie"); value: Calc.si(w.value * page.kept, "W") }
        ResultRow { label: qsTr("Puissance dissipée au total"); value: Calc.si(w.value * (1 - page.kept), "W") }
        ResultRow { label: qsTr("Dont première résistance du π"); value: Calc.si(w.value * z.value / page.pi.side, "W") }
    }
}
