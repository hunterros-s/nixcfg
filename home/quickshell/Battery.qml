// Battery level. Hovering opens a panel with power draw and power settings.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

BarItem {
    id: root

    required property var bar
    readonly property var battery: UPower.displayDevice
    readonly property int percent: Math.round(battery.percentage * 100)
    readonly property bool saving: PowerProfiles.profile === PowerProfile.PowerSaver

    // Read from the kernel while open; UPower only refreshes now and then.
    property real systemWatts: 0
    property real batteryWatts: 0
    property bool limited: false

    function duration(seconds) {
        const minutes = Math.round(seconds / 60);
        return `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
    }

    visible: battery.isLaptopBattery
    text: (UPower.onBattery ? ["\uf244", "\uf243", "\uf242", "\uf241", "\uf240"][Math.min(4, Math.floor(percent / 20))] : "\uf0e7") + ` ${percent}%`
    color: UPower.onBattery && percent <= 15 ? Theme.bad : saving ? Theme.good : Theme.text

    // Flips whatever UPower has now. It remembers the choice across restarts.
    Process {
        id: toggleLimit
        command: ["sh", "-c", `
            set -- org.freedesktop.UPower /org/freedesktop/UPower/devices/battery_macsmc_battery org.freedesktop.UPower.Device
            case $(busctl get-property "$@" ChargeThresholdEnabled) in
                "b true") new=false ;;
                "b false") new=true ;;
                *) exit 1 ;;
            esac
            busctl call "$@" EnableChargeThreshold b $new
        `]
        onExited: probe.running = true
    }

    Process {
        id: probe
        command: ["sh", "-c", `
            label=$(grep -lx "Total System Power" /sys/class/hwmon/hwmon*/power*_label | head -n1)
            cat "\${label%_label}_input"
            cat /sys/class/power_supply/macsmc-battery/power_now
            busctl get-property org.freedesktop.UPower /org/freedesktop/UPower/devices/battery_macsmc_battery org.freedesktop.UPower.Device ChargeThresholdEnabled
            cat /sys/class/leds/kbd_backlight/brightness /sys/class/leds/kbd_backlight/max_brightness
            systemctl is-active aurora-kbd-light.service
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length !== 6)
                    return;
                root.systemWatts = lines[0] / 1e6;
                root.batteryWatts = Math.abs(lines[1]) / 1e6;
                root.limited = lines[2] === "b true";
                keyboard.sync(lines[3] / lines[4], lines[5] === "active");
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: popup.visible
        onTriggered: probe.running = true
    }

    HoverPanel {
        id: popup
        bar: root.bar
        owner: root
        hold: keyboard.dragging

        PanelRow {
            label: "Mac is using"
            value: `${root.systemWatts.toFixed(1)} W`
        }
        PanelRow {
            label: root.batteryWatts < 0.05 ? "Battery" : UPower.onBattery ? "Draining at" : "Battery flow"
            value: root.batteryWatts < 0.05 ? "idle" : `${root.batteryWatts.toFixed(1)} W`
        }
        PanelRow {
            readonly property real seconds: UPower.onBattery ? root.battery.timeToEmpty : root.battery.timeToFull
            visible: seconds > 0
            label: UPower.onBattery ? "Time left" : "Full in"
            value: root.duration(seconds)
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.surface
        }

        PanelRow {
            label: "Power Saver"
            on: root.saving
            onClicked: PowerProfiles.profile = root.saving ? PowerProfile.Balanced : PowerProfile.PowerSaver
        }
        PanelRow {
            label: "80% limit"
            on: root.limited
            onClicked: if (!toggleLimit.running) toggleLimit.running = true
        }
        PanelRow {
            label: "Auto keyboard light"
            on: keyboard.auto
            onClicked: keyboard.toggleAuto()
        }
        KeyboardLight {
            id: keyboard
        }
    }
}
