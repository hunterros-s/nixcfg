// One clickable piece of text in the bar.
import QtQuick

Text {
    id: root

    readonly property bool hovered: mouse.containsMouse

    signal clicked
    signal rightClicked
    signal scrolled(int direction)

    color: mouse.containsMouse ? Theme.accent : Theme.text
    font.family: Theme.font
    font.pixelSize: Theme.fontSize

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -5
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? root.rightClicked() : root.clicked()

        // Trackpads send many tiny deltas; act once per wheel notch.
        property int pending: 0
        onWheel: event => {
            pending += event.angleDelta.y;
            if (Math.abs(pending) >= 120) {
                root.scrolled(Math.sign(pending));
                pending = 0;
            }
        }
    }
}
