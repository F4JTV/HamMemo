// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

Rectangle {
    id: root

    property string title
    property bool backVisible: false
    property string favoriteId
    signal back()
    signal search()
    signal settings()

    implicitHeight: 58
    color: Theme.surface

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }

    RowLayout {
        anchors { fill: parent; leftMargin: root.backVisible ? 4 : 16; rightMargin: 4 }
        spacing: 0
        IconButton {
            visible: root.backVisible
            text: qsTr("Retour")
            iconName: "back"
            onClicked: root.back()
        }
        Txt {
            Layout.fillWidth: true
            text: root.title
            font.pixelSize: Theme.title
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        UtcClock { visible: !root.backVisible; Layout.rightMargin: 4 }
        FavoriteButton { pageId: root.favoriteId; visible: root.favoriteId.length > 0 }
        IconButton {
            text: qsTr("Chercher")
            iconName: "search"
            onClicked: root.search()
        }
        IconButton {
            visible: !root.backVisible
            text: qsTr("Réglages")
            iconName: "settings"
            onClicked: root.settings()
        }
    }
}
