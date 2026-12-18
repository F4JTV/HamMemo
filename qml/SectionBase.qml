// SPDX-License-Identifier: GPL-3.0-or-later
// What AppView expects from a section.
import QtQuick

Item {
    property string sectionId
    property bool wide: false
    property bool detailOpen: false
    property string detailTitle
    property string favoriteId

    function openDetail(target: string, argument: string) {}
    function closeDetail() { detailOpen = false }
}
