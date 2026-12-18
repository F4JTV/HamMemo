// SPDX-License-Identifier: GPL-3.0-or-later
// Memo sheet read from data/sheets.json, with a filter box when it is long.
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page

    property string sheetId
    readonly property var sheet: Database.sheet(sheetId)
    readonly property int rowCount: {
        let n = 0
        for (const s of sheet.sections ?? [])
            n += s.rows.length
        return n
    }
    readonly property string needle: filter.typed.trim().toLowerCase()

    source: sheet.source ?? ""

    function leadWidthFor(rows: var): int {
        let longest = 0
        for (const r of rows)
            longest = Math.max(longest, r[0].length)
        return Math.min(Math.max(longest * 0.66 * Theme.small + 4, 44), page.width * 0.36)
    }

    onArgumentChanged: if (argument.length > 0) reach.restart()
    Timer {
        id: reach                           // once the rows have their final height
        interval: 60
        onTriggered: page.showArgument()
    }
    function showArgument() {
        if (argument.length === 0)
            return
        for (let i = 0; i < blocks.count; ++i) {
            const item = blocks.itemAt(i)
            const row = item ? item.rowFor(argument) : null
            if (row) {
                reveal(row)
                return
            }
        }
    }

    Txt {
        visible: (page.sheet.intro ?? "").length > 0
        Layout.fillWidth: true
        text: page.sheet.intro ?? ""
    }
    InputBox {
        id: filter
        visible: page.rowCount > 24
        Layout.fillWidth: true
        mono: false
        placeholderText: qsTr("Filtrer cette fiche")
        Accessible.name: placeholderText
    }
    Repeater {
        id: blocks
        model: page.sheet.sections ?? []
        delegate: GroupCard {
            id: block
            required property var modelData
            readonly property var shown: page.needle.length === 0 ? modelData.rows
                : modelData.rows.filter(r => r.join(" ").toLowerCase().includes(page.needle))
            readonly property int leadWidth: page.leadWidthFor(modelData.rows)

            function rowFor(lead: string): Item {
                for (let i = 0; i < rows.count; ++i) {
                    if (rows.itemAt(i) && rows.itemAt(i).row[0] === lead)
                        return rows.itemAt(i)
                }
                return null
            }

            visible: shown.length > 0
            title: modelData.title
            note: page.needle.length === 0 ? (modelData.note ?? "") : ""
            Repeater {
                id: rows
                model: block.shown
                delegate: SheetRow {
                    required property var modelData
                    required property int index
                    row: modelData
                    layout: page.sheet.layout
                    leadWidth: block.leadWidth
                    first: index === 0
                    marked: page.argument.length > 0 && modelData[0] === page.argument
                }
            }
        }
    }
    Txt {
        visible: page.needle.length > 0 && blocks.count > 0 && !(page.sheet.sections ?? []).some(s => s.rows.some(r => r.join(" ").toLowerCase().includes(page.needle)))
        Layout.fillWidth: true
        text: qsTr("Aucune ligne ne contient « %1 ».").arg(filter.typed)
        color: Theme.muted
    }
}
