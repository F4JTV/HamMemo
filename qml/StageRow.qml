// SPDX-License-Identifier: GPL-3.0-or-later
// Step of a level chain: what changes on the way, then the level reached.
import QtQuick
import QtQuick.Layouts
import HamMemo

Item {
    id: root

    property string name
    property string watts
    property string level
    property string change
    property string how
    property bool loss: false
    property bool strong: false
    property bool first: false
    property bool last: false

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight
    Accessible.role: Accessible.StaticText
    Accessible.name: [change, how, name, watts, level].filter(t => t.length > 0).join(", ")

    Rectangle {
        x: 7
        width: 2
        y: root.first ? dotAnchor.y + 10 : 0
        height: root.last ? dotAnchor.y + 10 : root.height - y
        color: Theme.line
    }
    Rectangle {
        x: 2
        y: dotAnchor.y + 4
        width: 12
        height: 12
        radius: 6
        color: root.strong ? Theme.accent : Theme.surface
        border.width: 2
        border.color: Theme.accent
    }
    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; leftMargin: 28 }
        spacing: 0
        Txt {
            visible: root.change.length > 0
            Layout.fillWidth: true
            Layout.topMargin: 4
            Layout.bottomMargin: 8
            text: root.how.length > 0 ? root.change + "  (" + root.how + ")" : root.change
            color: root.loss ? Theme.bad : Theme.muted
            font.pixelSize: Theme.small
        }
        GridLayout {
            id: dotAnchor
            Layout.fillWidth: true
            Layout.bottomMargin: 10
            columns: root.width < 430 * Theme.scale ? 2 : 3
            columnSpacing: 12
            rowSpacing: 0
            Txt {
                Layout.fillWidth: true
                text: root.name
                font.weight: root.strong ? Font.DemiBold : Font.Normal
            }
            Txt {
                Layout.alignment: Qt.AlignRight
                text: root.watts
                font.family: Theme.dataFont
                font.pixelSize: root.strong ? Theme.title : Theme.body
                color: root.strong ? Theme.accent : Theme.ink
                wrapMode: Text.NoWrap
            }
            Txt {
                Layout.alignment: Qt.AlignRight
                Layout.columnSpan: dotAnchor.columns === 2 ? 2 : 1
                Layout.preferredWidth: dotAnchor.columns === 3 ? 96 * Theme.scale : -1
                horizontalAlignment: Text.AlignRight
                text: root.level
                font.family: Theme.dataFont
                font.pixelSize: Theme.small
                color: Theme.muted
                wrapMode: Text.NoWrap
            }
        }
    }
}
