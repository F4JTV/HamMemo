// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import HamMemo

PageScroll {
    id: page

    Txt {
        text: qsTr("Réglages")
        visible: page.width > 800
        font.pixelSize: Theme.display
        font.weight: Font.DemiBold
    }
    Card {
        title: qsTr("Région ou territoire")
        ZonePicker { Layout.fillWidth: true }
        Txt {
            Layout.fillWidth: true
            font.pixelSize: Theme.small
            color: Theme.muted
            text: qsTr("Sert aux limites de bande, aux plans de bande, à la recherche et au contrôle de la PAR.")
        }
    }
    Card {
        title: qsTr("Ma station")
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Txt { text: qsTr("Locator"); color: Theme.muted; font.pixelSize: Theme.small }
            InputBox {
                id: locator
                Layout.preferredWidth: 220
                placeholderText: "JN33"
                inputMethodHints: Qt.ImhNoPredictiveText
                error: typed.length > 0 && !Calc.position(typed).ok
                Accessible.name: qsTr("Mon locator")
                objectName: "locatorBox"
                // Set once: a binding to UserStore would rewrite the field while the keyboard is composing.
                Component.onCompleted: text = UserStore.locator
                onUserEdited: if (!error) UserStore.locator = typed
            }
            Txt {
                Layout.fillWidth: true
                font.pixelSize: Theme.small
                color: locator.error ? Theme.bad : Theme.muted
                text: locator.error ? qsTr("Locator attendu sur 2, 4, 6 ou 8 caractères, par exemple JN18EU.")
                                    : qsTr("Point de départ des azimuts et des distances, dans le calcul de distance et les pays DXCC.")
            }
        }
    }
    Card {
        title: qsTr("Affichage")
        Txt { text: qsTr("Thème"); color: Theme.muted; font.pixelSize: Theme.small }
        Chips {
            Layout.fillWidth: true
            model: [{ id: "system", text: qsTr("Système") }, { id: "light", text: qsTr("Clair") }, { id: "dark", text: qsTr("Sombre") }]
            current: UserStore.theme
            onPicked: id => UserStore.theme = id
        }
        Txt { text: qsTr("Taille du texte"); color: Theme.muted; font.pixelSize: Theme.small }
        Chips {
            Layout.fillWidth: true
            model: [{ id: "1", text: qsTr("Normale") }, { id: "1.15", text: qsTr("Grande") }, { id: "1.3", text: qsTr("Très grande") }]
            current: String(UserStore.textScale)
            onPicked: id => UserStore.textScale = Number(id)
        }
    }
    Card {
        title: qsTr("À propos")
        Txt { Layout.fillWidth: true; text: qsTr("HamMemo %1, Qt %2").arg(Platform.version).arg(Platform.qtVersion) }
        Txt {
            Layout.fillWidth: true
            font.pixelSize: Theme.small
            color: Theme.muted
            text: qsTr("Logiciel libre, licence GPL 3. Fonctionne sans connexion et n'envoie aucune donnée.")
        }
        Txt {
            Layout.fillWidth: true
            font.pixelSize: Theme.small
            color: Theme.muted
            text: qsTr("Données : ") + Database.sources.join(" ; ") + " ; " + Database.spotSource() + qsTr(" ; pays DXCC : Jim Reisert AD1C ; polices Barlow et B612 (OFL).")
        }
        Txt {
            Layout.fillWidth: true
            font.pixelSize: Theme.small
            color: Theme.muted
            text: qsTr("Cet aide-mémoire ne remplace pas les textes officiels.")
        }
    }
}
