// SPDX-License-Identifier: GPL-3.0-or-later
// Band in the list: name, limits with the status letter of each part, maximum power.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

AbstractButton {
    id: root

    property var band
    property bool selected: false

    readonly property bool compact: width < 372 * Theme.scale     // limits under the name

    Layout.fillWidth: true
    implicitHeight: Math.max(54, parts.y + parts.implicitHeight + 14)
    Accessible.name: qsTr("Bande %1, %2, %3").arg(band.name).arg(band.limits).arg(band.power)

    contentItem: Item {
        Txt {
            id: name
            x: 14
            y: 15
            text: root.band.name
            font.weight: Font.DemiBold
            wrapMode: Text.NoWrap
        }
        Txt {
            id: power
            anchors { right: parent.right; rightMargin: 12 }
            y: 16
            text: root.band.powerShort
            color: Theme.muted
            font.pixelSize: Theme.small
            wrapMode: Text.NoWrap
        }
        Column {
            id: parts
            x: root.compact ? 14 : 14 + 72 * Theme.scale
            y: root.compact ? name.y + name.implicitHeight + 2 : 15
            width: parent.width - x - 12 - (root.compact ? 0 : 84 * Theme.scale)
            spacing: 4
            Repeater {
                model: root.band.segments
                delegate: Item {
                    id: part
                    required property var modelData
                    width: parts.width
                    height: Math.max(range.implicitHeight, badge.height)
                    Txt {
                        id: range
                        width: parent.width - badge.width - 8
                        text: part.modelData.range
                        font.family: Theme.dataFont
                        font.pixelSize: Theme.small
                    }
                    Rectangle {
                        id: badge
                        anchors.right: parent.right
                        width: 22 * Theme.scale
                        height: 20 * Theme.scale
                        radius: 4
                        color: "transparent"
                        border.color: Theme.outline
                        Text {
                            anchors.centerIn: parent
                            text: part.modelData.status
                            color: Theme.ink
                            font.family: Theme.dataFont
                            font.pixelSize: Theme.caption
                        }
                    }
                }
            }
        }
    }
    background: Rectangle {
        color: root.selected ? Theme.accentSoft : root.down || root.hovered ? Theme.surfaceHigh : "transparent"
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.accent
    }
}
