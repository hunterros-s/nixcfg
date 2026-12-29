// Volume and brightness popup. Brightness comes in over IPC from the niri
// binds, because the ambient light service changes it all the time.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland

Scope {
    id: root

    property string icon: ""
    property real value: 0
    property bool shown: false
    property bool armed: false
    readonly property var audio: Pipewire.defaultAudioSink?.audio

    function show(newIcon, newValue) {
        icon = newIcon;
        value = newValue;
        shown = true;
        hide.restart();
    }

    function showVolume() {
        if (armed && audio)
            show(audio.muted ? "\uf026" : "\uf028", audio.muted ? 0 : audio.volume);
    }

    // Audio values only update for tracked nodes; the bar relies on this too.
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Connections {
        target: root.audio ?? null
        function onVolumesChanged() { root.showVolume(); }
        function onMutedChanged() { root.showVolume(); }
    }

    // Stay quiet while PipeWire reports its initial state.
    Timer {
        interval: 2000
        running: true
        onTriggered: root.armed = true
    }

    Timer {
        id: hide
        interval: 1200
        onTriggered: root.shown = false
    }

    IpcHandler {
        target: "osd"
        function brightness(percent: int): void {
            root.show("\uf185", percent / 100);
        }
    }

    LazyLoader {
        active: root.shown

        PanelWindow {
            anchors.bottom: true
            margins.bottom: 80
            exclusionMode: ExclusionMode.Ignore
            implicitWidth: 260
            implicitHeight: 48
            color: "transparent"
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Overlay
            BackgroundEffect.blurRegion: Region {
                item: pill
                radius: pill.radius
            }

            Rectangle {
                id: pill
                anchors.fill: parent
                radius: 10
                color: Theme.glass

                Text {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.icon
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: 18
                }

                Rectangle {
                    x: 48
                    width: 196
                    height: 6
                    radius: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.surface

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, root.value))
                        height: parent.height
                        radius: 3
                        color: Theme.accent
                    }
                }
            }
        }
    }
}
