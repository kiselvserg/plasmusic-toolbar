import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import QtQuick.Dialogs as QtDialogs
import org.kde.plasma.private.mpris as Mpris


KCM.SimpleKCM {
    id: generalConfigPage

    property alias cfg_choosePlayerAutomatically: choosePlayerAutomatically.checked
    property alias cfg_preferredPlayerIdentities: _preferredField.text
    property alias cfg_knownPlayerIdentities: _knownField.text
    property alias cfg_useCustomFont: customFontCheckbox.checked
    property alias cfg_customFont: fontDialog.fontChosen
    property alias cfg_volumeStep: volumeStepSpinbox.value
    property alias cfg_noMediaText: noMediaText.text
    property alias cfg_showWhenNoMedia: showWhenNoMedia.checked

    TextField { id: _preferredField; visible: false; text: "[]" }
    TextField { id: _knownField; visible: false; text: "[]" }

    readonly property var _preferredList: {
        try { return JSON.parse(cfg_preferredPlayerIdentities); }
        catch(e) { return []; }
    }

    Kirigami.FormLayout {
        id: form

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Playback source")
        }

        ButtonGroup {
            id: playerSourceRadio
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Player:")
            RadioButton {
                id: choosePlayerAutomatically
                text: i18n("Choose automatically")
                ButtonGroup.group: playerSourceRadio
            }
            Kirigami.ContextualHelpButton {
                toolTipText: i18n(
                    "The player will be chosen automatically based on the currently playing song. If two or more players are playing at the same time, the widget will choose the one that started playing first."
                )
            }
        }

        RowLayout {
            RadioButton {
                id: selectPreferredPlayer
                text: i18n("Always:")
                checked: !choosePlayerAutomatically.checked
                ButtonGroup.group: playerSourceRadio
            }

            Button {
                id: playerSelectionButton
                enabled: selectPreferredPlayer.checked
                text: {
                    if (_preferredList.length === 0) {
                        return i18n("Select players...");
                    }
                    return _preferredList.join(", ");
                }
                Layout.fillWidth: true

                onClicked: {
                    playerDropdown.open();
                }
            }

            Button {
                enabled: selectPreferredPlayer.checked
                icon.name: 'view-refresh'
                onClicked: {
                    sources.reload()
                }
            }

            Kirigami.ContextualHelpButton {
                toolTipText: i18n(
                    "Select one or more players to monitor. The widget will display information from the first available player in the list. If none of the selected players are running, the widget will use the multiplex source (automatically chosen from all available players)."
                )
            }
        }

        Popup {
            id: playerDropdown
            parent: Overlay.overlay
            anchors.centerIn: Overlay.overlay
            modal: false
            padding: 0
            implicitWidth: 300
            implicitHeight: Math.min(400, playerListColumn.implicitHeight + Kirigami.Units.smallSpacing * 2)
            clip: true
            focus: true

            background: Rectangle {
                radius: Kirigami.Units.smallSpacing
                color: Kirigami.Theme.backgroundColor
                border.color: Kirigami.Theme.textColor
                border.width: 1
            }

            Keys.onEscapePressed: playerDropdown.close()
            Keys.onReturnPressed: playerDropdown.close()

            onOpened: {
                sources.reload();
            }

            Column {
                id: playerListColumn
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing
                spacing: 0

                Repeater {
                    id: playerRepeater
                    model: sources.playerList

                    ItemDelegate {
                        width: playerDropdown.width - Kirigami.Units.smallSpacing * 2
                        highlighted: _preferredList.includes(modelData)

                        readonly property bool isChecked: _preferredList.includes(modelData)

                        contentItem: RowLayout {
                            spacing: Kirigami.Units.smallSpacing

                            Label {
                                text: modelData
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        onClicked: {
                            let sel = _preferredList;
                            let known = [];
                            try { known = JSON.parse(cfg_knownPlayerIdentities); } catch(e) {}

                            if (isChecked) {
                                const idx = sel.indexOf(modelData);
                                if (idx > -1) { sel.splice(idx, 1); }
                            } else {
                                if (!sel.includes(modelData)) { sel.push(modelData); }
                                if (!known.includes(modelData)) {
                                    known.push(modelData);
                                    cfg_knownPlayerIdentities = JSON.stringify(known);
                                }
                            }
                            cfg_preferredPlayerIdentities = JSON.stringify(sel);
                            playerSelectionButton.text = sel.length > 0 ? sel.join(", ") : i18n("Select players...");
                        }
                    }
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: playerRepeater.count === 0
                    text: i18n("No players available")
                    opacity: 0.5
                    padding: Kirigami.Units.largeSpacing
                }
            }
        }


        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Font customization")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Custom font:")

            CheckBox {
                id: customFontCheckbox
            }

            Button {
                text: i18n("Choose…")
                icon.name: "settings-configure"
                enabled: customFontCheckbox.checked
                onClicked: {
                    fontDialog.open()
                }
            }
        }

        Label {
            visible: customFontCheckbox.checked && fontDialog.fontChosen.family && fontDialog.fontChosen.pointSize
            text: i18n("%1pt %2", fontDialog.fontChosen.pointSize, fontDialog.fontChosen.family)
            textFormat: Text.PlainText
            font: fontDialog.fontChosen
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("No media found behavior")
        }

        CheckBox {
            id:showWhenNoMedia
            Kirigami.FormData.label: i18n("Show widget when no media found")
        }

        TextField {
            id: noMediaText
            Kirigami.FormData.label: i18n("Text displayed when no media found:")
            enabled: showWhenNoMedia.checked
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Controls behaviour")
        }

        SpinBox {
            id: volumeStepSpinbox
            Kirigami.FormData.label: i18n("Volume step:")
            from: 1
            to: 100
            textFromValue: function(text) { return text + "%"; }
            valueFromText: function(value) { return parseInt(value); }
        }
    }

    QtDialogs.FontDialog {
        id: fontDialog
        title: i18n("Choose a Font")
        modality: Qt.WindowModal
        parentWindow: generalConfigPage.Window.window
        property font fontChosen: Qt.font()
        onAccepted: {
            fontChosen = selectedFont
        }
    }

    QtObject {
        id: sources
        property var mpris2Model: Mpris.Mpris2Model {}
        property var playerList: []

        function reload() {
            let known = [];
            try { known = JSON.parse(cfg_knownPlayerIdentities); } catch(e) {}

            const CONTAINER_ROLE = Qt.UserRole + 1;
            const available = [];
            for (var i = 1; i < mpris2Model.rowCount(); i++) {
                const player = mpris2Model.data(mpris2Model.index(i, 0), CONTAINER_ROLE);
                if (player && player.identity) {
                    available.push(player.identity);
                }
            }

            const combined = known.slice();
            for (let j = 0; j < available.length; j++) {
                if (!combined.includes(available[j])) {
                    combined.push(available[j]);
                }
            }
            playerList = combined;
        }

        Component.onCompleted: reload()
    }
}
