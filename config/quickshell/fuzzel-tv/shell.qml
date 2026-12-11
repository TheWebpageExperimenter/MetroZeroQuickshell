import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    property real progress: 0.0
    property real fxOpacity: 0.0

    PanelWindow {
        id: fxWindow

        visible: false
        color: "transparent"

        implicitWidth: 560
        implicitHeight: 380

        anchors {
            left: true
            top: true
        }

        margins {
            left: Math.max(0, Math.round((screen.width - implicitWidth) / 2))
            top: Math.max(0, Math.round((screen.height - implicitHeight) / 2))
        }

        focusable: false
        aboveWindows: true

        WlrLayershell.namespace: "fuzzel-tv-effect"
        WlrLayershell.layer: WlrLayer.Overlay

        // Pass mouse clicks through the temporary animation.
        mask: Region {
            intersection: Intersection.Xor
            item: hitArea
        }

        Rectangle {
            id: hitArea
            anchors.fill: parent
            color: "transparent"
        }

        Rectangle {
            id: tube

            anchors.centerIn: parent

            width: parent.width
            height: Math.max(2, parent.height * root.progress)

            radius: 3
            clip: true

            color: Qt.rgba(
                0.015, 0.025, 0.065,
                root.fxOpacity * 0.96
            )

            border.width: 2
            border.color: Qt.rgba(
                0.0, 0.9, 1.0,
                root.fxOpacity
            )

            // CRT horizontal scanlines.
            Repeater {
                model: 64

                delegate: Rectangle {
                    required property int index

                    x: 0
                    y: (index + 0.5) * tube.height / 64

                    width: tube.width
                    height: 1

                    color: index % 2 === 0
                        ? Qt.rgba(0.0, 0.9, 1.0, root.fxOpacity * 0.22)
                        : Qt.rgba(1.0, 0.1, 0.75, root.fxOpacity * 0.12)
                }
            }

            // Bright horizontal television beam.
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height / 2

                width: parent.width
                height: 2

                color: Qt.rgba(1.0, 1.0, 1.0, root.fxOpacity)
            }

            // Neon lower edge.
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 2

                color: Qt.rgba(1.0, 0.05, 0.75, root.fxOpacity)
            }
        }
    }

    // TV turns ON: horizontal line expands and fades away.
    ParallelAnimation {
        id: opening

        NumberAnimation {
            target: root
            property: "progress"
            from: 0.01
            to: 1.0
            duration: 230
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: root
            property: "fxOpacity"
            from: 0.96
            to: 0.0
            duration: 230
            easing.type: Easing.OutCubic
        }

        onFinished: fxWindow.visible = false
    }

    // TV turns OFF: panel collapses to a horizontal line.
    SequentialAnimation {
        id: closing

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "progress"
                from: 1.0
                to: 0.01
                duration: 190
                easing.type: Easing.InCubic
            }

            NumberAnimation {
                target: root
                property: "fxOpacity"
                from: 0.0
                to: 0.96
                duration: 190
                easing.type: Easing.InCubic
            }
        }

        NumberAnimation {
            target: root
            property: "fxOpacity"
            from: 0.96
            to: 0.0
            duration: 55
        }

        onFinished: fxWindow.visible = false
    }

    IpcHandler {
        target: "fuzzelTvFx"

        function open(): void {
            closing.stop()
            opening.stop()

            root.progress = 0.01
            root.fxOpacity = 0.96

            fxWindow.visible = true
            opening.start()
        }

        function close(): void {
            opening.stop()
            closing.stop()

            root.progress = 1.0
            root.fxOpacity = 0.0

            fxWindow.visible = true
            closing.start()
        }
    }
}
