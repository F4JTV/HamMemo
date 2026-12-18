// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

Rectangle {
    id: root

    property var sections: []
    property string current
    signal picked(string id)

    implicitHeight: 66
    color: Theme.surface

    Rectangle { width: parent.width; height: 1; color: Theme.line }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Repeater {
            model: root.sections
            delegate: NavItem {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 60
                text: modelData.text
                iconName: modelData.icon
                current: root.current === modelData.id
                onClicked: root.picked(modelData.id)
            }
        }
    }
}
