// SPDX-License-Identifier: GPL-3.0-or-later
// Favourites, personal frequencies and notes, backup.
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import HamMemo

SectionBase {
    objectName: "mineSection"
    id: root

    detailTitle: editor.active ? (editor.note.id ? qsTr("Modifier la note") : qsTr("Nouvelle note")) : ""

    function openDetail(target: string, argument: string) {
        tabs.current = target === "favorites" ? "favorites" : "notes"
        const note = argument.length > 0 ? UserStore.notes.find(n => n.id === argument) : undefined
        if (note)
            edit(note)
    }
    function closeDetail() {
        editor.active = false
        detailOpen = false
    }
    function edit(note: var) {
        editor.note = note
        editor.active = true
        detailOpen = true
    }
    function remove(note: var) {
        UserStore.removeNote(note.id)
        Shell.message(qsTr("Note « %1 » supprimée").arg(note.title), () => UserStore.saveNote(note))
    }

    PageScroll {
        anchors.fill: parent
        visible: !editor.active

        Txt {
            visible: root.wide
            text: qsTr("Mes fiches")
            font.pixelSize: Theme.display
            font.weight: Font.DemiBold
        }
        Chips {
            id: tabs
            Layout.fillWidth: true
            current: "notes"
            model: [{ id: "notes", text: qsTr("Notes et fréquences") }, { id: "favorites", text: qsTr("Favoris") }, { id: "backup", text: qsTr("Sauvegarde") }]
        }

        ActionButton {
            visible: tabs.current === "notes"
            text: qsTr("Ajouter une note")
            iconName: "plus"
            primary: true
            onClicked: root.edit({})
        }
        Txt {
            visible: tabs.current === "notes" && UserStore.notes.length === 0
            Layout.fillWidth: true
            color: Theme.muted
            text: qsTr("Relais du coin, fréquences de réseau, réglages d'antenne : vos notes apparaissent aussi dans la recherche.")
        }
        GroupCard {
            visible: tabs.current === "notes" && UserStore.notes.length > 0
            Repeater {
                model: UserStore.notes.slice().sort((a, b) => (a.hz || 1e15) - (b.hz || 1e15) || a.title.localeCompare(b.title))
                delegate: RowLayout {
                    id: noteRow
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 0
                    ListRow {
                        Layout.fillWidth: true
                        lead: noteRow.modelData.hz > 0 ? Calc.freq(noteRow.modelData.hz) : ""
                        leadWidth: 132 * Theme.scale
                        title: noteRow.modelData.title
                        subtitle: [noteRow.modelData.mode, noteRow.modelData.shift ? qsTr("décalage %1").arg(noteRow.modelData.shift) : "",
                                   noteRow.modelData.tone, noteRow.modelData.text].filter(t => t).join(", ")
                        onClicked: root.edit(noteRow.modelData)
                    }
                    IconButton {
                        text: qsTr("Supprimer")
                        iconName: "trash"
                        iconColor: Theme.muted
                        onClicked: root.remove(noteRow.modelData)
                    }
                }
            }
        }

        Txt {
            visible: tabs.current === "favorites" && UserStore.favorites.length === 0
            Layout.fillWidth: true
            color: Theme.muted
            text: qsTr("L'étoile en haut d'une fiche ou d'un calcul l'ajoute ici.")
        }
        GroupCard {
            visible: tabs.current === "favorites" && UserStore.favorites.length > 0
            Repeater {
                model: UserStore.favorites.map(id => Database.page(id)).filter(p => p.id)
                delegate: ListRow {
                    required property var modelData
                    Layout.fillWidth: true
                    title: modelData.title
                    subtitle: modelData.group
                    arrow: true
                    onClicked: Shell.open(modelData.id, "")
                }
            }
        }

        Card {
            visible: tabs.current === "backup"
            title: qsTr("Sauvegarde")
            Txt {
                Layout.fillWidth: true
                text: qsTr("Le fichier contient vos notes, vos profils de station et vos favoris. Il se relit sur tous les appareils.")
            }
            Flow {
                Layout.fillWidth: true
                spacing: 8
                ActionButton { text: qsTr("Exporter"); primary: true; onClicked: dialog.ask(true) }
                ActionButton { text: qsTr("Importer"); onClicked: dialog.ask(false) }
            }
            Txt {
                Layout.fillWidth: true
                color: Theme.muted
                font.pixelSize: Theme.small
                text: qsTr("À l'import, une note déjà présente est remplacée par celle du fichier ; les autres sont conservées.")
            }
        }
    }

    NoteEditor {
        id: editor
        anchors.fill: parent
        visible: active
        wide: root.wide
        onDone: root.closeDetail()
    }

    FileDialog {
        id: dialog
        property bool exporting: true
        function ask(forExport: bool) {
            exporting = forExport
            fileMode = forExport ? FileDialog.SaveFile : FileDialog.OpenFile
            if (forExport)
                selectedFile = currentFolder + "/hammemo.json"
            open()
        }
        title: exporting ? qsTr("Exporter mes fiches") : qsTr("Importer des fiches")
        nameFilters: [qsTr("Sauvegarde HamMemo (*.json)")]
        defaultSuffix: "json"
        currentFolder: Platform.documentsFolder
        onAccepted: {
            const error = exporting ? UserStore.exportTo(selectedFile) : UserStore.importFrom(selectedFile)
            Shell.message(error.length > 0 ? error : exporting ? qsTr("Fiches exportées") : UserStore.lastImportSummary(), null)
        }
    }
}
