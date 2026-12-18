// SPDX-License-Identifier: GPL-3.0-or-later
// One computed value. Activating it copies the value.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

AbstractButton {
    id: root

    property string label
    property string value: "—"
    property string detail
    property bool main: false
    property bool copyable: false            // shows that activating the row copies the value
    property bool stacked: false             // the value under the label, for long values
    property color valueColor: main ? Theme.accent : Theme.ink

    readonly property bool narrow: availableWidth < 360 * Theme.scale

    Layout.fillWidth: true
    implicitHeight: grid.implicitHeight + 10
    enabled: value !== "—" && value.length > 0
    Accessible.name: qsTr("%1 : %2").arg(label).arg(value)
    Accessible.description: qsTr("Copier la valeur")
    onClicked: Shell.copy(value.replace(/\u00a0/g, " "))

    rightPadding: copyable ? 30 : 0
    contentItem: GridLayout {
        id: grid
        columns: root.main || root.stacked || root.narrow && labelText.implicitWidth + valueText.implicitWidth > root.availableWidth - 24 ? 1 : 2
        columnSpacing: 12
        rowSpacing: 0
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Txt {
                id: labelText
                Layout.fillWidth: true
                text: root.label
                color: Theme.muted
                font.pixelSize: root.main ? Theme.small : Theme.body
            }
            Txt {
                visible: root.detail.length > 0
                Layout.fillWidth: true
                text: root.detail
                color: Theme.muted
                font.pixelSize: Theme.caption
            }
        }
        Txt {
            id: valueText
            text: root.value
            Layout.maximumWidth: grid.columns === 1 ? root.availableWidth : root.availableWidth * 0.7
            horizontalAlignment: grid.columns === 1 ? Text.AlignLeft : Text.AlignRight
            color: root.valueColor
            font.family: Theme.dataFont
            font.pixelSize: root.main ? Theme.display : Theme.body
        }
    }
    Icon {
        visible: root.copyable && root.enabled
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        name: "copy"
        size: 20
        color: Theme.muted
    }
    background: Rectangle {
        radius: 6
        anchors.fill: parent
        anchors.leftMargin: -8
        anchors.rightMargin: -8
        color: root.hovered || root.down ? Theme.surfaceHigh : "transparent"
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.accent
    }
}
