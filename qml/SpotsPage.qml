// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    property string pageId
    readonly property bool digital: pageId === "digital"
    readonly property int region: Database.zone(UserStore.zone).region
    readonly property var modes: ["FT8", "FT4", "WSPR", "JS8", "PSK31", "VarAC (VARA HF)", "JT65", "JT9", "Q65", "MSK144", "FST4", "FST4W"]
    readonly property var shown: {
        const all = Database.spots(digital ? ["num"] : [filter.current], region)
        return digital ? all.filter(s => s.name === filter.current) : all
    }
    source: Database.spotSource()
    note: digital ? qsTr("Fréquence affichée sur le poste en BLS. L'usage évolue : vérifier que la fréquence est dans votre bande et libre.")
                  : filter.current === "sat" ? qsTr("L'état des satellites change : vérifier sur amsat.org avant de trafiquer. Les fréquences UHF se décalent avec l'effet Doppler.") : ""
    Chips {
        id: filter
        Layout.fillWidth: true
        current: page.digital ? "FT8" : "act"
        model: page.digital ? page.modes.map(m => ({ id: m, text: m })) : [{ id: "act", text: qsTr("Appel et activité") }, { id: "sat", text: qsTr("Satellites") }, { id: "urg", text: qsTr("Urgence") }, { id: "eta", text: qsTr("Étalons") }]
    }
    GroupCard {
        Repeater {
            model: page.shown
            delegate: SheetRow {
                required property var modelData
                required property int index
                readonly property var here: Database.describe(modelData.hz, UserStore.zone)
                first: index === 0
                leadWidth: 132 * Theme.scale
                row: [modelData.label, page.digital ? (here.allowed ? here.bandName : qsTr("hors bande ici")) : modelData.name, page.digital ? "" : modelData.note]
            }
        }
    }
}
