// SPDX-License-Identifier: GPL-3.0-or-later
// One line of a memo sheet: [lead, text, detail].
import QtQuick
import QtQuick.Layouts
import HamMemo

Rectangle {
    id: root

    property var row: []
    property string layout: "kv"            // kv, mono (text in the data font), formula (name above)
    property int leadWidth: 92
    property bool first: false
    property bool marked: false

    readonly property bool formula: layout === "formula"
    readonly property string lead: row[0] ?? ""
    readonly property string text: row[1] ?? ""
    readonly property string detail: row[2] ?? ""

    Layout.fillWidth: true
    implicitHeight: Math.max(texts.implicitHeight, leadText.visible ? leadText.implicitHeight : 0) + 18
    color: marked ? Theme.accentSoft : "transparent"
    Accessible.role: Accessible.StaticText
    Accessible.name: [lead, text, detail].filter(t => t.length > 0).join(", ")

    Rectangle {
        visible: !root.first
        x: 14
        width: parent.width - 28
        height: 1
        color: Theme.line
    }
    Txt {
        id: leadText
        visible: !root.formula
        x: 14
        y: 9
        width: root.leadWidth
        text: root.lead
        color: Theme.accent
        font.family: Theme.dataFont
        font.pixelSize: Theme.small
    }
    Column {
        id: texts
        x: root.formula ? 14 : 28 + root.leadWidth
        y: 9
        width: Math.max(40, root.width - x - 14)
        spacing: 2
        Txt {
            width: parent.width
            text: root.text
            color: root.formula ? Theme.muted : Theme.ink
            font.family: root.layout === "mono" ? Theme.dataFont : Theme.textFont
            font.pixelSize: root.formula ? Theme.small : Theme.body
        }
        Txt {
            visible: root.formula
            width: parent.width
            text: root.lead
            font.family: Theme.dataFont
        }
        Txt {
            visible: text.length > 0
            width: parent.width
            text: root.detail
            color: Theme.muted
            font.pixelSize: Theme.small
        }
    }
}
