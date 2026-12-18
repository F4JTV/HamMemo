// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real henry: find.current === "l" ? Calc.resonanceL(f.value, c.value) : l.value
    readonly property real farad: find.current === "c" ? Calc.resonanceC(f.value, l.value) : c.value
    readonly property real hz: find.current === "f" ? Calc.resonanceF(l.value, c.value) : f.value
    readonly property var tuned: Calc.tuned(henry, farad, r.value)
    note: qsTr("Loi de Thomson : f = 1 / (2π · √(L · C)). Q = √(L / C) / R, où R est la résistance de perte en série ; bande passante B = f / Q ; impédance du bouchon Z = L / (R · C).")

    Txt { text: qsTr("Valeur cherchée"); color: Theme.muted; font.pixelSize: Theme.small }
    Chips { id: find; Layout.fillWidth: true; current: "f"; model: [{ id: "f", text: qsTr("Fréquence") }, { id: "l", text: qsTr("Bobine") }, { id: "c", text: qsTr("Condensateur") }] }
    Fields {
        NumField { id: f; visible: find.current !== "f"; label: qsTr("Fréquence"); text: "7,1"; units: Units.frequency; unitIndex: 2; positive: true }
        NumField { id: l; visible: find.current !== "l"; label: qsTr("Bobine L"); text: "12,6"; units: Units.henry; unitIndex: 1; positive: true }
        NumField { id: c; visible: find.current !== "c"; label: qsTr("Condensateur C"); text: "39,6"; units: Units.farad; unitIndex: 0; positive: true }
        NumField { id: r; label: qsTr("Résistance de perte, facultative"); units: Units.ohm; unitIndex: 1; positive: true }
    }
    Card {
        ResultRow { main: true; label: find.current === "f" ? qsTr("Fréquence de résonance") : find.current === "l" ? qsTr("Bobine") : qsTr("Condensateur")
            value: find.current === "f" ? Calc.si(page.hz, "Hz") : find.current === "l" ? Calc.si(page.henry, "H") : Calc.si(page.farad, "F") }
        ResultRow { label: qsTr("Réactance de chaque élément"); value: Calc.si(Calc.xl(page.hz, page.henry), "Ω") }
        ResultRow { visible: !isNaN(page.tuned.q); label: qsTr("Facteur Q"); value: Calc.num(page.tuned.q) }
        ResultRow { visible: !isNaN(page.tuned.q); label: qsTr("Bande passante à -3 dB"); value: Calc.si(page.tuned.bandwidth, "Hz") }
        ResultRow { visible: !isNaN(page.tuned.q); label: qsTr("Impédance du circuit bouchon"); value: Calc.si(page.tuned.z, "Ω") }
    }
}
