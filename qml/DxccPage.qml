// SPDX-License-Identifier: GPL-3.0-or-later
// Entity of a call sign, and the list of countries.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import HamMemo

Item {
    id: page

    property string argument
    readonly property var home: Calc.position(UserStore.locator)
    readonly property var match: Database.callsign(box.typed)
    readonly property var countries: Database.countries(match.prefix && Database.countries(box.typed).length === 0 ? "" : box.typed)

    onArgumentChanged: if (argument.length > 0) box.text = argument
    function place(e: var): string {
        if (!home.ok)
            return ""
        const p = Calc.path(home.lat, home.lon, e.lat, e.lon)
        return qsTr("%1 km, azimut %2° %3").arg(Calc.fixed(p.km, 0)).arg(Calc.fixed(p.bearing, 0)).arg(Calc.compass(p.bearing))
    }
    function zones(e: var): string { return qsTr("%1, CQ %2, UIT %3").arg(e.continent).arg(e.cq).arg(e.itu) }

    ColumnLayout {
        anchors { fill: parent; topMargin: Theme.pad }
        spacing: Theme.gap

        InputBox {
            id: box
            Layout.fillWidth: true
            Layout.maximumWidth: Theme.columnWidth
            Layout.leftMargin: Theme.pad
            Layout.rightMargin: Theme.pad
            placeholderText: qsTr("Indicatif, préfixe ou pays")
            inputMethodHints: Qt.ImhNoPredictiveText
            Accessible.name: placeholderText
            onTypedChanged: list.positionViewAtBeginning()
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: page.countries
            reuseItems: true
            bottomMargin: Theme.pad
            ScrollBar.vertical: ScrollBar {}

            header: Item {
                width: ListView.view.width
                height: top.implicitHeight + Theme.gap
                onHeightChanged: Qt.callLater(() => list.positionViewAtBeginning())
                ColumnLayout {
                    id: top
                    x: Theme.pad
                    width: Math.min(parent.width - 2 * Theme.pad, Theme.columnWidth)
                    spacing: Theme.gap
                    Card {
                        visible: page.match.prefix !== undefined && box.typed.trim().length > 0
                        title: qsTr("%1 : %2").arg(box.typed.trim().toUpperCase()).arg(page.match.name ?? "")
                        ResultRow { label: qsTr("Préfixe reconnu"); value: page.match.matched ?? "—" }
                        ResultRow { label: qsTr("Continent"); value: page.match.continent ?? "—" }
                        ResultRow { label: qsTr("Zone CQ, zone UIT"); value: page.match.prefix ? page.match.cq + " / " + page.match.itu : "—" }
                        ResultRow { visible: page.home.ok && page.match.prefix !== undefined; label: qsTr("Depuis %1").arg(UserStore.locator.toUpperCase()); value: page.match.prefix ? page.place(page.match) : "—" }
                        Txt { visible: page.match.wae === true; Layout.fillWidth: true; text: qsTr("Compte pour le diplôme WAE, pas comme entité DXCC."); color: Theme.muted; font.pixelSize: Theme.small }
                    }
                    Txt {
                        Layout.fillWidth: true
                        color: Theme.muted
                        font.pixelSize: Theme.small
                        text: page.countries.length > 0 ? qsTr("%1 entités. Source : Jim Reisert AD1C, country-files.com.").arg(page.countries.length) : qsTr("Aucun pays à ce nom.")
                    }
                }
            }
            delegate: ListRow {
                required property var modelData
                x: 2
                width: Math.min(ListView.view.width - 4, Theme.columnWidth + Theme.pad)
                leadWidth: 76 * Theme.scale
                lead: modelData.prefix
                title: modelData.name
                subtitle: [page.zones(modelData), page.place(modelData)].filter(t => t).join(" ; ")
                onClicked: box.text = modelData.prefix
            }
        }
    }
}
