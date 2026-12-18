// SPDX-License-Identifier: GPL-3.0-or-later
// Short message at the bottom, with an optional undo.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

Rectangle {
    id: root

    property var undo: null

    function show(text: string, undoAction: var) {
        message.text = text
        undo = undoAction
        opacity = 1
        timer.restart()
    }

    z: 10
    width: Math.min(row.implicitWidth + 32, (parent ? parent.width : 400) - 32)
    height: Math.max(48, message.implicitHeight + 20)
    radius: Theme.radius
    color: Theme.ink
    opacity: 0
    visible: opacity > 0
    Behavior on opacity { OpacityAnimator { duration: 150 } }
    Accessible.role: Accessible.AlertMessage
    Accessible.name: message.text

    Timer {
        id: timer
        interval: root.undo ? 7000 : 2200
        onTriggered: root.opacity = 0
    }
    RowLayout {
        id: row
        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
        spacing: 16
        Txt {
            id: message
            Layout.fillWidth: true
            color: Theme.background
            font.pixelSize: Theme.small
            maximumLineCount: 3
            elide: Text.ElideRight
        }
        AbstractButton {
            visible: !!root.undo
            implicitHeight: 40
            implicitWidth: undoText.implicitWidth + 8
            text: qsTr("Annuler")
            onClicked: {
                root.undo()
                root.opacity = 0
            }
            contentItem: Txt {
                id: undoText
                text: qsTr("Annuler")
                color: Theme.dark ? "#0B6355" : "#F2B84B"
                font.weight: Font.DemiBold
                wrapMode: Text.NoWrap
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
