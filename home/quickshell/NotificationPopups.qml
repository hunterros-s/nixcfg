// Notifications in the top right corner, newest first.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

PanelWindow {
    visible: Notifs.popups.length > 0
    anchors {
        top: true
        right: true
    }
    margins {
        top: 8
        right: 8
    }
    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: Math.max(1, list.implicitHeight)
    color: "transparent"

    Column {
        id: list
        width: parent.width
        spacing: 8

        Repeater {
            // Keeps existing cards, and their timers, when the list changes.
            model: ScriptModel {
                values: Notifs.popups
            }

            NotificationCard {
                id: card
                required property var modelData
                notification: modelData
                width: list.width

                // Critical ones stay until dismissed. Reading one pauses it.
                Timer {
                    interval: card.notification.expireTimeout > 0 ? card.notification.expireTimeout : 6000
                    running: !card.critical && !card.hovered
                    onTriggered: Notifs.hide(card.notification)
                }
            }
        }
    }
}
