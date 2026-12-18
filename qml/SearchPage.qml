// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

Item {
    id: root

    property string pending
    readonly property var results: engine.search(pending, UserStore.zone, UserStore.notes)

    SearchEngine { id: engine; database: Database }
    Timer { id: delay; interval: 120; onTriggered: root.pending = box.typed }

    ColumnLayout {
        anchors { fill: parent; margins: Theme.pad }
        spacing: Theme.gap

        InputBox {
            id: box
            objectName: "searchBox"
            Layout.fillWidth: true
            Layout.maximumWidth: Theme.columnWidth
            mono: false
            font.pixelSize: Theme.title
            placeholderText: qsTr("145.500, QSY, JA1, JN33, PL-259…")
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            Accessible.name: qsTr("Rechercher une fréquence, un code, un indicatif ou une fiche")
            onUserEdited: delay.restart()
            onTypedChanged: if (typed.length === 0) root.pending = ""
            Keys.onDownPressed: list.forceActiveFocus()
            onAccepted: {
                delay.stop()
                root.pending = typed
                if (root.results.length > 0)
                    root.openResult(root.results[0])
            }
            Component.onCompleted: forceActiveFocus()
        }
        Txt {
            visible: root.pending.length === 0
            Layout.fillWidth: true
            Layout.maximumWidth: Theme.columnWidth
            color: Theme.muted
            text: qsTr("Une fréquence donne sa bande et son usage (14074 est lu en kHz, 145.500 en MHz). Un indicatif donne le pays, un locator sa position. Le reste cherche dans toutes les fiches et dans vos notes.")
        }
        Txt {
            visible: root.pending.length > 0 && root.results.length === 0
            Layout.fillWidth: true
            text: qsTr("Rien trouvé pour « %1 ». Essayez un mot plus court ou un code.").arg(root.pending)
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.maximumWidth: Theme.columnWidth
            clip: true
            model: root.results
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: true
            ScrollBar.vertical: ScrollBar {}
            delegate: ListRow {
                required property var modelData
                width: ListView.view.width
                lead: modelData.lead
                title: modelData.title
                subtitle: modelData.subtitle
                badge: modelData.kind === "note" ? qsTr("Note") : ""
                arrow: modelData.target.length > 0
                selected: ListView.isCurrentItem && ListView.view.activeFocus
                onClicked: root.openResult(modelData)
                Keys.onReturnPressed: root.openResult(modelData)
            }
        }
    }

    function openResult(result: var) {
        Shell.open(result.target, result.argument)
    }
}
