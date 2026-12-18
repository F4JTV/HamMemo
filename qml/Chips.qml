// SPDX-License-Identifier: GPL-3.0-or-later
// One choice among a few, all visible. model: [{id, text}].
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

Flow {
    id: root

    property var model: []
    property string current

    signal picked(string id)

    spacing: 8

    Repeater {
        model: root.model
        delegate: AbstractButton {
            id: chip
            required property var modelData
            readonly property bool selected: root.current === modelData.id

            implicitHeight: Math.max(40, chipText.implicitHeight + 14)
            implicitWidth: chipText.implicitWidth + 28
            checkable: true
            checked: selected
            autoExclusive: false
            text: modelData.text
            Accessible.role: Accessible.RadioButton
            Accessible.checked: selected
            onClicked: {
                root.current = modelData.id
                root.picked(modelData.id)
            }

            contentItem: Txt {
                id: chipText
                text: chip.text
                wrapMode: Text.NoWrap
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: chip.selected ? Theme.accentInk : Theme.ink
                font.weight: chip.selected ? Font.DemiBold : Font.Normal
            }
            background: Rectangle {
                radius: height / 2
                color: chip.selected ? Theme.accent : chip.hovered ? Theme.surfaceHigh : Theme.surface
                border.width: chip.visualFocus ? 2 : 1
                border.color: chip.visualFocus ? Theme.ink : chip.selected ? Theme.accent : Theme.outline
            }
        }
    }
}
