// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page
    readonly property var freqs: [["7", 7e6], ["14", 14e6], ["28", 28e6], ["50", 50e6], ["144", 144e6], ["432", 432e6], ["1296", 1296e6], ["2400", 2400e6]]
    readonly property real hz: freqs.find(f => f[0] === band.current)[1]
    source: Database.cableSource()
    note: qsTr("Atténuation à 20 °C sur charge adaptée. Entre deux points du constructeur, la valeur est interpolée.")
    Txt { text: qsTr("Fréquence, en MHz"); color: Theme.muted; font.pixelSize: Theme.small }
    Chips { id: band; Layout.fillWidth: true; current: "144"; model: page.freqs.map(f => ({ id: f[0], text: f[0] })) }
    GroupCard {
        Repeater {
            model: Database.cables
            delegate: ListRow {
                required property var modelData
                Layout.fillWidth: true
                title: modelData.name
                subtitle: qsTr("%1 Ω, ø %2 mm, vélocité %3").arg(modelData.z).arg(Calc.num(modelData.od)).arg(Calc.num(modelData.vf))
                badge: qsTr("%1 dB/100 m").arg(Calc.num(Database.cableLoss(modelData.name, page.hz), 3))
                onClicked: Shell.open("coaxloss", modelData.name)
            }
        }
    }
}
