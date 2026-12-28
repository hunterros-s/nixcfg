// Bell with recent notifications. Right click toggles do not disturb.
import QtQuick
import Quickshell

BarItem {
    id: root

    required property var bar
    readonly property int count: Notifs.history.length

    text: (Notifs.quiet ? "\uf1f6" : "\uf0f3") + (count > 0 ? ` ${count}` : "")
    color: count > 0 ? Theme.text : Theme.dim
    onRightClicked: Notifs.quiet = !Notifs.quiet

    HoverPanel {
        bar: root.bar
        owner: root
        implicitWidth: 360

        PanelRow {
            label: "Do not disturb"
            on: Notifs.quiet
            onClicked: Notifs.quiet = !Notifs.quiet
        }

        Item {
            width: parent.width
            height: 22

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.count > 0 ? "Recent" : "No notifications"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }

            BarItem {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.count > 0
                text: "Clear all"
                onClicked: Notifs.clear()
            }
        }

        ListView {
            width: parent.width
            height: Math.min(contentHeight, 420)
            clip: true
            spacing: 6
            model: ScriptModel {
                values: Notifs.history
            }
            delegate: NotificationCard {
                required property var modelData
                notification: modelData
                width: ListView.view.width
            }
        }
    }
}
