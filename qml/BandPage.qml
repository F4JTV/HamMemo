// SPDX-License-Identifier: GPL-3.0-or-later
// Limits, status and band plan of one band. argument: a frequency in hertz to point at.
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page

    property string bandId
    readonly property var band: Database.band(bandId, UserStore.zone)
    readonly property var plan: band.closed ? [] : Database.plan(bandId, UserStore.zone)
    readonly property var zone: Database.zone(UserStore.zone)
    readonly property var spots: band.closed ? [] : Database.spotsBetween(band.a, band.b, zone.region)
    readonly property bool khz: (band.b ?? 0) < 30e6
    readonly property real typed: {
        const v = Calc.parse(needle.typed)
        return v * (khz && v >= 1000 || (band.b ?? 0) < 1e6 ? 1e3 : 1e6)
    }
    readonly property var here: isNaN(typed) || band.closed ? null : Database.describe(typed, UserStore.zone)
    property int selected: -1

    onArgumentChanged: needle.text = argument.length > 0 ? Calc.plain(Number(argument) / ((band.b ?? 0) < 1e6 ? 1e3 : 1e6), 9) : ""
    onBandIdChanged: selected = -1
    source: band.closed ? "" : Database.sources.join(" ; ") + (plan.length > 0 ? " ; " + Database.planSource(UserStore.zone) : "")

    Notice {
        visible: page.band.closed ?? false
        kind: "bad"
        text: qsTr("La bande %1 n'est pas ouverte dans la zone « %2 ». Elle l'est ici : %3.")
            .arg(page.band.name ?? "").arg(page.zone.short).arg(Database.zonesWithBand(page.bandId).join(", "))
    }

    ColumnLayout {
        visible: !page.band.closed
        Layout.fillWidth: true
        spacing: 2
        Txt {
            Layout.fillWidth: true
            text: page.band.limits ?? ""
            font.family: Theme.dataFont
            font.pixelSize: Theme.title
            color: Theme.accent
        }
        Txt {
            Layout.fillWidth: true
            text: qsTr("%1, largeur %2").arg(page.zone.name).arg(page.band.width ?? "")
            color: Theme.muted
            font.pixelSize: Theme.small
        }
    }

    BandStrip {
        visible: page.plan.length > 0
        Layout.fillWidth: true
        segments: page.plan
        from: page.band.a ?? 0
        to: page.band.b ?? 1
        needle: page.typed
        selected: page.selected
        onPicked: index => page.selected = page.selected === index ? -1 : index
    }

    ColumnLayout {
        visible: !page.band.closed
        Layout.fillWidth: true
        spacing: 8
        InputBox {
            id: needle
            Layout.fillWidth: true
            Layout.maximumWidth: 340
            inputMethodHints: Qt.ImhFormattedNumbersOnly
            placeholderText: (page.band.b ?? 0) < 1e6 ? qsTr("Vérifier une fréquence en kHz") : page.khz ? qsTr("Vérifier une fréquence, MHz ou kHz") : qsTr("Vérifier une fréquence en MHz")
            Accessible.name: placeholderText
        }
        Notice {
            text: {
                if (!page.here)
                    return ""
                if (!page.here.allowed)
                    return qsTr("%1 : hors bande.").arg(page.here.label)
                const use = page.here.usage ? qsTr(" Usage : %1.").arg(page.here.usage) : ""
                const bw = page.here.bw ? qsTr(" Largeur maximale : %1.").arg(page.here.bw) : ""
                return qsTr("%1 : bande %2, statut %3.").arg(page.here.label).arg(page.here.bandName).arg(page.here.statusName.toLowerCase()) + use + bw
            }
            kind: page.here && page.here.allowed ? "good" : "bad"
        }
    }

    GroupCard {
        visible: !page.band.closed
        title: qsTr("Limites et statut")
        Repeater {
            model: page.band.segments ?? []
            delegate: SheetRow {
                required property var modelData
                required property int index
                first: index === 0
                leadWidth: 44 * Theme.scale
                row: [modelData.status, modelData.range, modelData.statusName + ". " + modelData.statusText]
            }
        }
        SheetRow { row: ["W", page.band.power ?? "", qsTr("Puissance maximale")]; leadWidth: 44 * Theme.scale }
        SheetRow { visible: (page.band.bandwidth ?? "").length > 0; row: ["Hz", page.band.bandwidth ?? "", qsTr("Largeur de bande")]; leadWidth: 44 * Theme.scale }
        Repeater {
            model: page.band.sat ?? []
            delegate: SheetRow {
                required property var modelData
                leadWidth: 44 * Theme.scale
                row: ["SAT", modelData.range, qsTr("Amateur par satellite, %1").arg(modelData.statusName.toLowerCase()) + (modelData.way ? ", " + modelData.way : "")]
            }
        }
    }
    Repeater {
        model: page.band.notes ?? []
        delegate: Notice { required property string modelData; text: modelData }
    }

    GroupCard {
        visible: page.plan.length > 0
        title: qsTr("Plan de bande IARU Région %1").arg(page.zone.region)
        Repeater {
            model: page.plan
            delegate: PlanRow {
                required property var modelData
                required property int index
                segment: modelData
                first: index === 0
                selected: page.selected === index || (!isNaN(page.typed) && page.typed >= modelData.a && page.typed < modelData.b)
                onClicked: page.selected = page.selected === index ? -1 : index
            }
        }
    }
    Txt {
        visible: !page.band.closed && page.plan.length === 0
        Layout.fillWidth: true
        color: Theme.muted
        text: qsTr("Pas de plan de bande détaillé dans l'application pour cette bande : se reporter au VHF Handbook de l'IARU.")
    }

    GroupCard {
        visible: page.spots.length > 0
        title: qsTr("Fréquences courantes")
        Repeater {
            model: page.spots
            delegate: SheetRow {
                required property var modelData
                required property int index
                first: index === 0
                leadWidth: 128 * Theme.scale
                row: [modelData.label, modelData.name, modelData.note]
            }
        }
    }
}
