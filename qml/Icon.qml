// SPDX-License-Identifier: GPL-3.0-or-later
// Line icons on a 24 x 24 grid, tinted with one colour.
import QtQuick
import QtQuick.Shapes
import HamMemo

Item {
    id: root

    property string name
    property color color: Theme.ink
    property bool filled: false
    property int size: 24

    readonly property var paths: ({
        "bands": "M3 19 V11 M8 19 V5 M13 19 V14 M18 19 V8 M2 21.5 H22",
        "memo": "M12 6.5 C10 5 6.5 4.5 3 5 V18.5 C6.5 18 10 18.5 12 20 C14 18.5 17.5 18 21 18.5 V5 C17.5 4.5 14 5 12 6.5 V20",
        "convert": "M4 8.5 H19 L15 4.5 M20 15.5 H5 L9 19.5",
        "link": "M12 21 V11 M8.5 21 H15.5 M8.8 14.2 A4.5 4.5 0 0 1 8.8 7.8 M15.2 7.8 A4.5 4.5 0 0 1 15.2 14.2 M6 17 A8.5 8.5 0 0 1 6 5 M18 5 A8.5 8.5 0 0 1 18 17 M12 11.01 V10.99",
        "mine": "M12 12 A4 4 0 1 0 12 4 A4 4 0 1 0 12 12 Z M4 20.5 C4.8 16.5 8 15 12 15 C16 15 19.2 16.5 20 20.5",
        "search": "M10.5 17 A6.5 6.5 0 1 0 10.5 4 A6.5 6.5 0 1 0 10.5 17 Z M15.5 15.5 L20.5 20.5",
        "settings": "M4 7 H11 M17 7 H20 M4 17 H7 M13 17 H20 M14 9.5 A2.5 2.5 0 1 0 14 4.5 A2.5 2.5 0 1 0 14 9.5 Z M10 19.5 A2.5 2.5 0 1 0 10 14.5 A2.5 2.5 0 1 0 10 19.5 Z",
        "back": "M15 4.5 L7.5 12 L15 19.5",
        "next": "M9 4.5 L16.5 12 L9 19.5",
        "down": "M5 9 L12 16 L19 9",
        "close": "M5.5 5.5 L18.5 18.5 M18.5 5.5 L5.5 18.5",
        "star": "M12 3.5 L14.6 9.1 L20.7 9.8 L16.2 14 L17.4 20 L12 17 L6.6 20 L7.8 14 L3.3 9.8 L9.4 9.1 Z",
        "plus": "M12 5 V19 M5 12 H19",
        "minus": "M5 12 H19",
        "trash": "M4.5 7 H19.5 M9 7 V4.5 H15 V7 M6.5 7 L7.5 20 H16.5 L17.5 7 M10.3 10.5 V16.5 M13.7 10.5 V16.5",
        "edit": "M4 20 L5 15.5 L16 4.5 L19.5 8 L8.5 19 Z",
        "check": "M4.5 12.5 L10 18 L19.5 6.5",
        "warning": "M12 4 L21.5 20 H2.5 Z M12 10 V14.5 M12 17.2 V17.4",
        "copy": "M9 9 H19.5 V20.5 H9 Z M15 9 V4.5 H4.5 V15 H9",
        "position": "M12 18.5 A6.5 6.5 0 1 0 12 5.5 A6.5 6.5 0 1 0 12 18.5 Z M12 2.5 V5.5 M12 18.5 V21.5 M2.5 12 H5.5 M18.5 12 H21.5 M12 13.5 A1.5 1.5 0 1 0 12 10.5 A1.5 1.5 0 1 0 12 13.5 Z"
    })

    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft

        ShapePath {
            strokeColor: root.color
            strokeWidth: 1.8
            fillColor: root.filled ? root.color : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.paths[root.name] ?? "" }
        }
    }
}
