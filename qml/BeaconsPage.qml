// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    property real now: Date.now()
    readonly property var here: Calc.position(UserStore.locator)
    readonly property var onAir: Calc.beaconsOnAir(now)
    function bearing(b: var): string {
        if (!here.ok)
            return ""
        const p = Calc.path(here.lat, here.lon, b.lat, b.lon)
        return qsTr("%1 km, %2°").arg(Calc.fixed(p.km, 0)).arg(Calc.fixed(p.bearing, 0))
    }
    note: qsTr("Chaque balise émet 10 secondes par bande : son indicatif en CW à 22 mots par minute, puis quatre traits à 100 W, 10 W, 1 W et 0,1 W. Le cycle complet dure 3 minutes. L'horloge de l'appareil doit être à l'heure.")
    source: "ncdxf.org/beacon"
    Timer { interval: 500; repeat: true; running: page.visible && Qt.application.state === Qt.ApplicationActive; onTriggered: page.now = Date.now() }

    Txt { Layout.fillWidth: true; text: qsTr("%1 UTC, changement dans %2 s").arg(Calc.utcTime(page.now, true)).arg(10 - Math.floor(page.now / 1000) % 10); font.family: Theme.dataFont; color: Theme.accent }
    GroupCard {
        title: qsTr("En ce moment")
        Repeater {
            model: 5
            delegate: SheetRow {
                required property int index
                readonly property var b: page.onAir[index]
                first: index === 0
                leadWidth: 118 * Theme.scale
                row: [Calc.freq(b.hz), b.call + ", " + b.place, page.bearing(b)]
            }
        }
    }
    GroupCard {
        title: qsTr("Les 18 balises")
        note: qsTr("Passage sur 14,100 MHz, en minutes et secondes depuis le début du cycle ; 10 secondes plus tard sur chaque bande suivante.")
        Repeater {
            model: Calc.beaconList()
            delegate: SheetRow {
                required property var modelData
                required property int index
                first: index === 0
                leadWidth: 80 * Theme.scale
                row: [modelData.call, modelData.place, [qsTr("à %1").arg(modelData.offset), page.bearing(modelData)].filter(t => t).join(", ")]
            }
        }
    }
}
