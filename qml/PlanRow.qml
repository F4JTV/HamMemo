// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

AbstractButton {
    id: root

    property var segment
    property bool first: false
    property bool selected: false

    Layout.fillWidth: true
    implicitHeight: content.implicitHeight + 18
    opacity: segment.outside ? 0.5 : 1
    Accessible.name: qsTr("%1, %2, %3").arg(segment.range).arg(segment.catName).arg(segment.use)

    contentItem: Item {
        Rectangle {
            x: 14
            y: 9
            width: 6
            height: parent.height - 18
            radius: 3
            color: Theme.planColor(root.segment.cat)
        }
        Column {
            id: content
            x: 32
            y: 9
            width: Math.max(40, parent.width - x - 14)
            spacing: 2
            Item {
                width: parent.width
                height: rangeText.implicitHeight
                Txt {
                    id: rangeText
                    width: parent.width - bandwidth.implicitWidth - 12
                    text: root.segment.range
                    font.family: Theme.dataFont
                    font.pixelSize: Theme.small
                }
                Txt {
                    id: bandwidth
                    anchors.right: parent.right
                    text: root.segment.bw
                    color: Theme.muted
                    font.pixelSize: Theme.small
                    wrapMode: Text.NoWrap
                }
            }
            Txt {
                width: parent.width
                text: root.segment.use + (root.segment.outside ? qsTr(" (hors attribution)") : "")
            }
            Repeater {
                model: root.segment.centres
                delegate: Txt {
                    required property var modelData
                    width: content.width
                    text: modelData.label + " : " + modelData.text
                    color: Theme.muted
                    font.pixelSize: Theme.small
                }
            }
        }
    }
    background: Rectangle {
        color: root.selected ? Theme.accentSoft : root.hovered ? Theme.surfaceHigh : "transparent"
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.accent
        Rectangle { visible: !root.first; x: 14; width: parent.width - 28; height: 1; color: Theme.line }
    }
}
