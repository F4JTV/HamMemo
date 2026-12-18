// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real rms: kind.current === "rms" ? v.value : kind.current === "peak" ? v.value / Math.SQRT2 : kind.current === "pp" ? v.value / (2 * Math.SQRT2) : Calc.wToV(w.value, ohms.value)
    note: qsTr("Pour un signal sinusoïdal pur. En BLU, la puissance en crête de modulation (PEP) se calcule avec la tension crête relevée au sommet de l'enveloppe.")
    Chips { id: kind; Layout.fillWidth: true; current: "pp"; model: [{ id: "pp", text: qsTr("Crête à crête") }, { id: "peak", text: qsTr("Crête") }, { id: "rms", text: qsTr("Efficace") }, { id: "w", text: qsTr("Puissance") }] }
    Fields {
        NumField { id: v; visible: kind.current !== "w"; label: qsTr("Tension"); text: "200"; units: Units.volt; unitIndex: 2; positive: true }
        NumField { id: w; visible: kind.current === "w"; label: qsTr("Puissance"); text: "100"; units: Units.watt; unitIndex: 2; positive: true }
        NumField { id: ohms; label: qsTr("Charge"); text: "50"; unit: "Ω"; positive: true }
    }
    Card {
        ResultRow { label: qsTr("Tension efficace"); value: Calc.si(page.rms, "V") }
        ResultRow { label: qsTr("Tension crête"); value: Calc.si(page.rms * Math.SQRT2, "V") }
        ResultRow { label: qsTr("Tension crête à crête"); value: Calc.si(page.rms * 2 * Math.SQRT2, "V") }
        ResultRow { label: qsTr("Puissance dans la charge"); value: Calc.si(Calc.vToW(page.rms, ohms.value), "W") }
        ResultRow { label: qsTr("Courant efficace"); value: Calc.si(page.rms / ohms.value, "A") }
    }
}
