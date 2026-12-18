// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

import QtQuick.Shapes
import HamMemo

// Small diagram with the same letters as the dimension list.
Item {
    id: root
    property string type: "dipole"
    property real angle: 120
    readonly property real rad: angle / 2 * Math.PI / 180
    readonly property var lines: {
        const s = 78 * Math.sin(rad), c = 78 * Math.cos(rad)
        switch (type) {
        case "dipole": return "M20 40 H136 M144 40 H260"
        case "vee": return `M${140 - 3 - s} ${18 + c} L137 18 M143 18 L${143 + s} ${18 + c}`
        case "vertical": return "M140 88 V18 M138 92 L84 118 M142 92 L196 118"
        case "fiveeighth": return "M140 94 V8 M138 98 L92 118 M142 98 L188 118"
        case "efhw": return "M50 58 L252 22 M50 64 V100"
        case "loop": return "M140 10 L206 112 H144 M136 112 H74 L140 10"
        case "quad": return "M70 22 H150 V104 H114 M106 104 H70 Z M172 14 H258 V108 H172 Z"
        }
        return "M134 116 V8 M148 116 V80 M134 116 H148"
    }
    readonly property var feed: ({ dipole: [140, 40], vee: [140, 18], vertical: [140, 90], fiveeighth: [140, 96], efhw: [50, 61], loop: [140, 112], quad: [110, 104], jpole: [141, 106] })[type]
    readonly property var marks: {
        const s = 78 * Math.sin(rad), c = 78 * Math.cos(rad)
        switch (type) {
        case "dipole": return [["A", 140, 62], ["B", 78, 24]]
        case "vee": return [["B", 140 - s / 2 - 12, 10 + c / 2], ["C", 140, Math.min(112, 34 + c)], ["D", 150 + s, Math.min(112, 34 + c)]]
        case "vertical": return [["A", 152, 52], ["B", 88, 100]]
        case "fiveeighth": return [["A", 152, 48], ["B", 96, 100]]
        case "efhw": return [["A", 150, 26], ["B", 62, 88]]
        case "loop": return [["B", 88, 56]]
        case "quad": return [["A", 110, 12], ["B", 214, 4], ["C", 161, 64]]
        }
        return [["A", 120, 60], ["B", 160, 98]]
    }
    implicitHeight: 136
    Accessible.role: Accessible.Graphic
    Accessible.name: qsTr("Schéma de l'antenne")

    Item {
        width: 280
        height: 130
        anchors.centerIn: parent
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeColor: Theme.ink
                strokeWidth: 2.4
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathSvg { path: root.lines }
            }
        }
        Rectangle { x: root.feed[0] - 4; y: root.feed[1] - 4; width: 8; height: 8; radius: 4; color: Theme.needle }
        Repeater {
            model: root.marks
            delegate: Text {
                required property var modelData
                x: modelData[1] - width / 2
                y: modelData[2] - height / 2
                text: modelData[0]
                color: Theme.accent
                font.family: Theme.dataFont
                font.pixelSize: 15
            }
        }
    }
}
