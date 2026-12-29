import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: root

    required property var modelData
    readonly property real sideWidth: (width - Theme.notchWidth) / 2 - 12

    screen: modelData
    implicitHeight: Theme.barHeight
    color: Theme.glass
    BackgroundEffect.blurRegion: Region {
        width: root.width
        height: root.height
    }
    anchors {
        top: true
        left: true
        right: true
    }

    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Repeater {
            model: Niri.workspaces.filter(w => w.output === root.screen.name)

            Rectangle {
                required property var modelData
                width: modelData.is_active ? 32 : 22
                height: 22
                radius: 4
                color: modelData.is_urgent ? Theme.bad : modelData.is_active ? Theme.accent : Theme.surface

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.idx
                    color: parent.modelData.is_active ? Theme.bg : parent.modelData.active_window_id === null ? Theme.dim : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: Niri.action("focus-workspace", String(parent.modelData.idx))
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 6
            width: Math.max(0, Math.min(implicitWidth, root.sideWidth - x))
            text: Niri.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            visible: SystemTray.items.values.length > 0

            Repeater {
                model: SystemTray.items

                Image {
                    id: trayIcon
                    required property var modelData
                    width: 18
                    height: 18
                    sourceSize: Qt.size(36, 36)
                    source: modelData.icon

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => {
                            const item = trayIcon.modelData;
                            if (event.button === Qt.LeftButton && !item.onlyMenu) {
                                item.activate();
                            } else if (item.hasMenu) {
                                const pos = trayIcon.mapToItem(null, 0, Theme.barHeight);
                                item.display(root, pos.x, pos.y);
                            }
                        }
                    }
                }
            }
        }

        // Keep the screen awake while on.
        BarItem {
            id: keepAwake
            property bool awake: false
            text: "\uf0f4"
            color: awake ? Theme.good : Theme.dim
            onClicked: awake = !awake

            IdleInhibitor {
                window: root
                enabled: keepAwake.awake
            }
        }

        BarItem {
            readonly property var adapter: Bluetooth.defaultAdapter
            readonly property int count: Bluetooth.devices.values.filter(d => d.connected).length
            visible: adapter !== null
            text: count > 0 ? `\uf293 ${count}` : "\uf293"
            opacity: adapter?.enabled ? 1 : 0.4
            onClicked: Quickshell.execDetached(["overskride"])
            onRightClicked: adapter.enabled = !adapter.enabled
        }

        BarItem {
            readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
            readonly property var network: wifi?.networks.values.find(n => n.connected)
            text: network ? `\uf1eb  ${network.name}` : "\uf1eb  off"
            textFormat: Text.PlainText
            width: Math.min(implicitWidth, 160)
            elide: Text.ElideRight
            onClicked: Quickshell.execDetached(["ghostty", "-e", "nmtui"])
        }

        BarItem {
            readonly property var audio: Pipewire.defaultAudioSink?.audio
            text: !audio || audio.muted ? "\uf026  mute" : `\uf028  ${Math.round(audio.volume * 100)}%`
            onClicked: if (audio) audio.muted = !audio.muted
            onRightClicked: Quickshell.execDetached(["pwvucontrol"])
            onScrolled: direction => {
                if (audio)
                    audio.volume = Math.max(0, Math.min(1, audio.volume + direction * 0.05));
            }
        }

        Battery {
            bar: root
        }

        Bell {
            bar: root
        }

        BarItem {
            text: Qt.formatDateTime(clock.date, "ddd MMM d  HH:mm")
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
