// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var a: Calc.position(from.typed)
    readonly property var b: Calc.position(to.typed)
    readonly property var path: a.ok && b.ok ? Calc.path(a.lat, a.lon, b.lat, b.lon) : null
    function degrees(d: real): string { return isNaN(d) ? "—" : qsTr("%1° %2").arg(Calc.fixed(d, 1)).arg(Calc.compass(d)) }
    // A locator coming from the search is the destination, or the start when mine is not known.
    onArgumentChanged: Qt.callLater(useArgument)
    function useArgument() {
        if (argument.length === 0)
            return
        if (from.typed.length === 0 || from.typed.toUpperCase() === argument.toUpperCase())
            from.text = argument
        else
            to.text = argument
    }
    note: qsTr("Distance géodésique sur l'ellipsoïde WGS84 (méthode de Vincenty), entre les centres des carrés. À 6 caractères, un carré mesure environ 4,6 km du nord au sud et 6,7 km d'est en ouest sous nos latitudes.")

    component LocatorBox: ColumnLayout {
        property string label
        property alias text: box.text
        readonly property alias typed: box.typed
        property alias placeholder: box.placeholderText
        Layout.fillWidth: true
        Layout.preferredWidth: 200
        spacing: 4
        Txt { text: parent.label; color: Theme.muted; font.pixelSize: Theme.small }
        InputBox { id: box; Layout.fillWidth: true; inputMethodHints: Qt.ImhNoPredictiveText; error: typed.length > 0 && !Calc.position(typed).ok; Accessible.name: parent.label }
    }
    Card {
        title: qsTr("Distance et azimut")
        Fields {
            LocatorBox { id: from; label: qsTr("Départ"); text: UserStore.locator; placeholder: "JN18EU" }
            LocatorBox { id: to; label: qsTr("Arrivée"); placeholder: "JN33RU" }
        }
        ResultRow { main: true; label: qsTr("Distance"); value: page.path ? qsTr("%1 km").arg(Calc.fixed(page.path.km, page.path.km < 100 ? 1 : 0)) : "—" }
        ResultRow { main: true; label: qsTr("Azimut au départ"); value: page.path && page.path.km > 0 ? page.degrees(page.path.bearing) : "—" }
        ResultRow { label: qsTr("Azimut au retour"); value: page.path && page.path.km > 0 ? page.degrees(page.path.back) : "—" }
        ResultRow { label: qsTr("Azimut par le grand arc"); value: page.path && page.path.km > 0 ? page.degrees((page.path.bearing + 180) % 360) : "—" }
    }
    Card {
        title: qsTr("Locator vers coordonnées")
        ResultRow { label: from.typed.length > 0 ? from.typed.toUpperCase() : qsTr("Départ"); value: page.a.ok ? qsTr("%1 ; %2").arg(Calc.fixed(page.a.lat, 4)).arg(Calc.fixed(page.a.lon, 4)) : "—" }
        ResultRow { label: qsTr("En degrés, minutes, secondes"); value: page.a.ok ? Calc.dms(page.a.lat, true) + "  " + Calc.dms(page.a.lon, false) : "—" }
        ResultRow { visible: to.typed.length > 0; label: to.typed.toUpperCase(); value: page.b.ok ? qsTr("%1 ; %2").arg(Calc.fixed(page.b.lat, 4)).arg(Calc.fixed(page.b.lon, 4)) : "—" }
    }
    Card {
        title: qsTr("Coordonnées vers locator")
        Fields {
            NumField { id: lat; label: qsTr("Latitude, nord positif"); text: "43,86"; unit: "°"; signed: true }
            NumField { id: lon; label: qsTr("Longitude, est positif"); text: "7,46"; unit: "°"; signed: true }
        }
        ResultRow { main: true; label: "Locator"; value: Calc.locator(lat.value, lon.value, 4) || "—" }
    }
}
