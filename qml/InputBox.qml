// SPDX-License-Identifier: GPL-3.0-or-later
// Bare text field with a clear button.
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

TextField {
    id: root

    property bool error: false
    property bool mono: true
    // What the field shows. With a predictive keyboard (Android), the characters still being composed are
    // in preeditText, not in text: read typed, never text, to get what the user typed.
    readonly property string typed: {
        preeditText                     // displayText does not announce changes of the composed characters
        return displayText
    }
    // Emitted when what the field shows changes while the user is in it, composed characters included;
    // textEdited misses those.
    signal userEdited()

    implicitHeight: Math.max(Theme.touch, contentHeight + 20)
    leftPadding: 12
    rightPadding: clear.visible ? 40 : 12
    color: Theme.ink
    placeholderTextColor: Theme.outline
    selectionColor: Theme.accent
    selectedTextColor: Theme.accentInk
    font.family: mono ? Theme.dataFont : Theme.textFont
    font.pixelSize: Theme.body
    selectByMouse: true
    // Announced once the bindings that read typed (error, parsed value…) have caught up.
    onTypedChanged: if (activeFocus) Qt.callLater(announceEdit)
    function announceEdit() { userEdited() }
    // Hand the composed characters over before anyone acts on Enter.
    onAccepted: Qt.inputMethod.commit()
    onActiveFocusChanged: {
        if (activeFocus && !Platform.mobile && focusReason !== Qt.MouseFocusReason)
            selectAll()
    }

    background: Rectangle {
        radius: Theme.radius
        color: Theme.surface
        border.width: root.activeFocus || root.error ? 2 : 1
        border.color: root.error ? Theme.bad : root.activeFocus ? Theme.accent : Theme.outline
    }

    AbstractButton {
        id: clear
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 40
        visible: root.text.length > 0 && !root.readOnly && (root.activeFocus || Platform.mobile || root.hovered || hovered)
        focusPolicy: Qt.NoFocus
        Accessible.name: qsTr("Effacer")
        onClicked: {
            root.forceActiveFocus()             // first, so that clearing counts as an edit
            root.clear()
        }
        contentItem: Item {
            Icon { anchors.centerIn: parent; name: "close"; size: 14; color: Theme.muted }
        }
    }
}
