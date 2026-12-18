// SPDX-License-Identifier: GPL-3.0-or-later
// Drop-down list in the theme colours.
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

ComboBox {
    id: root

    implicitHeight: Theme.touch
    implicitWidth: 120
    font.family: Theme.textFont
    font.pixelSize: Theme.body

    contentItem: Txt {
        leftPadding: 12
        rightPadding: 30
        text: root.displayText
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
        font: root.font
    }
    indicator: Icon {
        x: root.width - width - 10
        anchors.verticalCenter: parent.verticalCenter
        name: "down"
        size: 16
        color: Theme.muted
    }
    background: Rectangle {
        radius: Theme.radius
        color: root.down || root.hovered ? Theme.surfaceHigh : Theme.surface
        border.width: root.visualFocus ? 2 : 1
        border.color: root.visualFocus ? Theme.accent : Theme.outline
    }
    delegate: ItemDelegate {
        id: entry
        required property int index
        required property var modelData
        width: ListView.view ? ListView.view.width : 0
        height: Math.max(Theme.touch, entryText.implicitHeight + 12)
        highlighted: root.highlightedIndex === index
        contentItem: Txt {
            id: entryText
            text: root.textRole ? entry.modelData[root.textRole] : entry.modelData
            verticalAlignment: Text.AlignVCenter
            font.weight: root.currentIndex === entry.index ? Font.DemiBold : Font.Normal
        }
        background: Rectangle { color: entry.highlighted ? Theme.surfaceHigh : "transparent" }
    }
    popup: Popup {
        y: root.height + 4
        width: Math.max(root.width, 150)
        height: Math.min(contentItem.implicitHeight + 12, (root.Window.window ? root.Window.window.height : 600) * 0.6)
        padding: 6
        margins: 8
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            ScrollBar.vertical: ScrollBar {}
        }
        background: Rectangle {
            radius: Theme.radius
            color: Theme.surface
            border.color: Theme.outline
        }
    }
}
