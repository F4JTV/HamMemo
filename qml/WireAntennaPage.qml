// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property real half: 0.5 * Calc.wavelength(f.value)           // free-space half wave
    readonly property real k: Math.max(0.5, Math.min(1.05, factor.parsed / 100))
    readonly property string type: kind.current
    readonly property bool wire: type === "dipole" || type === "vee"
    readonly property real arm: half * k / 2
    readonly property var defaults: ({ dipole: 95, vee: 95, vertical: 95, fiveeighth: 95, efhw: 95, loop: 102, quad: 102, jpole: 96 })
    readonly property var parts: {
        const h = half, m = v => Calc.si(v, "m")
        switch (type) {
        case "dipole": return [["A", qsTr("Longueur totale"), m(2 * arm)], ["B", qsTr("Chaque brin"), m(arm)], ["", qsTr("Impédance"), qsTr("73 Ω en espace libre")]]
        case "vee": {
            const a = angle.value / 2 * Math.PI / 180
            return [["A", qsTr("Longueur totale du fil"), m(2 * arm)], ["B", qsTr("Chaque brin"), m(arm)], ["C", qsTr("Écart au sol entre les extrémités"), m(2 * arm * Math.sin(a))],
                    ["D", qsTr("Hauteur des extrémités"), m(height.value - arm * Math.cos(a))], ["", qsTr("Impédance"), qsTr("environ 60 Ω à 120°, 45 Ω à 90°, selon la hauteur")]]
        }
        case "vertical": return [["A", qsTr("Brin vertical"), m(h * k / 2)], ["B", qsTr("Chaque radian"), m(h * k / 2)], ["", qsTr("Impédance"), qsTr("environ 22 Ω, radians horizontaux ; 50 Ω, radians inclinés à 45° vers le bas ; 36 Ω sur un sol parfait")]]
        case "fiveeighth": return [["A", qsTr("Brin vertical"), m(h * 1.25 * k)], ["B", qsTr("Radians, quart d'onde"), m(h * k / 2)], ["", qsTr("Adaptation"), qsTr("bobine en série à la base")]]
        case "efhw": return [["A", qsTr("Fil demi-onde"), m(h * k)], ["B", qsTr("Contrepoids, 0,05 λ"), m(0.1 * h)], ["", qsTr("Adaptation"), qsTr("transformateur 49 : 1 ou 64 : 1")]]
        case "loop": return [["A", qsTr("Périmètre"), m(2 * h * k)], ["B", qsTr("Côté du triangle"), m(2 * h * k / 3)], ["C", qsTr("Côté du carré"), m(2 * h * k / 4)], ["", qsTr("Impédance"), qsTr("100 à 120 Ω, ligne λ/4 en 75 Ω")]]
        case "quad": return [["A", qsTr("Côté du radiateur"), m(2 * h * k / 4)], ["B", qsTr("Côté du réflecteur, + 2,5 %"), m(2 * h * k * 1.025 / 4)], ["C", qsTr("Espacement, 0,15 λ"), m(0.3 * h)], ["", qsTr("Périmètre du radiateur"), m(2 * h * k)]]
        }
        return [["A", qsTr("Grand brin, 3/4 λ"), m(1.5 * h * k)], ["B", qsTr("Ligne d'adaptation, λ/4"), m(h * k / 2)], ["C", qsTr("Prise du câble, depuis le bas"), qsTr("environ %1, à régler").arg(m(h * k / 20))]]
    }
    note: qsTr("Dimensions de départ : le sol, la hauteur, l'isolant et le diamètre du fil les déplacent de quelques pour cent. Couper long, puis régler au VNA ou au ROS-mètre.")

    Chips { id: kind; Layout.fillWidth: true; current: "dipole"
        model: [{ id: "dipole", text: qsTr("Dipôle") }, { id: "vee", text: qsTr("V inversé") }, { id: "vertical", text: qsTr("Quart d'onde") }, { id: "fiveeighth", text: "5/8 λ" }, { id: "efhw", text: "EFHW" }, { id: "loop", text: qsTr("Boucle") }, { id: "quad", text: qsTr("Quad 2 él.") }, { id: "jpole", text: "J-pole" }]
        onPicked: id => factor.text = String(page.defaults[id]) }
    Fields {
        NumField { id: f; label: qsTr("Fréquence"); text: "14,15"; units: [Units.frequency[1], Units.frequency[2]]; unitIndex: 1; positive: true }
        NumField { id: factor; label: qsTr("Longueur par rapport à la théorie"); text: "95"; unit: "%"; positive: true }
        NumField { id: angle; visible: page.type === "vee"; label: qsTr("Angle entre les brins"); text: "120"; unit: "°"; positive: true }
        NumField { id: height; visible: page.type === "vee"; label: qsTr("Hauteur du sommet"); text: "10"; unit: "m"; positive: true }
    }
    Card {
        AntennaSketch { Layout.fillWidth: true; type: page.type; angle: isNaN(angle.value) ? 120 : angle.value }
        Repeater {
            model: page.parts
            delegate: ResultRow { required property var modelData; label: modelData[0] ? modelData[0] + " : " + modelData[1] : modelData[1]; value: isNaN(page.half) ? "—" : modelData[2] }
        }
    }
    GroupCard {
        visible: page.wire
        title: qsTr("Chaque brin, bande par bande")
        note: qsTr("Pour un dipôle à cosses ou en éventail, avec le coefficient ci-dessus. Longueur comptée depuis le centre.")
        Repeater {
            model: [["80 m", 3.65e6], ["60 m", 5.359e6], ["40 m", 7.1e6], ["30 m", 10.125e6], ["20 m", 14.175e6], ["17 m", 18.118e6], ["15 m", 21.225e6], ["12 m", 24.94e6], ["10 m", 28.4e6], ["6 m", 50.2e6]]
            delegate: SheetRow {
                required property var modelData
                required property int index
                first: index === 0
                leadWidth: 64 * Theme.scale
                layout: "mono"
                row: [modelData[0], Calc.si(0.25 * Calc.wavelength(modelData[1]) * page.k, "m"), qsTr("à %1").arg(Calc.freq(modelData[1]))]
            }
        }
    }
}
