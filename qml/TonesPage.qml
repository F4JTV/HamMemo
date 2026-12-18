// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    source: Database.tones.source
    note: qsTr("Le code DCS inversé (noté I ou R) n'ouvre pas un relais réglé en normal (N).")
    component Grid: Flow {
        id: grid
        property var values: []
        property var isMarked: () => false
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: grid.values
            delegate: Rectangle {
                id: cell
                required property string modelData
                width: 68 * Theme.scale
                height: 34 * Theme.scale
                radius: 6
                color: grid.isMarked(modelData) ? Theme.accentSoft : Theme.surface
                border.color: Theme.line
                Text { anchors.centerIn: parent; text: cell.modelData; color: Theme.ink; font.family: Theme.dataFont; font.pixelSize: Theme.small }
            }
        }
    }
    Txt { text: qsTr("50 tonalités CTCSS, en hertz"); font.weight: Font.DemiBold; color: Theme.accent }
    Grid { values: Database.tones.ctcss.map(t => Calc.fixed(t, 1)) }
    Txt { text: qsTr("104 codes DCS"); font.weight: Font.DemiBold; color: Theme.accent }
    Grid { values: Database.tones.dcs }
}
