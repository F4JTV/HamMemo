// SPDX-License-Identifier: GPL-3.0-or-later
// A sentence that matters: kind is info, good or bad. The icon doubles the colour.
import QtQuick
import QtQuick.Layouts
import HamMemo

Rectangle {
    id: root

    property string text
    property string kind: "info"
    readonly property color tint: kind === "good" ? Theme.good : kind === "bad" ? Theme.bad : Theme.muted

    Layout.fillWidth: true
    visible: text.length > 0
    implicitHeight: row.implicitHeight + 20
    radius: Theme.radius
    color: Theme.surface
    border.color: tint

    RowLayout {
        id: row
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
        spacing: 10
        Icon {
            visible: root.kind !== "info"
            name: root.kind === "good" ? "check" : "warning"
            size: 20
            color: root.tint
            Layout.alignment: Qt.AlignTop
        }
        Txt {
            Layout.fillWidth: true
            text: root.text
            font.pixelSize: Theme.small
        }
    }
}
