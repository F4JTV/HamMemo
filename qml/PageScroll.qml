// SPDX-License-Identifier: GPL-3.0-or-later
// Scrolling page with a readable column width. Base of every memo and calculator page.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

Flickable {
    id: root

    default property alias content: body.data
    property string argument                // what the page was opened for (search hit, frequency...)
    property string note
    property string source
    property alias spacing: body.spacing

    contentWidth: width
    contentHeight: column.implicitHeight + 2 * Theme.pad
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    ScrollBar.vertical: ScrollBar {}

    // Scrolls just enough to show an item of the page.
    function reveal(item: Item) {
        const y = item.mapToItem(column, 0, 0).y + Theme.pad
        contentY = Math.max(0, Math.min(y - 80, contentHeight - height))
    }

    ColumnLayout {
        id: column
        x: Theme.pad
        y: Theme.pad
        width: Math.min(root.width - 2 * Theme.pad, Theme.columnWidth)
        spacing: Theme.pad

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: Theme.pad
        }
        Txt {
            visible: root.note.length > 0
            Layout.fillWidth: true
            text: root.note
            color: Theme.muted
            font.pixelSize: Theme.small
        }
        Txt {
            visible: root.source.length > 0
            Layout.fillWidth: true
            text: qsTr("Source : %1").arg(root.source)
            color: Theme.muted
            font.pixelSize: Theme.caption
        }
    }
}
