// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var names: Database.cables.map(c => c.name)
    readonly property string cable: names[picker.currentIndex]
    readonly property real per100: Database.cableLoss(cable, f.value)
    readonly property real matched: per100 * length.value / 100
    readonly property real total: Calc.lineLoss(matched, isNaN(swr.parsed) ? 1 : swr.parsed)
    readonly property real kept: Calc.dbToPower(-total)
    source: Database.cableSource()
    note: qsTr("Le ROS est celui mesuré côté antenne : vu de l'émetteur, les pertes du câble le font paraître meilleur.")
    onArgumentChanged: if (names.indexOf(argument) >= 0) picker.currentIndex = names.indexOf(argument)
    Fields {
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 200
            spacing: 4
            Txt { text: qsTr("Câble"); color: Theme.muted; font.pixelSize: Theme.small }
            Picker { id: picker; Layout.fillWidth: true; model: page.names; currentIndex: page.names.indexOf("RG-213/U"); Accessible.name: qsTr("Câble") }
        }
        NumField { id: length; label: qsTr("Longueur"); text: "20"; unit: "m"; positive: true }
        NumField { id: f; label: qsTr("Fréquence"); text: "145"; units: [Units.frequency[1], Units.frequency[2], Units.frequency[3]]; unitIndex: 1; positive: true }
        NumField { id: swr; label: qsTr("ROS à l'antenne"); text: "1"; unit: ": 1" }
        NumField { id: w; label: qsTr("Puissance à l'entrée"); text: "50"; units: Units.watt; unitIndex: 2; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Perte totale"); value: isNaN(page.total) ? "—" : qsTr("%1 dB").arg(Calc.fixed(page.total, 2)) }
        ResultRow { label: qsTr("Dont perte due au ROS"); value: isNaN(page.total) ? "—" : qsTr("%1 dB").arg(Calc.fixed(page.total - page.matched, 2)) }
        ResultRow { label: qsTr("Atténuation du câble"); value: isNaN(page.per100) ? "—" : qsTr("%1 dB/100 m").arg(Calc.num(page.per100, 3)) }
        ResultRow { label: qsTr("Puissance à l'antenne"); value: Calc.si(w.value * page.kept, "W") }
        ResultRow { label: qsTr("Rendement de la ligne"); value: isNaN(page.kept) ? "—" : qsTr("%1 %").arg(Calc.num(page.kept * 100, 3)) }
    }
    GroupCard {
        title: qsTr("Même longueur, autres câbles")
        visible: !isNaN(page.matched)
        Repeater {
            model: Database.cables.filter(c => c.z === 50)
            delegate: SheetRow {
                required property var modelData
                required property int index
                readonly property real loss: Database.cableLoss(modelData.name, f.value) * length.value / 100
                first: index === 0
                marked: modelData.name === page.cable
                leadWidth: 116 * Theme.scale
                row: [modelData.name, qsTr("%1 dB, reste %2 %").arg(Calc.fixed(loss, 2)).arg(Calc.num(Calc.dbToPower(-loss) * 100, 2)), qsTr("ø %1 mm").arg(Calc.num(modelData.od))]
            }
        }
    }
}
