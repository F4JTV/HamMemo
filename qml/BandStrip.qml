// SPDX-License-Identifier: GPL-3.0-or-later
// A band drawn to scale: one block per band plan segment, graduations, centres of activity
// and the needle of the frequency being looked at.
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

Item {
    id: root

    property var segments: []               // from Database.plan()
    property real from: 0
    property real to: 1
    property real needle: NaN
    property int selected: -1

    signal picked(int index)

    readonly property real span: Math.max(1, to - from)
    readonly property real tickStep: {
        const wanted = span / Math.max(2, Math.floor(width / (78 * Theme.scale)))
        const p = Math.pow(10, Math.floor(Math.log10(wanted)))
        for (const m of [1, 2, 5, 10]) {
            if (m * p >= wanted) return m * p
        }
        return 10 * p
    }
    readonly property real tickUnit: from < 1e6 ? 1e3 : from < 1e10 ? 1e6 : 1e9

    function xOf(hz: real): real { return (hz - from) / span * width }

    implicitHeight: 104
    Accessible.role: Accessible.Graphic
    Accessible.name: qsTr("Plan de bande à l'échelle")

    Rectangle {
        id: track
        y: 22
        width: parent.width
        height: 42
        radius: 4
        color: Theme.surfaceHigh
        clip: true

        Repeater {
            model: root.segments
            delegate: Rectangle {
                id: block
                required property int index
                required property var modelData
                readonly property real x1: Math.max(0, root.xOf(modelData.a))
                readonly property real x2: Math.min(root.width, root.xOf(modelData.b))
                x: x1
                width: Math.max(1, x2 - x1 - 1)
                height: track.height
                visible: x2 > x1
                color: Theme.planColor(modelData.cat)
                opacity: root.selected < 0 || root.selected === index ? 1 : 0.35

                Text {
                    anchors.centerIn: parent
                    visible: implicitWidth < block.width - 6
                    text: block.modelData.catName
                    color: Theme.dark ? "#0E1817" : "#FFFFFF"
                    font.family: Theme.textFont
                    font.pixelSize: Theme.caption
                    font.weight: Font.DemiBold
                }
                TapHandler {
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: root.picked(block.index)
                }
            }
        }
    }

    // Graduations, like a tuning dial
    Repeater {
        model: {
            const list = []
            for (let k = Math.ceil(root.from / root.tickStep - 1e-9); k * root.tickStep <= root.to + 1 && list.length < 60; ++k)
                list.push(k * root.tickStep)
            return list
        }
        delegate: Item {
            id: tick
            required property var modelData
            x: root.xOf(modelData)
            y: track.y + track.height
            Rectangle { x: -0.5; width: 1; height: 8; color: Theme.outline }
            Text {
                readonly property real decimals: Math.max(0, Math.ceil(-Math.log10(root.tickStep / root.tickUnit) - 1e-9))
                y: 11
                x: Math.max(-tick.x, Math.min(root.width - tick.x - width, -width / 2))
                text: Calc.fixed(tick.modelData / root.tickUnit, decimals)
                color: Theme.muted
                font.family: Theme.dataFont
                font.pixelSize: Theme.caption - 1
            }
        }
    }

    // Centres of activity
    Repeater {
        model: {
            const list = []
            for (const s of root.segments) {
                for (const c of s.centres)
                    list.push(c.hz)
            }
            return list
        }
        delegate: Rectangle {
            required property var modelData
            x: root.xOf(modelData) - 3
            y: track.y - 9
            width: 6
            height: 6
            radius: 3
            color: Theme.muted
            visible: modelData >= root.from && modelData <= root.to
        }
    }

    Item {
        id: pointer
        visible: !isNaN(root.needle) && root.needle >= root.from && root.needle <= root.to
        x: root.xOf(root.needle)
        Rectangle { x: -1; y: 2; width: 3; height: track.y + track.height + 6; color: Theme.needle; radius: 1 }
        Rectangle { x: -5; y: 0; width: 11; height: 11; radius: 5.5; color: Theme.needle }
    }
}
