// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import HamMemo

Column {
    id: root

    property date now: new Date()

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTr("Heure UTC %1").arg(time.text)

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible && Qt.application.state === Qt.ApplicationActive
        onTriggered: root.now = new Date()
    }
    Text {
        id: time
        anchors.horizontalCenter: parent.horizontalCenter
        text: Calc.utcTime(root.now.getTime(), false)
        color: Theme.ink
        font.family: Theme.dataFont
        font.pixelSize: 15
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "UTC"
        color: Theme.muted
        font.family: Theme.textFont
        font.pixelSize: 11
    }
}
