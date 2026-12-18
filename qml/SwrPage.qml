// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real typed: kind.current === "power" ? reflected.value / forward.value * 100 : kind.current === "z" ? Math.max(zl.value / z0.value, z0.value / zl.value) : value.parsed
    readonly property var out: Calc.swr(kind.current === "power" ? "reflected" : kind.current === "z" ? "swr" : kind.current, typed)
    note: qsTr("ROS = (1 + ρ) / (1 - ρ) ; TOS = 100 · ρ. La puissance réfléchie n'est pas perdue : elle repart vers l'antenne, seules les pertes de la ligne augmentent.")
    Chips { id: kind; Layout.fillWidth: true; current: "swr"
        model: [{ id: "swr", text: "ROS" }, { id: "power", text: qsTr("Puissances") }, { id: "z", text: qsTr("Impédances") }, { id: "rl", text: qsTr("Return loss") }, { id: "rho", text: "ρ" }] }
    Fields {
        NumField { id: value; visible: ["swr", "rl", "rho"].indexOf(kind.current) >= 0; label: kind.current === "swr" ? qsTr("ROS, par exemple 1,5") : kind.current === "rl" ? qsTr("Return loss") : qsTr("Coefficient de réflexion, de 0 à 1"); text: "1,5"; unit: kind.current === "rl" ? "dB" : "" }
        NumField { id: forward; visible: kind.current === "power"; label: qsTr("Puissance directe"); text: "20"; units: Units.watt; unitIndex: 2; positive: true }
        NumField { id: reflected; visible: kind.current === "power"; label: qsTr("Puissance réfléchie"); text: "5"; units: Units.watt; unitIndex: 2 }
        NumField { id: z0; visible: kind.current === "z"; label: qsTr("Impédance de la ligne"); text: "50"; unit: "Ω"; positive: true }
        NumField { id: zl; visible: kind.current === "z"; label: qsTr("Charge, résistive"); text: "100"; unit: "Ω"; positive: true }
    }
    Card {
        ResultRow { main: true; label: "ROS"; value: isNaN(page.out.swr) ? "—" : qsTr("%1 : 1").arg(Calc.num(page.out.swr, 3)) }
        ResultRow { label: qsTr("Return loss"); value: isNaN(page.out.rl) ? (page.out.rho === 0 ? "∞" : "—") : qsTr("%1 dB").arg(Calc.fixed(page.out.rl, 1)) }
        ResultRow { label: qsTr("Coefficient de réflexion ρ"); value: Calc.num(page.out.rho, 3) }
        ResultRow { label: "TOS"; value: isNaN(page.out.rho) ? "—" : qsTr("%1 %").arg(Calc.num(page.out.rho * 100, 3)) }
        ResultRow { label: qsTr("Puissance réfléchie"); value: isNaN(page.out.reflected) ? "—" : qsTr("%1 %").arg(Calc.num(page.out.reflected, 3)) }
        ResultRow { label: qsTr("Perte de désadaptation"); value: isNaN(page.out.mismatch) ? "—" : qsTr("%1 dB").arg(Calc.fixed(page.out.mismatch, 2)) }
    }
    GroupCard {
        title: qsTr("Repères")
        Repeater {
            model: [1.1, 1.25, 1.5, 2, 3, 5, 10]
            delegate: SheetRow {
                required property real modelData
                required property int index
                readonly property var r: Calc.swr("swr", modelData)
                first: index === 0
                leadWidth: 74 * Theme.scale
                row: [Calc.num(modelData) + " : 1", qsTr("%1 % réfléchis, return loss %2 dB").arg(Calc.num(r.reflected, 3)).arg(Calc.fixed(r.rl, 1))]
            }
        }
    }
}
