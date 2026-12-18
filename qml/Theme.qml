// SPDX-License-Identifier: GPL-3.0-or-later
// Colours, type sizes and spacing. The palette is the lit glass dial of a valve receiver.
pragma Singleton
import QtQuick
import HamMemo

QtObject {
    readonly property bool dark: UserStore.theme === "dark" || (UserStore.theme === "system" && Platform.systemDark)

    readonly property color background: dark ? "#0E1817" : "#F1F4F0"
    readonly property color surface: dark ? "#172522" : "#FFFFFF"
    readonly property color surfaceHigh: dark ? "#21332E" : "#E5ECE7"
    readonly property color line: dark ? "#2F453F" : "#CAD5CE"
    readonly property color outline: dark ? "#6E8A82" : "#71857D"
    readonly property color ink: dark ? "#E9F0EB" : "#14211E"
    readonly property color muted: dark ? "#A3B8B1" : "#4E625B"
    readonly property color accent: dark ? "#F2B84B" : "#0B6355"
    readonly property color accentInk: dark ? "#1B1404" : "#FFFFFF"
    readonly property color accentSoft: dark ? "#3A3119" : "#D6E9E3"
    readonly property color good: dark ? "#76D096" : "#1B7440"
    readonly property color bad: dark ? "#FF9683" : "#B3261E"
    readonly property color needle: dark ? "#FF7A5C" : "#C8401F"

    readonly property string textFont: "Barlow"
    readonly property string dataFont: "B612"

    readonly property real scale: UserStore.textScale
    readonly property int caption: Math.round(13 * scale)
    readonly property int small: Math.round(14.5 * scale)
    readonly property int body: Math.round(16 * scale)
    readonly property int title: Math.round(20 * scale)
    readonly property int display: Math.round(27 * scale)

    readonly property int gap: 12
    readonly property int pad: 16
    readonly property int radius: 10
    readonly property int touch: 48
    readonly property int columnWidth: 720

    // Band plan categories. The text next to the colour always names the category too.
    function planColor(category: string): color {
        switch (category) {
        case "cw": return dark ? "#5B9BE6" : "#2F73C4"
        case "narrow": return dark ? "#7FB2C9" : "#4D8AA6"
        case "digi": return dark ? "#AE85E4" : "#7B4FC0"
        case "all": return dark ? "#6FB58F" : "#3F8F66"
        case "beacon": return dark ? "#EC6F86" : "#C43A57"
        case "sat": return dark ? "#3FC1C9" : "#0E8790"
        case "fm": return dark ? "#E0A23C" : "#B3740E"
        case "atv": return dark ? "#C58F76" : "#94593D"
        }
        return dark ? "#7C8A85" : "#8A9792"
    }
}
