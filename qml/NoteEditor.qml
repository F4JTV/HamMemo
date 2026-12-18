// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

PageScroll {
    id: root

    property bool active: false
    property bool wide: false
    property var note: ({})
    signal done()

    onNoteChanged: {
        titleBox.text = note.title ?? ""
        frequency.unitIndex = 1
        frequency.text = note.hz > 0 ? Calc.plain(note.hz / 1e6, 10) : ""
        shift.text = note.shift ?? ""
        tone.text = note.tone ?? ""
        mode.text = note.mode ?? ""
        body.text = note.text ?? ""
    }
    onActiveChanged: if (active && !Platform.mobile) titleBox.forceActiveFocus()

    component Labelled: ColumnLayout {
        property string label
        Layout.fillWidth: true
        Layout.preferredWidth: 200
        Layout.alignment: Qt.AlignTop
        spacing: 4
        Txt { text: parent.label; color: Theme.muted; font.pixelSize: Theme.small }
    }

    Txt {
        visible: root.wide
        text: root.note.id ? qsTr("Modifier la note") : qsTr("Nouvelle note")
        font.pixelSize: Theme.display
        font.weight: Font.DemiBold
    }
    Labelled {
        label: qsTr("Titre")
        InputBox { id: titleBox; objectName: "noteTitle"; Layout.fillWidth: true; mono: false; placeholderText: qsTr("Relais, réseau, réglage…"); Accessible.name: qsTr("Titre") }
    }
    Fields {
        NumField { id: frequency; label: qsTr("Fréquence, facultative"); units: [Units.frequency[1], Units.frequency[2], Units.frequency[3]]; unitIndex: 1; positive: true }
        Labelled {
            label: qsTr("Décalage")
            InputBox { id: shift; Layout.fillWidth: true; placeholderText: "-0,6 MHz"; Accessible.name: qsTr("Décalage") }
        }
        Labelled {
            label: qsTr("Tonalité ou code")
            InputBox { id: tone; Layout.fillWidth: true; placeholderText: "CTCSS 88,5"; Accessible.name: qsTr("Tonalité ou code") }
        }
        Labelled {
            label: qsTr("Mode")
            InputBox { id: mode; Layout.fillWidth: true; placeholderText: "FM, DMR…"; Accessible.name: qsTr("Mode") }
        }
    }
    Labelled {
        label: qsTr("Texte")
        TextArea {
            id: body
            objectName: "noteBody"
            Layout.fillWidth: true
            implicitHeight: Math.max(140, contentHeight + 24)
            color: Theme.ink
            font.family: Theme.textFont
            font.pixelSize: Theme.body
            wrapMode: TextEdit.Wrap
            padding: 12
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentInk
            Accessible.name: qsTr("Texte")
            background: Rectangle {
                radius: Theme.radius
                color: Theme.surface
                border.width: body.activeFocus ? 2 : 1
                border.color: body.activeFocus ? Theme.accent : Theme.outline
            }
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        ActionButton {
            objectName: "noteSave"
            text: qsTr("Enregistrer")
            primary: true
            enabled: titleBox.typed.trim().length > 0 && !frequency.error
            onClicked: {
                Qt.inputMethod.commit()                 // the text area has no typed: hand its composed word over
                UserStore.saveNote({
                    id: root.note.id ?? "", title: titleBox.typed.trim(), hz: isNaN(frequency.value) ? 0 : Math.round(frequency.value),
                    shift: shift.typed.trim(), tone: tone.typed.trim(), mode: mode.typed.trim(),
                    text: (body.text.slice(0, body.cursorPosition) + body.preeditText + body.text.slice(body.cursorPosition)).trim()
                })
                root.done()
            }
        }
        ActionButton { text: qsTr("Annuler"); onClicked: root.done() }
    }
}
