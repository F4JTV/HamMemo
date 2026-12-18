// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real db: mode.current === "db" ? value.parsed : mode.current === "power" ? Calc.powerToDb(value.parsed) : Calc.voltageToDb(value.parsed)
    readonly property real ratioP: Calc.powerToDb(after.value / before.value)
    note: qsTr("Puissances : 10 · log(rapport). Tensions ou courants sous la même impédance : 20 · log(rapport).")

    Chips { id: mode; Layout.fillWidth: true; current: "db"
        model: [{ id: "db", text: qsTr("Décibels") }, { id: "power", text: qsTr("Rapport de puissances") }, { id: "voltage", text: qsTr("Rapport de tensions") }] }
    NumField { id: value; label: mode.current === "db" ? qsTr("Gain ou perte") : qsTr("Rapport sortie / entrée"); text: "6"; unit: mode.current === "db" ? "dB" : ""; signed: mode.current === "db"; positive: mode.current !== "db"; Layout.maximumWidth: 340 }
    Card {
        ResultRow { main: true; label: qsTr("En décibels"); value: isNaN(page.db) ? "—" : qsTr("%1 dB").arg(Calc.fixed(page.db, 2)) }
        ResultRow { label: qsTr("Rapport de puissances"); value: Calc.num(Calc.dbToPower(page.db)) }
        ResultRow { label: qsTr("Rapport de tensions"); value: Calc.num(Calc.dbToVoltage(page.db)) }
    }
    Card {
        title: qsTr("Entre deux puissances")
        Fields {
            NumField { id: before; label: qsTr("Entrée"); text: "5"; units: Units.watt; unitIndex: 2; positive: true }
            NumField { id: after; label: qsTr("Sortie"); text: "50"; units: Units.watt; unitIndex: 2; positive: true }
        }
        ResultRow { label: page.ratioP < 0 ? qsTr("Perte") : qsTr("Gain"); value: isNaN(page.ratioP) ? "—" : qsTr("%1 dB").arg(Calc.fixed(page.ratioP, 2)) }
    }
    GroupCard {
        title: qsTr("À connaître pour l'examen")
        Repeater {
            model: [["0 dB", "× 1"], ["3 dB", "× 2"], ["6 dB", "× 4"], ["7 dB", "× 5"], ["9 dB", "× 8"], ["10 dB", "× 10"], ["20 dB", "× 100"], ["-3 dB", "÷ 2"], ["-10 dB", "÷ 10"]]
            delegate: SheetRow { required property var modelData; required property int index; first: index === 0; row: modelData; layout: "mono" }
        }
    }
}
