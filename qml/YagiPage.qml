// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var designs: Calc.yagis(f.value)
    readonly property var design: designs[["3", "5", "6", "12"].indexOf(count.current)]
    readonly property real longest: design.parts.length > 0 ? design.parts[0].length : 1
    note: qsTr("Longueurs valables pour des éléments cylindriques du diamètre indiqué, isolés ou fixés sans effet de la flèche. Un autre diamètre ou une flèche métallique traversante demande une correction. Le dipôle est une longueur de départ : le régler pour le meilleur ROS.")
    source: qsTr("National Bureau of Standards, Technical Note 688")
    NumField { id: f; label: qsTr("Fréquence"); text: "145"; units: [Units.frequency[2], Units.frequency[3]]; unitIndex: 0; positive: true; Layout.maximumWidth: 340 }
    Chips { id: count; Layout.fillWidth: true; current: "5"; model: [{ id: "3", text: qsTr("3 éléments") }, { id: "5", text: qsTr("5 éléments") }, { id: "6", text: qsTr("6 éléments") }, { id: "12", text: qsTr("12 éléments") }] }
    Card {
        visible: !isNaN(f.value)
        Item {
            Layout.fillWidth: true
            implicitHeight: 130
            Accessible.role: Accessible.Graphic
            Accessible.name: qsTr("Antenne vue de dessus, à l'échelle")
            Item {
                id: drawing
                readonly property real unit: Math.min((parent.width - 30) / Math.max(page.design.boom, 0.01), 118 / page.longest)
                anchors.centerIn: parent
                width: page.design.boom * unit
                height: 120
                Rectangle { y: 59; width: parent.width; height: 2; color: Theme.outline }
                Repeater {
                    model: page.design.parts
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        x: modelData.position * drawing.unit - 1
                        width: 3
                        height: modelData.length * drawing.unit
                        y: 60 - height / 2
                        color: index === 1 ? Theme.needle : Theme.ink
                    }
                }
            }
        }
        ResultRow { main: true; label: qsTr("Gain théorique"); value: qsTr("%1 dBd, %2 dBi").arg(Calc.fixed(page.design.gain, 1)).arg(Calc.fixed(page.design.gain + Calc.dipoleGain, 1)) }
        ResultRow { label: qsTr("Longueur de la flèche"); value: Calc.si(page.design.boom, "m") }
        ResultRow { label: qsTr("Diamètre des éléments"); value: Calc.si(page.design.diameter, "m", 3) }
    }
    GroupCard {
        visible: !isNaN(f.value)
        title: qsTr("Éléments : longueur, puis position depuis le réflecteur")
        Repeater {
            model: page.design.parts
            delegate: SheetRow {
                required property var modelData
                required property int index
                first: index === 0
                layout: "mono"
                leadWidth: 112 * Theme.scale
                row: [modelData.name, qsTr("%1 mm").arg(Calc.fixed(modelData.length * 1000, 0)), qsTr("à %1 mm").arg(Calc.fixed(modelData.position * 1000, 0))]
            }
        }
    }
}
