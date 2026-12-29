// Asks for the password or Touch ID when something needs admin rights.
//
// polkit runs one PAM conversation at a time: password first, then Touch ID
// (hosts/darwin/desktop.nix). Answering with an empty password goes straight to
// Touch ID. A password typed meanwhile stops that helper; the prompt then comes
// back by itself and gets the password.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit
import Quickshell.Wayland

Scope {
    id: root

    readonly property var flow: agent.flow
    property string status: ""
    property bool failed: false
    property bool touchReady: false
    readonly property bool checking: sent || pending !== ""

    property string pending: ""
    property bool sent: false
    property bool touchUsable: true

    signal rejected

    function reset() {
        status = "";
        failed = false;
        touchReady = false;
        pending = "";
        sent = false;
        touchUsable = true;
    }

    function complain(text) {
        status = text;
        failed = true;
        rejected();
    }

    function submit(text) {
        if (text === "" || checking || !flow)
            return;
        status = "";
        pending = text;
        if (flow.isResponseRequired)
            answer();
        else
            stopHelper.running = true;
    }

    function cancel() {
        flow?.cancelAuthenticationRequest();
        // Otherwise Touch ID stays busy until the helper gives up.
        stopHelper.running = true;
    }

    // The system is asking for a password.
    function answer() {
        if (pending !== "") {
            const text = pending;
            sent = true;
            pending = "";
            flow.submit(text);
        } else if (touchUsable) {
            flow.submit("");
        }
    }

    PolkitAgent {
        id: agent
        onFlowChanged: {
            root.reset();
            if (flow?.isResponseRequired)
                root.answer();
        }
    }

    Connections {
        target: root.flow

        function onIsResponseRequiredChanged() {
            if (root.flow.isResponseRequired)
                root.answer();
        }

        function onSupplementaryMessageChanged() {
            const message = root.flow.supplementaryMessage;
            if (message === "")
                return;
            if (message === "Trying Touch ID") {
                // Sent by our PAM stack once the password was refused.
                if (root.sent) {
                    root.sent = false;
                    root.complain("Wrong password");
                }
            } else if (!root.flow.supplementaryIsError) {
                root.touchReady = true;
            } else if (/password/i.test(message)) {
                root.touchUsable = false;
                root.status = message;
                root.failed = false;
            } else {
                root.complain("Fingerprint not recognised");
            }
        }

        function onAuthenticationFailed() {
            if (root.sent) {
                root.sent = false;
                root.complain("Wrong password");
            } else if (root.pending === "" && !root.touchReady) {
                // Touch ID never came up, so stop asking for it.
                root.touchUsable = false;
            }
            root.touchReady = false;
        }
    }

    Process {
        id: stopHelper
        // One at a time: stopping several units in one call is not allowed.
        command: ["sh", "-c", `
            systemctl list-units --plain --no-legend --full --state=activating,active "polkit-agent-helper@*.service" |
                while read -r unit _; do systemctl --no-ask-password stop "$unit"; done
        `]
    }

    LazyLoader {
        active: root.flow !== null

        PanelWindow {
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: "#99000000"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            BackgroundEffect.blurRegion: Region {
                item: card
                radius: card.radius
            }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: 400
                height: content.implicitHeight + 48
                radius: 12
                color: Theme.glass
                border.color: Theme.surface

                Column {
                    id: content
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 24
                    y: 24
                    spacing: 20

                    Text {
                        width: parent.width
                        text: root.flow?.message ?? ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        horizontalAlignment: Text.AlignHCenter
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: 15
                    }

                    PasswordPrompt {
                        width: parent.width
                        auth: root
                        onEscaped: root.cancel()
                    }

                    BarItem {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Cancel"
                        onClicked: root.cancel()
                    }
                }
            }
        }
    }
}
