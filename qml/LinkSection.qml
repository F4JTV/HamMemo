// SPDX-License-Identifier: GPL-3.0-or-later
// From the transmitter to the radiated power: cable, connectors, antenna gain, legal limits.
import QtQuick
import QtQuick.Layouts
import HamMemo

SectionBase {
    id: root

    favoriteId: ""

    readonly property var cableNames: [qsTr("Perte connue, en dB")].concat(Database.cables.map(c => c.name))
    readonly property string cable: cablePicker.currentIndex > 0 ? cableNames[cablePicker.currentIndex] : ""
    readonly property real hz: frequency.value
    readonly property real txWatts: power.unitIndex === 2 ? Calc.dbmToW(power.parsed) : power.value
    readonly property real cableDb: cable.length > 0 ? Database.cableLoss(cable, hz) * length.value / 100 : known.value
    readonly property real totalLoss: cableDb + (isNaN(extra.value) ? 0 : extra.value)
    readonly property real gainDbi: gain.unitIndex === 0 ? gain.parsed : gain.parsed + Calc.dipoleGain
    readonly property var out: Calc.radiated(txWatts, totalLoss, gainDbi)
    readonly property var limit: isNaN(hz) ? {} : Database.powerLimit(hz, UserStore.zone)
    readonly property var here: isNaN(hz) ? null : Database.describe(hz, UserStore.zone)
    readonly property var zone: Database.zone(UserStore.zone)

    function state(): var {
        return {
            frequency: frequency.typed, frequencyUnit: frequency.unitIndex, power: power.typed, powerUnit: power.unitIndex,
            cable: cable, length: length.typed, known: known.typed, extra: extra.typed, gain: gain.typed, gainUnit: gain.unitIndex
        }
    }
    function restore(s: var) {
        frequency.unitIndex = s.frequencyUnit ?? 1
        frequency.text = s.frequency ?? ""
        power.unitIndex = s.powerUnit ?? 0
        power.text = s.power ?? ""
        cablePicker.currentIndex = Math.max(0, cableNames.indexOf(s.cable ?? ""))
        length.text = s.length ?? ""
        known.text = s.known ?? ""
        extra.text = s.extra ?? ""
        gain.unitIndex = s.gainUnit ?? 0
        gain.text = s.gain ?? ""
    }
    function watts(w: real): string { return Calc.si(w, "W") }
    function dbm(w: real): string { return isNaN(w) ? "" : qsTr("%1 dBm").arg(Calc.fixed(Calc.wToDbm(w), 1)) }

    Component.onCompleted: {
        if (UserStore.lastLink.frequency !== undefined)
            restore(UserStore.lastLink)
        else
            restore({ frequency: "145,5", frequencyUnit: 1, power: "50", cable: "Ecoflex 10", length: "20", extra: "0,5", gain: "8" })
    }
    Timer {
        id: remember
        interval: 800
        onTriggered: if (!isNaN(root.out.eirp)) UserStore.lastLink = root.state()
    }
    Connections { target: root; function onOutChanged() { if (root.visible) remember.restart() } }

    // On a phone the result stays in sight while the fields are being filled.
    Rectangle {
        id: summary
        visible: !root.wide
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: visible ? 56 * Theme.scale : 0
        color: Theme.surface
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        Row {
            anchors.centerIn: parent
            spacing: 28
            Repeater {
                model: [[qsTr("PAR"), root.out.erp], [qsTr("PIRE"), root.out.eirp]]
                delegate: Row {
                    id: pair
                    required property var modelData
                    spacing: 8
                    Txt { anchors.baseline: amount.baseline; text: pair.modelData[0]; color: Theme.muted; wrapMode: Text.NoWrap }
                    Txt { id: amount; text: root.watts(pair.modelData[1]); color: Theme.accent; font.family: Theme.dataFont; font.pixelSize: Theme.title; wrapMode: Text.NoWrap }
                }
            }
        }
    }

    PageScroll {
        id: page
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: summary.top }
        source: Database.cableSource()
        note: qsTr("PIRE : puissance rapportée à l'antenne isotrope (gain en dBi). PAR : rapportée au dipôle (gain en dBd). Un dipôle a 2,15 dBi, donc PIRE = PAR + 2,15 dB, soit 1,64 fois. Le gain d'antenne est celui de la direction la plus favorable.")

        Txt {
            visible: root.wide
            text: qsTr("PAR et PIRE")
            font.pixelSize: Theme.display
            font.weight: Font.DemiBold
        }

        Card {
            title: qsTr("Station")
            RowLayout {
                visible: UserStore.profiles.length > 0
                Layout.fillWidth: true
                spacing: 8
                Picker {
                    id: profilePicker
                    Layout.fillWidth: true
                    model: UserStore.profiles
                    textRole: "name"
                    currentIndex: -1
                    displayText: currentIndex < 0 ? qsTr("Rappeler un profil") : currentText
                    Accessible.name: qsTr("Profil de station")
                    onActivated: index => {
                        root.restore(UserStore.profiles[index])
                        profileName.text = UserStore.profiles[index].name
                    }
                }
                IconButton {
                    text: qsTr("Supprimer ce profil")
                    iconName: "trash"
                    enabled: profilePicker.currentIndex >= 0
                    onClicked: {
                        const removed = UserStore.profiles[profilePicker.currentIndex]
                        UserStore.removeProfile(removed.name)
                        profilePicker.currentIndex = -1
                        Shell.message(qsTr("Profil « %1 » supprimé").arg(removed.name), () => UserStore.saveProfile(removed))
                    }
                }
            }
            Fields {
                NumField { id: frequency; label: qsTr("Fréquence"); units: [Units.frequency[1], Units.frequency[2], Units.frequency[3]]; unitIndex: 1; positive: true }
                NumField { id: power; objectName: "powerField"; label: qsTr("Puissance de l'émetteur"); units: [{ n: "W", f: 1 }, { n: "mW", f: 1e-3 }, { n: "dBm", f: 1 }]; positive: unitIndex !== 2; signed: unitIndex === 2 }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 200
                    Layout.alignment: Qt.AlignTop
                    spacing: 4
                    Txt { text: qsTr("Câble"); color: Theme.muted; font.pixelSize: Theme.small }
                    Picker { id: cablePicker; Layout.fillWidth: true; model: root.cableNames; Accessible.name: qsTr("Câble") }
                }
                NumField { id: length; visible: root.cable.length > 0; label: qsTr("Longueur du câble"); unit: "m" }
                NumField { id: known; visible: root.cable.length === 0; label: qsTr("Perte du câble"); unit: "dB" }
                NumField { id: extra; label: qsTr("Autres pertes : connecteurs, filtres"); unit: "dB" }
                NumField { id: gain; label: qsTr("Gain de l'antenne"); units: [{ n: "dBi", f: 1 }, { n: "dBd", f: 1 }]; signed: true }
            }
        }

        Card {
            title: qsTr("De l'émetteur à l'antenne")
            spacing: 0
            StageRow { first: true; name: qsTr("Émetteur"); watts: root.watts(root.txWatts); level: root.dbm(root.txWatts) }
            StageRow {
                change: isNaN(root.totalLoss) ? qsTr("Perte inconnue, vérifier les champs") : qsTr("− %1 dB").arg(Calc.fixed(root.totalLoss, 2)); loss: true
                how: {
                    if (isNaN(root.totalLoss))
                        return ""
                    const cable = root.cable.length > 0 ? qsTr("%1, %2 m").arg(root.cable).arg(length.typed || "0") : qsTr("câble")
                    return qsTr("%1 : %2 dB ; autres : %3 dB").arg(cable).arg(Calc.fixed(root.cableDb, 2)).arg(Calc.fixed(root.totalLoss - root.cableDb, 2))
                }
                name: qsTr("À l'entrée de l'antenne"); watts: root.watts(root.out.antenna); level: root.dbm(root.out.antenna)
            }
            StageRow {
                change: qsTr("%1 dBd").arg(Calc.fixed(root.gainDbi - Calc.dipoleGain, 2)); how: qsTr("gain par rapport au dipôle")
                name: qsTr("PAR"); watts: root.watts(root.out.erp); level: root.dbm(root.out.erp); strong: true
            }
            StageRow {
                last: true
                change: qsTr("+ %1 dB").arg(Calc.fixed(Calc.dipoleGain, 2)); how: qsTr("du dipôle à l'isotrope")
                name: qsTr("PIRE"); watts: root.watts(root.out.eirp); level: root.dbm(root.out.eirp); strong: true
            }
        }

        Notice {
            readonly property bool over: root.limit.eirp !== undefined ? root.out.eirp > root.limit.eirp * 1.0005
                                       : root.limit.watts !== undefined ? root.txWatts > root.limit.watts * 1.0005 : false
            visible: root.here !== null && !isNaN(root.out.eirp)
            kind: !root.here || !root.here.allowed || over ? "bad" : root.limit.eirp !== undefined || root.limit.watts !== undefined ? "good" : "info"
            text: {
                if (!root.here || isNaN(root.out.eirp))
                    return ""
                if (!root.here.allowed)
                    return qsTr("%1 est hors des bandes amateurs (%2).").arg(root.here.label).arg(root.zone.short)
                if (root.limit.eirp !== undefined)
                    return qsTr("Bande %1 : limite de %2 W PIRE. Vous rayonnez %3.").arg(root.here.bandName).arg(root.limit.eirp).arg(root.watts(root.out.eirp))
                if (root.limit.watts !== undefined)
                    return qsTr("Bande %1 : limite de %2 W crête à la sortie de l'émetteur, réglé à %3. Le gain de l'antenne n'est pas limité.").arg(root.here.bandName).arg(root.limit.watts).arg(root.watts(root.txWatts))
                return qsTr("Bande %1 : la puissance maximale dépend de l'administration nationale.").arg(root.here.bandName)
            }
        }
        Notice {
            visible: root.zone.france === true && root.out.erp > 5
            text: qsTr("PAR supérieure à 5 W : une station fixe se déclare à l'ANFR dans les 2 mois. Portable et mobile ne sont pas concernés.")
        }

        Card {
            title: qsTr("Enregistrer ce profil")
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                InputBox {
                    id: profileName
                    Layout.fillWidth: true
                    mono: false
                    placeholderText: qsTr("Nom, par exemple : Portable 2 m")
                    Accessible.name: qsTr("Nom du profil")
                    onAccepted: if (save.enabled) save.clicked()
                }
                ActionButton {
                    id: save
                    text: qsTr("Enregistrer")
                    primary: true
                    enabled: profileName.typed.trim().length > 0 && !isNaN(root.out.eirp)
                    onClicked: {
                        const p = root.state()
                        p.name = profileName.typed.trim()
                        UserStore.saveProfile(p)
                        Shell.message(qsTr("Profil « %1 » enregistré").arg(p.name), null)
                    }
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            ActionButton { text: qsTr("Distance de sécurité"); onClicked: Shell.open("safety", String(root.out.eirp) + ";" + String(root.hz)) }
            ActionButton { text: qsTr("Bilan de liaison"); onClicked: Shell.open("linkbudget", String(root.out.eirp) + ";" + String(root.hz)) }
        }
    }
}
