import Quickshell
import QtQuick
import QtQuick.Controls

Item {
    id: root

    // Place as the first child of the existing bar's left-side Row/RowLayout.
    property int buttonSize: 46
    property string launcherPath: (Quickshell.env("HOME") || "/home") + "/.local/bin/metro-start"

    width: buttonSize
    height: buttonSize
    Accessible.role: Accessible.Button
    Accessible.name: "Open Metro Start"
    Accessible.description: "Open the Metro application launcher"

    Rectangle {
        id: buttonFace
        anchors.fill: parent
        radius: buttonSize * 0.30
        border.width: mouse.containsMouse || mouse.pressed ? 1.8 : 1.1
        border.color: mouse.containsMouse ? "#c4f6ff" : "#699bdcff"
        gradient: Gradient {
            GradientStop { position: 0.0; color: mouse.containsMouse ? "#ed60b5e8" : "#d62a74ad" }
            GradientStop { position: 0.52; color: mouse.containsMouse ? "#e02b82bd" : "#c8174b83" }
            GradientStop { position: 1.0; color: mouse.containsMouse ? "#ed14558f" : "#bc092b55" }
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: parent.radius - 2
            color: "transparent"
            border.width: 1
            border.color: "#3dcbf5ff"
        }
        Image {
            anchors.centerIn: parent
            width: buttonSize * 0.75
            height: buttonSize * 0.75
            source: Qt.resolvedUrl("ubuntu-logo.svg")
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 7
            height: 1
            radius: 1
            color: "#aaf5ffff"
            opacity: mouse.containsMouse ? 0.9 : 0.42
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached([root.launcherPath])
    }

    ToolTip.visible: mouse.containsMouse
    ToolTip.text: "Metro Start"
    ToolTip.delay: 450
}
