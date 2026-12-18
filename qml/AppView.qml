// SPDX-License-Identifier: GPL-3.0-or-later
// Navigation: five sections, a search page and a settings page over them. Bar at the bottom on a
// phone, rail on the left when the window is wide.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

FocusScope {
    id: root

    readonly property bool wide: width >= 880
    property string section: "bands"
    property string overlay                  // "", "search", "settings"
    readonly property SectionBase currentSection: {
        const holder = holders.count > 0 ? holders.itemAt(sectionIndex) as Loader : null
        return holder ? holder.item as SectionBase : null
    }
    readonly property int sectionIndex: sections.findIndex(s => s.id === section)
    readonly property bool detail: currentSection ? currentSection.detailOpen && !wide : false
    readonly property bool canGoBack: overlay.length > 0 || detail
    readonly property var sections: [
        { id: "bands", text: qsTr("Bandes"), icon: "bands", qml: "BandsSection.qml" },
        { id: "memo", text: qsTr("Mémo"), icon: "memo", qml: "PagesSection.qml" },
        { id: "convert", text: qsTr("Convertir"), icon: "convert", qml: "PagesSection.qml" },
        { id: "link", text: qsTr("PAR"), icon: "link", qml: "LinkSection.qml" },
        { id: "mine", text: qsTr("Perso"), icon: "mine", qml: "MineSection.qml" }
    ]
    readonly property string heading: overlay === "search" ? qsTr("Recherche")
        : overlay === "settings" ? qsTr("Réglages")
        : detail ? currentSection.detailTitle
        : section === "bands" ? qsTr("Bandes amateurs") : section === "memo" ? qsTr("Mémo")
        : section === "convert" ? qsTr("Convertir et calculer") : section === "link" ? qsTr("PAR et PIRE") : qsTr("Mes fiches")

    function goBack() {
        if (overlay.length > 0)
            overlay = ""
        else if (currentSection)
            currentSection.closeDetail()
    }

    function show(id: string) {
        overlay = ""
        if (section === id && currentSection && !wide)
            currentSection.closeDetail()
        section = id
    }

    // target: a page id, "band:<id>", a section id or "notes".
    function openTarget(target: string, argument: string) {
        if (target.length === 0)
            return
        overlay = ""
        if (target.startsWith("band:")) {
            section = "bands"
            currentSection.openDetail(target.substring(5), argument)
        } else if (target === "notes" || target === "favorites") {
            section = "mine"
            currentSection.openDetail(target, argument)
        } else if (target === "link") {
            section = "link"
        } else {
            const page = Database.page(target)
            if (!page.id)
                return
            section = page.section
            currentSection.openDetail(target, argument)
        }
    }

    function toggleOverlay(name: string) {
        overlay = overlay === name ? "" : name
    }

    Connections {
        target: Shell
        function onOpenRequested(target, argument) { root.openTarget(target, argument) }
        function onMessageRequested(text, undo) { toast.show(text, undo) }
    }
    Connections {
        target: UserStore
        function onSaveFailed(reason) { toast.show(qsTr("Enregistrement impossible : %1").arg(reason), null) }
    }

    Shortcut { sequences: [StandardKey.Find, "Ctrl+K"]; onActivated: root.overlay = "search" }
    Shortcut { sequences: [StandardKey.Back, "Escape"]; enabled: root.canGoBack; onActivated: root.goBack() }
    Repeater {
        model: root.sections
        delegate: Item {
            id: shortcutHolder
            required property int index
            required property var modelData
            Shortcut { sequence: "Ctrl+" + (shortcutHolder.index + 1); onActivated: root.show(shortcutHolder.modelData.id) }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        NavRail {
            visible: root.wide
            Layout.fillHeight: true
            sections: root.sections
            current: root.overlay.length > 0 ? root.overlay : root.section
            onPicked: id => id === "search" || id === "settings" ? root.toggleOverlay(id) : root.show(id)
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            TopBar {
                visible: !root.wide
                Layout.fillWidth: true
                title: root.heading
                backVisible: root.canGoBack
                favoriteId: root.detail && root.overlay.length === 0 ? root.currentSection.favoriteId : ""
                onBack: root.goBack()
                onSearch: root.toggleOverlay("search")
                onSettings: root.toggleOverlay("settings")
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Item {
                    id: stack
                    anchors.fill: parent
                    visible: root.overlay.length === 0

                    // A section is created the first time it is shown, then kept as it was left.
                    Repeater {
                        id: holders
                        model: root.sections
                        delegate: Loader {
                            id: holder
                            required property var modelData
                            property bool used: false
                            readonly property bool isCurrent: root.section === modelData.id
                            onIsCurrentChanged: if (isCurrent) open()
                            Component.onCompleted: if (isCurrent) open()
                            function open() {
                                if (used)
                                    return
                                used = true
                                setSource(modelData.qml, { sectionId: modelData.id, wide: root.wide })
                            }
                            anchors.fill: parent
                            visible: isCurrent
                            Binding { target: holder.item; property: "wide"; value: root.wide; when: holder.status === Loader.Ready }
                        }
                    }
                }
                Loader {
                    anchors.fill: parent
                    active: root.overlay === "search"
                    sourceComponent: SearchPage {}
                }
                Loader {
                    anchors.fill: parent
                    active: root.overlay === "settings"
                    sourceComponent: SettingsPage {}
                }
                Toast {
                    id: toast
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
                }
            }

            NavBar {
                visible: !root.wide && !(Platform.mobile && Qt.inputMethod.visible)
                Layout.fillWidth: true
                sections: root.sections
                current: root.overlay.length > 0 ? "" : root.section
                onPicked: id => root.show(id)
            }
        }
    }
}
