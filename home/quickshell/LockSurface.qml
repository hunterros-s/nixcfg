import QtQuick
import Quickshell
import Quickshell.Services.UPower

Item {
    id: root

    required property var lock

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2
        spacing: 4

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 96
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "dddd, MMMM d")
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: 20
        }
    }

    PasswordPrompt {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.62
        auth: root.lock
    }

    Text {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 20
        visible: UPower.displayDevice.isLaptopBattery
        text: `${UPower.onBattery ? "\uf240" : "\uf0e7"} ${Math.round(UPower.displayDevice.percentage * 100)}%`
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
}
