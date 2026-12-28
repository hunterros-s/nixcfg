// Keyboard backlight slider.
import QtQuick
import Quickshell.Io

Item {
    id: root

    property real value: 0
    property int wanted: -1
    // Whether the ambient light service is running and in charge.
    property bool auto: false
    readonly property alias dragging: mouse.pressed

    width: parent?.width ?? 0
    height: 26

    function set(fraction) {
        value = Math.max(0, Math.min(1, fraction));
        wanted = Math.round(value * 100);
        if (!setter.running)
            apply();
    }

    // One brightnessctl at a time; a drag only sends the latest position.
    function apply() {
        // Take over from the service first, or it would drift away from this level.
        const stop = auto ? "systemctl --no-ask-password stop aurora-kbd-light.service; " : "";
        setter.command = ["sh", "-c", `${stop}brightnessctl --quiet --device=kbd_backlight set ${wanted}%`];
        auto = false;
        wanted = -1;
        setter.running = true;
    }

    // Called with the real level, which the ambient light service also changes.
    function sync(fraction, running) {
        if (dragging || setter.running || switcher.running)
            return;
        value = fraction;
        auto = running;
    }

    function toggleAuto() {
        if (setter.running || switcher.running)
            return;
        switcher.command = ["systemctl", "--no-ask-password", auto ? "stop" : "start", "aurora-kbd-light.service"];
        switcher.running = true;
    }

    Process {
        id: switcher
    }

    Process {
        id: setter
        onExited: if (root.wanted >= 0) root.apply()
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "Keyboard"
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }

    Rectangle {
        id: track
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 120
        height: 6
        radius: 3
        color: Theme.surface

        Rectangle {
            width: parent.width * root.value
            height: parent.height
            radius: 3
            color: Theme.accent
        }

        Rectangle {
            x: (parent.width - width) * root.value
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            radius: 7
            color: Theme.text
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            anchors.margins: -10
            onPressed: event => root.set((event.x - 10) / track.width)
            onPositionChanged: event => root.set((event.x - 10) / track.width)
        }
    }
}
