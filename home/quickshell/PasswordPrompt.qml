// Password box with the Touch ID state below it, for the lock screen and admin
// prompts. `auth` has status, failed, checking, touchReady, submit(), rejected.
import QtQuick

Column {
    id: root

    required property var auth
    // Escape on an empty box.
    signal escaped

    spacing: 16

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 300
        height: 44
        radius: 8
        color: Theme.surface
        border.width: 1
        border.color: root.auth.failed ? Theme.bad : input.text !== "" ? Theme.accent : Theme.surface

        transform: Translate {
            id: offset
        }

        Text {
            anchors.centerIn: parent
            visible: input.text === ""
            text: root.auth.checking ? "Checking…" : "Password"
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
            enabled: !root.auth.checking
            echoMode: TextInput.Password
            passwordCharacter: "•"
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text
            selectionColor: Theme.accent
            font.family: Theme.font
            font.pixelSize: 18
            cursorDelegate: Item {}
            onTextEdited: root.auth.failed = false
            onEnabledChanged: if (enabled) forceActiveFocus()
            onAccepted: {
                root.auth.submit(text);
                clear();
            }
            Keys.onEscapePressed: {
                if (text === "")
                    root.escaped();
                clear();
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        height: 40
        text: String.fromCodePoint(0xF0237)
        color: root.auth.failed ? Theme.bad : root.auth.touchReady ? Theme.accent : Theme.surface
        font.family: Theme.font
        font.pixelSize: 36
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.auth.status || (root.auth.touchReady ? "Touch ID or enter your password" : "Enter your password")
        textFormat: Text.PlainText
        color: root.auth.failed ? Theme.bad : Theme.dim
        font.family: Theme.font
        font.pixelSize: 14
    }

    Connections {
        target: root.auth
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
