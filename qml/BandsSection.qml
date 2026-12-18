// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

SplitSection {
    id: root

    readonly property var bands: Database.bands(UserStore.zone)
    readonly property var rangeNames: ({ LF: qsTr("LF et MF"), HF: "HF", VHF: "VHF", UHF: "UHF", SHF: "SHF", EHF: "EHF" })
    readonly property var groups: {
        const out = []
        for (const b of bands) {
            const key = b.range === "MF" ? "LF" : b.range
            let g = out.find(x => x.key === key)
            if (!g) {
                g = { key: key, title: rangeNames[key], bands: [] }
                out.push(g)
            }
            g.bands.push(b)
        }
        return out
    }
    property string currentId

    indexWidth: 440 * Theme.scale

    function openDetail(target: string, argument: string) {
        currentId = target
        const band = Database.band(target, UserStore.zone)
        showPage(Qt.resolvedUrl("BandPage.qml"), { bandId: target, argument: argument }, qsTr("Bande %1").arg(band.name), "")
    }
    function fill() {
        if (wide && currentId.length === 0) {
            openDetail("20m", "")
            detailOpen = false
        }
    }
    onWideChanged: fill()
    Component.onCompleted: Qt.callLater(fill)

    index: PageScroll {
        source: Database.sources.join(" ; ") + qsTr(". Vérifié le %1.").arg(new Date(Database.checked).toLocaleDateString(Qt.locale("fr_FR"), "d MMMM yyyy"))
        note: qsTr("A : primaire. B : primaire partagé. C : secondaire. D : secondaire au RR, primaire en France. P, S : primaire, secondaire au sens du RR. N : ouverture nationale.")

        ZonePicker { Layout.fillWidth: true }

        Repeater {
            model: root.groups
            delegate: GroupCard {
                id: group
                required property var modelData
                title: modelData.title
                Repeater {
                    model: group.modelData.bands
                    delegate: BandRow {
                        required property var modelData
                        band: modelData
                        selected: root.wide && root.currentId === modelData.id
                        onClicked: root.openDetail(modelData.id, "")
                    }
                }
            }
        }
    }
}
