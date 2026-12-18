// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real hz: kind.current === "f" ? f.value : Calc.wavelength(l.value)
    readonly property real metres: Calc.wavelength(hz)
    readonly property var here: isNaN(hz) ? null : Database.describe(hz, UserStore.zone)
    note: qsTr("λ = c / f, avec c = 299 792 458 m/s. La règle de l'examen, 300 / f(MHz), s'en écarte de 0,07 %.")

    Chips { id: kind; Layout.fillWidth: true; current: "f"; model: [{ id: "f", text: qsTr("Fréquence") }, { id: "l", text: qsTr("Longueur d'onde") }] }
    NumField { id: f; visible: kind.current === "f"; label: qsTr("Fréquence"); text: "145,5"; units: Units.frequency; unitIndex: 2; positive: true; Layout.maximumWidth: 340 }
    NumField { id: l; visible: kind.current === "l"; label: qsTr("Longueur d'onde"); text: "2"; units: Units.metre; unitIndex: 2; positive: true; Layout.maximumWidth: 340 }
    Card {
        ResultRow { main: true; label: kind.current === "f" ? qsTr("Longueur d'onde") : qsTr("Fréquence"); value: kind.current === "f" ? Calc.si(page.metres, "m") : Calc.si(page.hz, "Hz") }
        ResultRow { label: "λ / 2"; value: Calc.si(page.metres / 2, "m") }
        ResultRow { label: "λ / 4"; value: Calc.si(page.metres / 4, "m") }
        ResultRow { label: "5 λ / 8"; value: Calc.si(page.metres * 5 / 8, "m") }
        ResultRow { label: qsTr("Période"); value: Calc.si(1 / page.hz, "s") }
        ResultRow { label: qsTr("Bande"); value: page.here ? (page.here.allowed ? page.here.bandName : qsTr("hors bandes amateurs")) : "—" }
    }
}
