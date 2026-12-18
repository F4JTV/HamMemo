// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.Basic
import HamMemo

ApplicationWindow {
    id: window

    width: 1120
    height: 780
    minimumWidth: 340
    minimumHeight: 460
    visible: true
    title: "HamMemo"
    color: Theme.background

    font.family: Theme.textFont
    font.pixelSize: Theme.body
    palette.window: Theme.surface
    palette.windowText: Theme.ink
    palette.base: Theme.surface
    palette.text: Theme.ink
    palette.button: Theme.surfaceHigh
    palette.buttonText: Theme.ink
    palette.highlight: Theme.accentSoft
    palette.highlightedText: Theme.ink
    palette.placeholderText: Theme.muted
    palette.light: Theme.background
    palette.midlight: Theme.line
    palette.mid: Theme.outline
    palette.dark: Theme.muted

    onClosing: close => {
        if (Platform.mobile && view.canGoBack) {
            close.accepted = false
            view.goBack()
        }
    }

    AppView {
        id: view
        objectName: "view"
        anchors.fill: parent
        focus: true
    }

    Binding {
        target: statusBar
        property: "dark"
        value: Theme.dark
    }
    QtObject {
        id: statusBar
        property bool dark: false
        onDarkChanged: Platform.setDarkTheme(dark)
        Component.onCompleted: Platform.setDarkTheme(dark)
    }
}
