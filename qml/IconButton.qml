// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

AbstractButton {
    id: root

    property string iconName
    property color iconColor: Theme.ink
    property bool iconFilled: false

    implicitWidth: Theme.touch
    implicitHeight: Theme.touch
    Accessible.name: text
    ToolTip.visible: hovered && text.length > 0 && !Platform.mobile
    ToolTip.delay: 600
    ToolTip.text: text

    contentItem: Item {
        Icon {
            anchors.centerIn: parent
            name: root.iconName
            color: root.enabled ? root.iconColor : Theme.line
            filled: root.iconFilled
        }
    }
    background: Rectangle {
        radius: width / 2
        color: root.down ? Theme.line : root.hovered ? Theme.surfaceHigh : "transparent"
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.accent
    }
}
