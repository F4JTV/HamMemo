// SPDX-License-Identifier: GPL-3.0-or-later
// One position in every coordinate system: type it in one of them, or take the device's.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

PageScroll {
    id: page
    objectName: "coordinatesPage"

    // The format of the input; row: the line of the results that shows the same format.
    readonly property var kinds: [
        { id: "deg", row: "dd", text: qsTr("Degrés"), example: "43.70312, 7.2625 · 43°42′11″N 7°15′45″E" },
        { id: "utm", row: "utm", text: "UTM", example: "32T 360004 4840367" },
        { id: "mgrs", row: "mgrs", text: "MGRS", example: "32T LP 60003 40366" },
        { id: "l93", row: "l93", text: "Lambert 93", example: "1043493 6298617" },
        { id: "l2e", row: "l2e", text: qsTr("Lambert II étendu"), example: "997317 1868154" },
        { id: "dfci", row: "dfci", text: "DFCI", example: "LD86K4.3" },
        { id: "loc", row: "loc", text: "Locator", example: "JN33PQ18MR" },
        { id: "gars", row: "gars", text: "GARS", example: "375MD41" }
    ]
    property string kind: UserStore.locator.length > 0 ? "loc" : "deg"
    readonly property var kindInfo: kinds.find(k => k.id === kind) ?? kinds[0]
    // After a change of format the field shows the position rounded to that format: as long as the
    // field is left as it is, the results keep the position it came from.
    property var held: null
    readonly property var position: held && held.kind === kind && held.text === box.typed ? held : Calc.readPosition(kind, box.typed)
    readonly property var rows: position.ok ? Calc.positionFormats(position.lat, position.lon) : []
    property string gpsNote

    // A new format keeps the position: the field shows it in that format.
    function pick(id: string) {
        if (id === kind)
            return
        const next = kinds.find(k => k.id === id)
        const row = rows.find(r => r.id === next.row)
        const from = position
        const note = gpsNote
        kind = id
        if (row && row.value !== "—") {
            const text = row.value.replace(/\u00a0/g, " ")
            held = { ok: true, lat: from.lat, lon: from.lon, cell: from.cell, kind: id, text: text }
            box.text = text
            gpsNote = note
        } else {
            held = null
            gpsNote = ""
            if (box.typed.length > 0)
                box.text = ""
        }
    }
    function distance(m: real): string {
        return m >= 1000 ? qsTr("%1 km").arg(Calc.num(m / 1000, 2)) : qsTr("%1 m").arg(Calc.num(m, 2))
    }

    note: qsTr("Positions en WGS84 ; le RGF93 du Lambert 93 en diffère de moins d'un mètre en France. Le Lambert II étendu et le carroyage DFCI sont sur la NTF : la conversion passe par la grille IGN gr3df97a, à environ 1 cm près, et n'existe qu'en France métropolitaine. Le MGRS tronque au mètre, les autres valeurs sont arrondies. Un code de case (locator, DFCI, GARS, MGRS court) donne le centre de la case. DFCI : .1 à .4 pour les quarts nord-ouest, nord-est, sud-est et sud-ouest, .5 pour le kilomètre central.")
    source: qsTr("IGN : notes NTG 71 et NTG 81, grille gr3df97a ; NGA : UTM, UPS, MGRS et GARS ; Karney (2011)")

    Component.onCompleted: {
        if (kind === "loc")
            box.text = UserStore.locator
    }

    Connections {
        target: Gps
        // Each better position, in the format chosen when it has one.
        function onLocated(lat, lon, accuracy, age) {
            const rows = Calc.positionFormats(lat, lon)
            let row = rows.find(r => r.id === page.kindInfo.row)
            if (!row || row.value === "—") {
                page.kind = "deg"
                row = rows[0]
            }
            const text = row.value.replace(/\u00a0/g, " ")
            page.held = { ok: true, lat: lat, lon: lon, cell: 0, kind: page.kind, text: text }
            box.text = text
            const where = isNaN(accuracy) ? qsTr("Position de l'appareil")
                                          : qsTr("Position de l'appareil, à ± %1 près").arg(page.distance(accuracy))
            page.gpsNote = age >= 60 ? qsTr("%1, connue depuis %2 min").arg(where).arg(Math.round(age / 60))
                         : age > 0 ? qsTr("%1, connue depuis moins d'une minute").arg(where) : where
        }
        function onFailed(message) { Shell.message(message, null) }
    }

    Card {
        title: qsTr("Saisie")
        Chips {
            Layout.fillWidth: true
            model: page.kinds
            current: page.kind
            onPicked: id => page.pick(id)
        }
        InputBox {
            id: box
            objectName: "coordinatesBox"
            Layout.fillWidth: true
            placeholderText: page.kindInfo.example
            inputMethodHints: Qt.ImhNoPredictiveText
            error: typed.trim().length > 0 && !page.position.ok
            Accessible.name: qsTr("Coordonnées en %1").arg(page.kindInfo.text)
            onUserEdited: {
                if (page.held && typed === page.held.text)
                    return                   // the page wrote it, the user is still in the field
                page.gpsNote = ""
                Gps.stop()                   // what the user types wins over the search
            }
        }
        Txt {
            Layout.fillWidth: true
            font.pixelSize: Theme.small
            color: box.error ? Theme.bad : Theme.muted
            text: box.error ? qsTr("Format non reconnu. Exemple : %1").arg(page.kindInfo.example)
                : page.gpsNote.length > 0 ? page.gpsNote
                : page.position.ok && page.position.cell > 0 ? qsTr("Centre de la case, à ± %1 près").arg(page.distance(page.position.cell))
                : qsTr("Exemple : %1").arg(page.kindInfo.example)
        }
        RowLayout {
            visible: Gps.available
            Layout.fillWidth: true
            spacing: 12
            ActionButton {
                text: Gps.busy ? qsTr("Arrêter") : qsTr("Ma position")
                iconName: "position"
                onClicked: Gps.busy ? Gps.stop() : Gps.locate()
                Accessible.description: Gps.busy ? qsTr("Arrêter la recherche de la position") : qsTr("Remplir avec la position de l'appareil")
            }
            BusyIndicator {
                visible: Gps.busy
                running: Gps.busy
                implicitWidth: 32
                implicitHeight: 32
            }
            Item { Layout.fillWidth: true }
        }
        Txt {
            visible: Gps.busy && Gps.status.length > 0
            Layout.fillWidth: true
            font.pixelSize: Theme.small
            color: Theme.muted
            text: Gps.status
        }
    }

    Card {
        title: qsTr("Conversions")
        Txt {
            visible: page.rows.length === 0
            Layout.fillWidth: true
            color: Theme.muted
            text: qsTr("Saisissez une position, dans l'un des formats ci-dessus.")
        }
        Repeater {
            model: page.rows
            delegate: ResultRow {
                required property var modelData
                label: modelData.label
                value: modelData.value
                detail: modelData.detail
                copyable: true
                stacked: true
            }
        }
    }
}
