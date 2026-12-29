// A panel under a bar item that stays open while the pointer is on either.
import QtQuick
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: root

    required property var bar
    required property Item owner
    // Keeps the panel open regardless of the pointer, such as during a drag.
    property bool hold: false
    property bool open: false
    readonly property bool wantOpen: owner.hovered || hover.hovered || hold
    default property alias content: column.data

    visible: open
    color: "transparent"
    implicitWidth: 240
    implicitHeight: column.implicitHeight + 24
    BackgroundEffect.blurRegion: Region {
        item: panel
        radius: panel.radius
    }
    anchor.window: bar
    anchor.onAnchoring: {
        const pos = owner.mapToItem(null, owner.width / 2 - width / 2, 0);
        anchor.rect.x = pos.x;
        anchor.rect.y = Theme.barHeight + 4;
    }

    // Leave time for the pointer to cross from the bar to the panel.
    onWantOpenChanged: {
        if (wantOpen) {
            closing.stop();
            open = true;
        } else {
            closing.restart();
        }
    }

    Timer {
        id: closing
        interval: 300
        onTriggered: root.open = false
    }

    Rectangle {
        id: panel
        anchors.fill: parent
        radius: 8
        color: Theme.glass
        border.color: Theme.surface

        HoverHandler {
            id: hover
        }

        Column {
            id: column
            anchors.fill: parent
            anchors.margins: 12
            spacing: 4
        }
    }
}
