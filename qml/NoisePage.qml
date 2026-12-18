// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real floorDbm: Calc.noiseFloor(nf.parsed, bw.value)
    readonly property real needed: floorDbm + snr.parsed
    note: qsTr("Plancher = -174 dBm/Hz + 10 · log(bande) + facteur de bruit, à 290 K. En HF, le bruit capté par l'antenne dépasse presque toujours celui du récepteur.")
    Chips { id: preset; Layout.fillWidth: true; current: "ssb"
        model: [{ id: "cw", text: qsTr("CW 500 Hz") }, { id: "ssb", text: qsTr("BLU 2,4 kHz") }, { id: "fm", text: qsTr("FM 12 kHz") }]
        onPicked: id => { bw.unitIndex = 0; bw.text = id === "cw" ? "500" : id === "ssb" ? "2400" : "12000" } }
    Fields {
        NumField { id: nf; label: qsTr("Facteur de bruit du récepteur"); text: "6"; unit: "dB" }
        NumField { id: bw; label: qsTr("Bande passante"); text: "2400"; units: [Units.frequency[0], Units.frequency[1]]; positive: true }
        NumField { id: snr; label: qsTr("Rapport signal sur bruit voulu"); text: "10"; unit: "dB"; signed: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Plancher de bruit"); value: isNaN(page.floorDbm) ? "—" : qsTr("%1 dBm").arg(Calc.fixed(page.floorDbm, 1)) }
        ResultRow { label: qsTr("Signal nécessaire"); value: isNaN(page.needed) ? "—" : qsTr("%1 dBm").arg(Calc.fixed(page.needed, 1)) }
        ResultRow { label: qsTr("Soit, sur 50 Ω"); value: Calc.si(Calc.wToV(Calc.dbmToW(page.needed), 50), "V", 3) }
        ResultRow { label: qsTr("Température de bruit"); value: isNaN(Calc.nfToKelvin(nf.parsed)) ? "—" : qsTr("%1 K").arg(Calc.num(Calc.nfToKelvin(nf.parsed), 3)) }
    }
}
