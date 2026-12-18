// SPDX-License-Identifier: GPL-3.0-or-later
// Entry of a list: optional code on the left, title, second line, badge on the right.
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

AbstractButton {
    id: root

    property string lead
    property string title
    property string subtitle
    property string badge
    property bool selected: false
    property bool arrow: false
    property int leadWidth: 108 * Theme.scale

    readonly property bool stacked: lead.length > 0 && width - leadWidth < 250 * Theme.scale    // lead above the title

    implicitHeight: Math.max(52, (stacked ? leadText.implicitHeight + 2 : 0) + texts.implicitHeight + 18)
    Accessible.name: [lead, title, subtitle, badge].filter(t => t.length > 0).join(", ")

    contentItem: Item {
        Txt {
            id: leadText
            visible: root.lead.length > 0
            x: 14
            y: root.stacked ? 9 : (parent.height - implicitHeight) / 2
            width: root.stacked ? texts.width : root.leadWidth
            text: root.lead
            color: Theme.accent
            font.family: Theme.dataFont
            font.pixelSize: Theme.small
        }
        Column {
            id: texts
            x: root.lead.length > 0 && !root.stacked ? 26 + root.leadWidth : 14
            y: root.stacked ? leadText.y + leadText.implicitHeight + 2 : (parent.height - implicitHeight) / 2
            width: Math.max(40, side.x - x - 10)
            spacing: 1
            Txt {
                width: parent.width
                visible: text.length > 0
                text: root.title
                font.weight: root.selected ? Font.DemiBold : Font.Normal
            }
            Txt {
                width: parent.width
                visible: text.length > 0
                text: root.subtitle
                color: Theme.muted
                font.pixelSize: Theme.small
            }
        }
        Row {
            id: side
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 10
            Txt {
                visible: root.badge.length > 0
                text: root.badge
                color: Theme.muted
                font.pixelSize: Theme.small
                wrapMode: Text.NoWrap
            }
            Icon {
                visible: root.arrow
                name: "next"
                size: 16
                color: Theme.outline
            }
        }
    }
    background: Rectangle {
        color: root.selected ? Theme.accentSoft : root.down || root.hovered ? Theme.surfaceHigh : "transparent"
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.accent
    }
}
