// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

Rectangle {
    id: root

    default property alias content: column.data
    property string title
    property int padding: Theme.pad
    property alias spacing: column.spacing

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 2 * padding
    implicitWidth: column.implicitWidth + 2 * padding
    radius: Theme.radius
    color: Theme.surface
    border.color: Theme.line

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: root.padding }
        spacing: Theme.gap
        Txt {
            visible: root.title.length > 0
            Layout.fillWidth: true
            text: root.title
            font.weight: Font.DemiBold
            color: Theme.accent
        }
    }
}
