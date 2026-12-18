// SPDX-License-Identifier: GPL-3.0-or-later
// Title above a block of rows separated by thin lines.
import QtQuick
import QtQuick.Layouts
import HamMemo

ColumnLayout {
    id: root

    default property alias rows: list.data
    property string title
    property string note

    Layout.fillWidth: true
    spacing: 6

    Txt {
        visible: root.title.length > 0
        Layout.fillWidth: true
        text: root.title
        font.weight: Font.DemiBold
        color: Theme.accent
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    Txt {
        visible: root.note.length > 0
        Layout.fillWidth: true
        text: root.note
        font.pixelSize: Theme.small
        color: Theme.muted
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: list.implicitHeight + 2
        radius: Theme.radius
        color: Theme.surface
        border.color: Theme.line
        ColumnLayout {
            id: list
            x: 1
            y: 1
            width: parent.width - 2
            spacing: 0
        }
    }
}
