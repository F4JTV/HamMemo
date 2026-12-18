// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import HamMemo

IconButton {
    id: root

    property string pageId
    readonly property bool favorite: UserStore.favorites.indexOf(pageId) >= 0

    visible: pageId.length > 0
    text: favorite ? qsTr("Retirer des favoris") : qsTr("Ajouter aux favoris")
    iconName: "star"
    iconFilled: favorite
    iconColor: favorite ? Theme.accent : Theme.muted
    onClicked: UserStore.toggleFavorite(pageId)
}
