// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

AbstractButton {
    id: root

    property bool primary: false
    property string iconName
    readonly property color foreground: !enabled ? Theme.outline : primary ? Theme.accentInk : Theme.accent

    implicitHeight: Math.max(Theme.touch, label.implicitHeight + 16)
    implicitWidth: row.implicitWidth + 36

    contentItem: Item {
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Icon {
                visible: root.iconName.length > 0
                anchors.verticalCenter: parent.verticalCenter
                name: root.iconName
                size: 20
                color: root.foreground
            }
            Txt {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                text: root.text
                color: root.foreground
                font.weight: Font.DemiBold
                wrapMode: Text.NoWrap
            }
        }
    }
    background: Rectangle {
        radius: Theme.radius
        color: !root.enabled ? Theme.surfaceHigh
             : root.primary ? (root.down ? Qt.darker(Theme.accent, 1.15) : Theme.accent)
             : root.down || root.hovered ? Theme.surfaceHigh : "transparent"
        border.width: root.visualFocus ? 3 : root.primary ? 0 : 1
        border.color: root.visualFocus ? Theme.ink : Theme.outline
    }
}
