// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property bool capacitor: kind.current === "c"
    readonly property string unit: kind.current === "r" ? "Ω" : capacitor ? "F" : "H"
    readonly property var list: kind.current === "r" ? Units.ohm : capacitor ? Units.farad : Units.henry
    readonly property var values: {
        const v = []
        for (let k = 0; k < fields.count; ++k) {
            const f = fields.itemAt(k) as NumField
            if (f && !isNaN(f.value) && f.value > 0)
                v.push(f.value)
        }
        return v
    }
    readonly property real added: Calc.series(values)
    readonly property real reciprocal: Calc.parallel(values)
    note: qsTr("Résistances et bobines s'ajoutent en série ; les condensateurs s'ajoutent en parallèle. Bobines supposées sans couplage.")

    Chips { id: kind; Layout.fillWidth: true; current: "r"; model: [{ id: "r", text: qsTr("Résistances") }, { id: "c", text: qsTr("Condensateurs") }, { id: "l", text: qsTr("Bobines") }] }
    Fields {
        Repeater {
            id: fields
            model: 6
            delegate: NumField {
                required property int index
                label: qsTr("Valeur %1").arg(index + 1)
                text: index === 0 ? "100" : index === 1 ? "220" : ""
                units: page.list
                unitIndex: 1
                positive: true
            }
        }
    }
    Card {
        ResultRow { main: true; label: qsTr("En série"); value: Calc.si(page.capacitor ? page.reciprocal : page.added, page.unit) }
        ResultRow { main: true; label: qsTr("En parallèle"); value: Calc.si(page.capacitor ? page.added : page.reciprocal, page.unit) }
    }
}
