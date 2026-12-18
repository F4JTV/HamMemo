// SPDX-License-Identifier: GPL-3.0-or-later
// Index on the left, page on the right. On a phone, one at a time.
import QtQuick
import HamMemo

SectionBase {
    id: root

    property Component index
    property int indexWidth: 340

    function showPage(url: url, properties: var, title: string, favorite: string) {
        detailTitle = title
        favoriteId = favorite
        detailLoader.setSource(url, properties)
        detailOpen = true
    }

    Loader {
        id: indexLoader
        visible: root.wide || !root.detailOpen
        width: root.wide ? root.indexWidth : root.width
        height: root.height
        sourceComponent: root.index
    }
    Rectangle {
        visible: root.wide
        x: root.indexWidth
        width: 1
        height: root.height
        color: Theme.line
    }
    Item {
        visible: root.wide || root.detailOpen
        x: root.wide ? root.indexWidth + 1 : 0
        width: root.width - x
        height: root.height

        Item {
            id: header
            visible: root.wide
            width: parent.width
            height: visible ? 58 * Theme.scale : 0
            Txt {
                id: title
                x: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 4
                width: Math.min(implicitWidth, parent.width - 90)
                text: root.detailTitle
                font.pixelSize: Theme.display
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            FavoriteButton {
                anchors { left: title.right; leftMargin: 6; verticalCenter: title.verticalCenter }
                pageId: root.favoriteId
            }
        }
        Loader {
            id: detailLoader
            anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        }
    }
}
