// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import HamMemo

Picker {
    id: root

    model: Database.zones
    textRole: "name"
    currentIndex: Database.zones.findIndex(z => z.id === UserStore.zone)
    Accessible.name: qsTr("Région ou territoire")
    onActivated: index => UserStore.zone = Database.zones[index].id
}
