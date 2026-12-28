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

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.62
        spacing: 16

        Rectangle {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            width: 300
            height: 44
            radius: 8
            color: Theme.surface
            border.width: 1
            border.color: root.lock.failed ? Theme.bad : input.text !== "" ? Theme.accent : Theme.surface

            transform: Translate {
                id: offset
            }

            Text {
                anchors.centerIn: parent
                visible: input.text === ""
                text: root.lock.checking ? "Checking…" : "Password"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: 15
            }

            TextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                focus: true
                clip: true
                enabled: !root.lock.checking
                echoMode: TextInput.Password
                passwordCharacter: "•"
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.text
                selectionColor: Theme.accent
                font.family: Theme.font
                font.pixelSize: 18
                cursorDelegate: Item {}
                onTextEdited: root.lock.failed = false
                onEnabledChanged: if (enabled) forceActiveFocus()
                onAccepted: {
                    root.lock.submit(text);
                    clear();
                }
                Keys.onEscapePressed: clear()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 40
            text: String.fromCodePoint(0xF0237)
            color: root.lock.failed ? Theme.bad : root.lock.touchReady ? Theme.accent : Theme.surface
            font.family: Theme.font
            font.pixelSize: 36
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.lock.status || (root.lock.touchReady ? "Touch ID or enter your password" : "Enter your password")
            textFormat: Text.PlainText
            color: root.lock.failed ? Theme.bad : Theme.dim
            font.family: Theme.font
            font.pixelSize: 14
        }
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

    Connections {
        target: root.lock
        function onRejected() { shake.restart(); }
    }

    SequentialAnimation {
        id: shake
        loops: 2
        NumberAnimation { target: offset; property: "x"; to: 10; duration: 50 }
        NumberAnimation { target: offset; property: "x"; to: -10; duration: 100 }
        NumberAnimation { target: offset; property: "x"; to: 0; duration: 50 }
    }
}
