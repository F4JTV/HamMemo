// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

Rectangle {
    id: root

    property var sections: []
    property string current
    signal picked(string id)

    implicitWidth: 104
    color: Theme.surface

    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }

    ColumnLayout {
        anchors { fill: parent; topMargin: 14; bottomMargin: 12; rightMargin: 1 }
        spacing: 2

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 10
            text: "HamMemo"
            color: Theme.ink
            font.family: Theme.textFont
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }
        Repeater {
            model: root.sections
            delegate: NavItem {
                required property var modelData
                Layout.alignment: Qt.AlignHCenter
                text: modelData.text
                iconName: modelData.icon
                current: root.current === modelData.id
                onClicked: root.picked(modelData.id)
            }
        }
        Item { Layout.fillHeight: true }
        NavItem {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Chercher")
            iconName: "search"
            current: root.current === "search"
            onClicked: root.picked("search")
        }
        NavItem {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Réglages")
            iconName: "settings"
            current: root.current === "settings"
            onClicked: root.picked("settings")
        }
        UtcClock { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 8 }
    }
}
