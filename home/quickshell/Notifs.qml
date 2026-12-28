pragma Singleton
// The notification daemon. Everything stays in `history` until dismissed;
// `popups` is the part currently on screen.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    property bool quiet: false
    property var popups: []
    readonly property var history: server.trackedNotifications.values.slice().reverse()

    function hide(notification) {
        popups = popups.filter(n => n !== notification);
        if (notification.transient)
            notification.expire();
    }

    function activate(notification) {
        const action = notification.actions.find(a => a.identifier === "default");
        // Invoking closes it too, unless the app asked for it to stay.
        if (action)
            action.invoke();
        else
            notification.dismiss();
    }

    function clear() {
        for (const n of history)
            n.dismiss();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true;
            notification.closed.connect(() => root.popups = root.popups.filter(n => n !== notification));
            if (!root.quiet || notification.urgency === NotificationUrgency.Critical)
                root.popups = [notification, ...root.popups].slice(0, 5);
            const old = server.trackedNotifications.values;
            if (old.length > 50)
                old[0].expire();
        }
    }
}
