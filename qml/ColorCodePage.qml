// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var names: [qsTr("Noir"), qsTr("Marron"), qsTr("Rouge"), qsTr("Orange"), qsTr("Jaune"), qsTr("Vert"), qsTr("Bleu"), qsTr("Violet"), qsTr("Gris"), qsTr("Blanc"), qsTr("Or"), qsTr("Argent")]
    readonly property var colors: ["#1A1A1A", "#7A4523", "#CC2B22", "#EE7F22", "#F0CF2E", "#2F9A4B", "#2B62C0", "#7F49B5", "#8C8F91", "#F5F5F2", "#C9A13B", "#BFC3C6"]
    readonly property var tolerances: ({ "1": 1, "2": 2, "5": 0.5, "6": 0.25, "7": 0.1, "8": 0.05, "10": 5, "11": 10 })
    readonly property int digits: count.current === "4" ? 2 : 3
    property var bands: [4, 7, 2, 10, 1]    // colour index of each ring: digits, multiplier, tolerance
    readonly property var rings: digits === 2 ? [bands[0], bands[1], bands[3], bands[4]] : bands
    readonly property real ohms: {
        let v = 0
        for (let k = 0; k < digits; ++k)
            v = v * 10 + bands[k]
        const m = bands[3]
        return v * (m === 10 ? 0.1 : m === 11 ? 0.01 : Math.pow(10, m))
    }
    readonly property real tolerance: tolerances[String(bands[4])]

    function setRing(slot: int, color: int) {
        const b = bands.slice()
        b[slot] = color
        bands = b
    }
    Component.onCompleted: bands = [4, 7, 0, 2, 10]
    onArgumentChanged: if (argument.length > 0) marking.text = argument

    Card {
        title: qsTr("Anneaux de couleur")
        Chips { id: count; Layout.fillWidth: true; current: "4"; model: [{ id: "4", text: qsTr("4 anneaux") }, { id: "5", text: qsTr("5 anneaux") }] }
        Item {
            Layout.fillWidth: true
            implicitHeight: 64
            Rectangle { anchors.centerIn: parent; width: 290; height: 3; color: Theme.outline }
            Rectangle {
                id: bodyShape
                anchors.centerIn: parent
                width: 210
                height: 50
                radius: 14
                color: page.digits === 2 ? "#E2CFA2" : "#A9CBE0"
                border.color: Theme.outline
                Repeater {
                    model: page.rings
                    delegate: Rectangle {
                        required property int modelData
                        required property int index
                        readonly property bool last: index === page.rings.length - 1
                        x: last ? bodyShape.width - 40 : 24 + index * 32
                        y: 1
                        width: 14
                        height: bodyShape.height - 2
                        color: page.colors[modelData]
                    }
                }
            }
        }
        Fields {
            Repeater {
                model: page.digits === 2 ? [0, 1, 3, 4] : [0, 1, 2, 3, 4]
                delegate: ColumnLayout {
                    id: ring
                    required property int modelData
                    required property int index
                    readonly property var choices: modelData < 3 ? [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] : modelData === 3 ? [0, 1, 2, 3, 4, 5, 6, 7, 10, 11] : [1, 2, 5, 6, 7, 8, 10, 11]
                    Layout.fillWidth: true
                    Layout.preferredWidth: 200
                    spacing: 4
                    Txt { text: ring.modelData < 3 ? qsTr("Chiffre %1").arg(ring.index + 1) : ring.modelData === 3 ? qsTr("Multiplicateur") : qsTr("Tolérance"); color: Theme.muted; font.pixelSize: Theme.small }
                    RowLayout {
                        spacing: 8
                        Rectangle { Layout.preferredWidth: 24; Layout.preferredHeight: 48; radius: 4; color: page.colors[page.bands[ring.modelData]]; border.color: Theme.outline }
                        Picker {
                            Layout.fillWidth: true
                            model: ring.choices.map(c => page.names[c] + (ring.modelData < 3 ? ", " + c
                                : ring.modelData === 3 ? ", × " + (c === 10 ? "0,1" : c === 11 ? "0,01" : Calc.si(Math.pow(10, c), "").trim())
                                : ", ± " + Calc.num(page.tolerances[String(c)]) + " %"))
                            currentIndex: ring.choices.indexOf(page.bands[ring.modelData])
                            Accessible.name: qsTr("Anneau %1").arg(ring.index + 1)
                            onActivated: index => page.setRing(ring.modelData, ring.choices[index])
                        }
                    }
                }
            }
        }
        ResultRow { main: true; label: qsTr("Résistance"); value: qsTr("%1 ± %2 %").arg(Calc.si(page.ohms, "Ω")).arg(Calc.num(page.tolerance)) }
        ResultRow { label: qsTr("Plage"); value: qsTr("%1 à %2").arg(Calc.si(page.ohms * (1 - page.tolerance / 100), "Ω")).arg(Calc.si(page.ohms * (1 + page.tolerance / 100), "Ω")) }
    }
    Card {
        title: qsTr("Marquage en clair")
        InputBox { id: marking; Layout.fillWidth: true; Layout.maximumWidth: 260; text: "472"; placeholderText: "472, 4K7, 01C, 104, 4n7"; inputMethodHints: Qt.ImhNoPredictiveText; Accessible.name: qsTr("Marquage lu sur le composant") }
        ResultRow { label: qsTr("Lu comme une résistance"); value: Calc.si(Calc.decodeR(marking.typed), "Ω") }
        ResultRow { label: qsTr("Lu comme un condensateur"); value: Calc.si(Calc.decodeC(marking.typed), "F") }
        Txt { Layout.fillWidth: true; color: Theme.muted; font.pixelSize: Theme.small; text: qsTr("Résistances CMS : 3 ou 4 chiffres, lettre R, K ou M à la place de la virgule, ou code EIA-96 (deux chiffres et une lettre).") }
    }
}
