// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property bool vhf: range.current === "vhf"
    readonly property real dbm: kind.current === "s" ? Calc.sToDbm(Math.min(9, s.parsed), isNaN(over.parsed) ? 0 : over.parsed, vhf)
        : kind.current === "dbm" ? level.parsed : Calc.wToDbm(Calc.vToW(micro.parsed * 1e-6, 50))
    readonly property real volts: Calc.wToV(Calc.dbmToW(dbm), 50)
    note: qsTr("Définition de l'IARU Région 1, sur 50 Ω : un point S vaut 6 dB, S9 correspond à -73 dBm (50 µV) sous 30 MHz et à -93 dBm (5 µV) au-dessus. Un S-mètre réel s'en écarte souvent de plusieurs points.")

    Chips { id: range; Layout.fillWidth: true; current: "hf"; model: [{ id: "hf", text: qsTr("HF, sous 30 MHz") }, { id: "vhf", text: qsTr("VHF et au-dessus") }] }
    Chips { id: kind; Layout.fillWidth: true; current: "s"; model: [{ id: "s", text: qsTr("Points S") }, { id: "dbm", text: "dBm" }, { id: "uv", text: "µV" }] }
    Fields {
        NumField { id: s; visible: kind.current === "s"; label: qsTr("Points S, de 0 à 9"); text: "9" }
        NumField { id: over; visible: kind.current === "s"; label: qsTr("Au-dessus de S9"); text: "10"; unit: "dB" }
        NumField { id: level; visible: kind.current === "dbm"; label: qsTr("Niveau reçu"); text: "-85"; unit: "dBm"; signed: true }
        NumField { id: micro; visible: kind.current === "uv"; label: qsTr("Tension à l'entrée"); text: "50"; unit: "µV"; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("S-mètre"); value: Calc.dbmToS(page.dbm, page.vhf).text }
        ResultRow { label: qsTr("Niveau"); value: isNaN(page.dbm) ? "—" : qsTr("%1 dBm").arg(Calc.fixed(page.dbm, 1)) }
        ResultRow { label: qsTr("Tension sur 50 Ω"); value: Calc.si(page.volts, "V", 3) }
        ResultRow { label: qsTr("Puissance reçue"); value: Calc.si(Calc.dbmToW(page.dbm), "W", 3) }
    }
}
