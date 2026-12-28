// Lock screen. The password and Touch ID run side by side; either unlocks.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

Scope {
    id: root

    property string pamDir: "/etc/pam.d"
    readonly property string marker: `${Quickshell.env("XDG_RUNTIME_DIR")}/quickshell-locked`

    property string status: ""
    property bool failed: false
    readonly property bool checking: password.active
    readonly property bool touchReady: finger.active && finger.prompted

    signal rejected

    function engage() {
        if (session.locked)
            return;
        status = "";
        failed = false;
        Quickshell.execDetached(["touch", marker]);
        session.locked = true;
    }

    function release() {
        finger.retries = 0;
        retry.stop();
        password.abort();
        finger.abort();
        password.secret = "";
        Quickshell.execDetached(["rm", "-f", marker]);
        session.locked = false;
    }

    function submit(text) {
        if (password.active)
            return;
        // Enter on an empty prompt just wakes the sensor up again.
        if (text === "") {
            finger.retries = 0;
            finger.begin();
            return;
        }
        status = "";
        password.secret = text;
        password.start();
    }

    function complain(text) {
        status = text;
        failed = true;
        rejected();
    }

    WlSessionLock {
        id: session

        onSecureChanged: if (secure) finger.begin()

        WlSessionLockSurface {
            color: Theme.bg

            LockSurface {
                anchors.fill: parent
                lock: root
            }
        }
    }

    // The login stack also unlocks the keyring and re-arms Touch ID.
    PamContext {
        id: password
        property string secret: ""

        config: "login"
        configDirectory: root.pamDir
        onResponseRequiredChanged: if (responseRequired) respond(secret)
        onCompleted: result => {
            secret = "";
            if (!session.locked)
                return;
            if (result === PamResult.Success) {
                root.release();
            } else {
                root.complain("Wrong password");
                finger.begin();
            }
        }
    }

    PamContext {
        id: finger

        property bool prompted: false
        property bool needsPassword: false
        property int retries: 0

        function begin() {
            if (!session.locked || active)
                return;
            retry.stop();
            prompted = false;
            needsPassword = false;
            start();
        }

        config: "quickshell-fingerprint"
        configDirectory: root.pamDir

        onPamMessage: {
            if (!messageIsError) {
                prompted = true;
            } else if (/password/i.test(message)) {
                // After a restart or too many tries: retrying cannot help.
                needsPassword = true;
                root.status = message;
                root.failed = false;
            }
        }

        onCompleted: result => {
            if (!session.locked)
                return;
            if (result === PamResult.Success) {
                root.release();
            } else if (result === PamResult.Error) {
                // Timed out, asleep or unavailable.
                if (!needsPassword && (prompted || retries++ < 15))
                    retry.start();
            } else {
                retries = 0;
                root.complain("Fingerprint not recognised");
                retry.start();
            }
        }
    }

    Timer {
        id: retry
        interval: 1000
        onTriggered: finger.begin()
    }

    // Lock again if the shell restarted while locked.
    FileView {
        path: root.marker
        printErrors: false
        onLoaded: root.engage()
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.engage(); }
        function secure(): bool { return session.secure; }
    }
}
