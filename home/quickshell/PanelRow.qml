// Label on the left, value on the right. Set `on` to make it a switch.
import QtQuick

Item {
    id: root

    property string label
    property string value
    property var on: null
    signal clicked

    width: parent?.width ?? 0
    height: on === null ? 18 : 26

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: mouse.containsMouse ? Theme.text : Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }

    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.on === null
        text: root.value
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }

    Rectangle {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.on !== null
        width: 32
        height: 18
        radius: 9
        color: root.on ? Theme.good : Theme.surface

        Rectangle {
            x: root.on ? 16 : 2
            y: 2
            width: 14
            height: 14
            radius: 7
            color: root.on ? Theme.bg : Theme.dim
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.on !== null
        hoverEnabled: enabled
        onClicked: root.clicked()
    }
}
