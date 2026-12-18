// SPDX-License-Identifier: GPL-3.0-or-later
// Labelled number with its unit. value is in SI units (NaN when empty or not a number).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

ColumnLayout {
    id: root

    property string label
    property alias text: input.text           // to set; read typed
    readonly property alias typed: input.typed
    property alias placeholder: input.placeholderText
    property var units: []
    property int unitIndex: 0
    property string unit
    property bool signed: false
    property bool positive: false           // refuse zero and below

    readonly property real factor: units.length > 0 ? units[unitIndex].f : 1
    readonly property real parsed: Calc.parse(input.typed)
    readonly property bool error: input.typed.trim().length > 0 && (isNaN(parsed) || (positive && parsed <= 0))
    readonly property real value: error ? NaN : parsed * factor

    signal edited()

    function setValue(v: real) {
        input.text = Calc.plain(v / factor)
    }

    Layout.fillWidth: true
    Layout.preferredWidth: 200
    Layout.alignment: Qt.AlignTop
    spacing: 4

    Txt {
        Layout.fillWidth: true
        text: root.label
        font.pixelSize: Theme.small
        color: Theme.muted
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        IconButton {
            visible: root.signed
            text: qsTr("Changer de signe")
            iconName: root.parsed < 0 ? "minus" : "plus"
            iconColor: Theme.accent
            Layout.preferredWidth: 40
            onClicked: {
                const t = input.typed.trim()
                input.text = /^[-−]/.test(t) ? t.substring(1) : "-" + t
                root.edited()
            }
        }
        InputBox {
            id: input
            objectName: root.objectName.length > 0 ? root.objectName + "Input" : ""
            Layout.fillWidth: true
            Layout.minimumWidth: 80
            error: root.error
            inputMethodHints: Qt.ImhFormattedNumbersOnly
            Accessible.name: root.label
            onUserEdited: root.edited()
        }
        Picker {
            visible: root.units.length > 0
            Layout.preferredWidth: 98 * Math.max(1, Theme.scale)
            model: root.units
            textRole: "n"
            currentIndex: root.unitIndex
            Accessible.name: qsTr("Unité")
            onActivated: index => { root.unitIndex = index; root.edited() }
        }
        Txt {
            visible: root.units.length === 0 && root.unit.length > 0
            text: root.unit
            wrapMode: Text.NoWrap
            color: Theme.muted
            Layout.minimumWidth: 40
        }
    }
    Txt {
        visible: root.error
        Layout.fillWidth: true
        text: isNaN(root.parsed) ? qsTr("Nombre attendu, par exemple 14,2 ou 150e6") : qsTr("Valeur supérieure à zéro attendue")
        font.pixelSize: Theme.caption
        color: Theme.bad
    }
}
