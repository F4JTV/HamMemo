// SPDX-License-Identifier: GPL-3.0-or-later
// Memo and converter sections: the list comes from data/pages.json.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

SplitSection {
    id: root

    readonly property var groups: Database.pagesIn(sectionId)
    property string currentId

    function openDetail(target: string, argument: string) {
        const page = Database.page(target)
        currentId = target
        if (page.sheet)
            showPage(Qt.resolvedUrl("SheetPage.qml"), { sheetId: page.sheet, argument: argument }, page.title, target)
        else
            showPage(Qt.resolvedUrl(page.qml + ".qml"), target === "digital" || target === "activity" ? { pageId: target, argument: argument } : { argument: argument }, page.title, target)
    }

    // A wide window always shows a page.
    function fill() {
        if (wide && currentId.length === 0 && groups.length > 0) {
            openDetail(groups[0].pages[0].id, "")
            detailOpen = false
        }
    }
    onWideChanged: fill()
    Component.onCompleted: Qt.callLater(fill)

    index: PageScroll {
        id: list
        Repeater {
            model: root.groups
            delegate: GroupCard {
                id: group
                required property var modelData
                title: modelData.group
                Repeater {
                    model: group.modelData.pages
                    delegate: ListRow {
                        required property var modelData
                        Layout.fillWidth: true
                        title: modelData.title
                        arrow: !root.wide
                        selected: root.wide && root.currentId === modelData.id
                        onClicked: root.openDetail(modelData.id, "")
                    }
                }
            }
        }
    }
}
