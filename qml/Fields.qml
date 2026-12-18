// SPDX-License-Identifier: GPL-3.0-or-later
// Input fields side by side when there is room, stacked on a phone.
import QtQuick
import QtQuick.Layouts
import HamMemo

GridLayout {
    Layout.fillWidth: true
    columns: width >= 460 * Theme.scale ? 2 : 1
    columnSpacing: 20
    rowSpacing: 14
}
