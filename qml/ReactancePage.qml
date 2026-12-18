// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    note: qsTr("ZL = 2π · f · L augmente avec la fréquence, ZC = 1 / (2π · f · C) diminue.")
    Fields {
        NumField { id: f; label: qsTr("Fréquence"); text: "3,18"; units: Units.frequency; unitIndex: 2; positive: true }
        Item { Layout.fillWidth: true; Layout.preferredWidth: 200; implicitHeight: 1 }
        NumField { id: l; label: qsTr("Bobine"); text: "25"; units: Units.henry; unitIndex: 1; positive: true }
        NumField { id: c; label: qsTr("Condensateur"); text: "100"; units: Units.farad; unitIndex: 0; positive: true }
    }
    Card {
        ResultRow { main: true; label: qsTr("Réactance de la bobine, ZL"); value: Calc.si(Calc.xl(f.value, l.value), "Ω") }
        ResultRow { main: true; label: qsTr("Réactance du condensateur, ZC"); value: Calc.si(Calc.xc(f.value, c.value), "Ω") }
        ResultRow { label: qsTr("Résonance des deux"); value: Calc.si(Calc.resonanceF(l.value, c.value), "Hz") }
        ResultRow { label: qsTr("Condensateur qui accorde la bobine"); value: Calc.si(Calc.resonanceC(f.value, l.value), "F") }
        ResultRow { label: qsTr("Bobine qui accorde le condensateur"); value: Calc.si(Calc.resonanceL(f.value, c.value), "H") }
    }
}
