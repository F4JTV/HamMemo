// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

AbstractButton {
    id: root

    property string iconName
    property bool current: false

    implicitHeight: 64
    implicitWidth: 92
    Accessible.role: Accessible.PageTab
    Accessible.name: text
    Accessible.selected: current

    contentItem: Item {
        Column {
            anchors.centerIn: parent
            spacing: 3
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 52
                height: 30
                radius: 15
                color: root.current ? Theme.accentSoft : root.hovered ? Theme.surfaceHigh : "transparent"
                Icon {
                    anchors.centerIn: parent
                    name: root.iconName
                    color: root.current ? Theme.accent : Theme.muted
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.text
                color: root.current ? Theme.accent : Theme.muted
                font.family: Theme.textFont
                font.pixelSize: 13
                font.weight: root.current ? Font.DemiBold : Font.Normal
            }
        }
    }
    background: Rectangle {
        color: "transparent"
        radius: Theme.radius
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.accent
    }
}
