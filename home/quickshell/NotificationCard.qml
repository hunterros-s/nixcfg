// One notification. Click runs its default action; the cross dismisses it.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
    id: root

    required property var notification
    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical
    readonly property alias hovered: hover.hovered
    readonly property string icon: {
        const icon = notification?.image || notification?.appIcon || "";
        if (icon.startsWith("/"))
            return "file://" + icon;
        return icon === "" || icon.includes(":") ? icon : Quickshell.iconPath(icon, true);
    }

    implicitHeight: body.implicitHeight + 20
    radius: 8
    color: Theme.glass
    border.color: critical ? Theme.bad : Theme.surface

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Notifs.activate(root.notification)
    }

    Image {
        id: image
        visible: root.icon !== "" && status === Image.Ready
        x: 12
        y: 12
        width: visible ? 32 : 0
        height: 32
        sourceSize: Qt.size(64, 64)
        fillMode: Image.PreserveAspectFit
        source: root.icon
    }

    Column {
        id: body
        anchors.left: image.right
        anchors.leftMargin: image.visible ? 10 : 0
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 10
        spacing: 3

        Text {
            width: parent.width - 20
            text: root.notification?.appName ?? ""
            visible: text !== ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 2
        }

        Text {
            width: parent.width - 20
            text: root.notification?.summary ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.bold: true
        }

        Text {
            width: parent.width
            text: root.notification?.body ?? ""
            visible: text !== ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 1
        }

        Flow {
            width: parent.width
            spacing: 6
            visible: buttons.count > 0

            Repeater {
                id: buttons
                model: root.notification?.actions.filter(a => a.identifier !== "default") ?? []

                Rectangle {
                    required property var modelData
                    width: Math.min(label.implicitWidth + 16, body.width)
                    height: 24
                    radius: 4
                    color: press.containsMouse ? Theme.accent : Theme.surface

                    Text {
                        id: label
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 16)
                        text: parent.modelData.text
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: press.containsMouse ? Theme.bg : Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }

                    MouseArea {
                        id: press
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: parent.modelData.invoke()
                    }
                }
            }
        }
    }

    BarItem {
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 8
        text: "\uf00d"
        onClicked: root.notification.dismiss()
    }
}
