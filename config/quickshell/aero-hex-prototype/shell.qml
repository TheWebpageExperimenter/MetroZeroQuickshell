// Aero Hex Bar — reference-matched Quickshell panel for Niri.
// Design canvas: 630 x 56 px; the top panel reserves 91 px to center the bar
// vertically in the same framing as the supplied reference image.

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Shapes

ShellRoot {
    id: root
    readonly property real designWidth: 630
    readonly property real designHeight: 56
    property string clockText: Qt.formatDateTime(new Date(), "ddd h:mm AP")

    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: root.clockText = Qt.formatDateTime(new Date(), "ddd h:mm AP")
    }

    PanelWindow {
        id: panel
        anchors { top: true; left: true; right: true }
        implicitHeight: 91
        color: "transparent"
        exclusiveZone: 0
        focusable: false

        Item {
            id: canvas
            anchors.fill: parent

            Item {
                id: bar
                property real unit: Math.max(0.1, Math.min(1, (canvas.width - 24) / root.designWidth))
                width: root.designWidth * unit
                height: root.designHeight * unit
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter

                // Dark outer metallic rim and pointed ends.
                Shape {
                    anchors.fill: parent
                    antialiasing: true
                    ShapePath {
                        fillColor: "#aeb9b8"
                        strokeColor: "#314b50"
                        strokeWidth: 1.2 * bar.unit
                        startX: 25 * bar.unit; startY: 2 * bar.unit
                        PathLine { x: 605 * bar.unit; y: 2 * bar.unit }
                        PathLine { x: 629 * bar.unit; y: 28 * bar.unit }
                        PathLine { x: 605 * bar.unit; y: 54 * bar.unit }
                        PathLine { x: 25 * bar.unit; y: 54 * bar.unit }
                        PathLine { x: 1 * bar.unit; y: 28 * bar.unit }
                        PathLine { x: 25 * bar.unit; y: 2 * bar.unit }
                    }
                }

                // Bright bevel and pearl-grey face.
                Shape {
                    anchors.fill: parent
                    antialiasing: true
                    ShapePath {
                        fillColor: "#e8eae8"
                        strokeColor: "#f8faf8"
                        strokeWidth: 1.0 * bar.unit
                        startX: 26 * bar.unit; startY: 4 * bar.unit
                        PathLine { x: 604 * bar.unit; y: 4 * bar.unit }
                        PathLine { x: 626 * bar.unit; y: 28 * bar.unit }
                        PathLine { x: 604 * bar.unit; y: 52 * bar.unit }
                        PathLine { x: 26 * bar.unit; y: 52 * bar.unit }
                        PathLine { x: 4 * bar.unit; y: 28 * bar.unit }
                        PathLine { x: 26 * bar.unit; y: 4 * bar.unit }
                    }
                }

                Shape {
                    anchors.fill: parent
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: "#ffffff"
                        strokeWidth: 0.8 * bar.unit
                        startX: 28 * bar.unit; startY: 5 * bar.unit
                        PathLine { x: 602 * bar.unit; y: 5 * bar.unit }
                    }
                }

                // Left launcher hexagon.
                Shape {
                    anchors.fill: parent
                    antialiasing: true
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: "#347f9a"
                        strokeWidth: 2.0 * bar.unit
                        startX: 39 * bar.unit; startY: 9 * bar.unit
                        PathLine { x: 52 * bar.unit; y: 16.5 * bar.unit }
                        PathLine { x: 52 * bar.unit; y: 39.5 * bar.unit }
                        PathLine { x: 39 * bar.unit; y: 47 * bar.unit }
                        PathLine { x: 26 * bar.unit; y: 39.5 * bar.unit }
                        PathLine { x: 26 * bar.unit; y: 16.5 * bar.unit }
                        PathLine { x: 39 * bar.unit; y: 9 * bar.unit }
                    }
                }

                Process {
                    id: launcherProcess
                    command: ["fuzzel"]
                }
                MouseArea {
                    x: 19 * bar.unit; y: 5 * bar.unit
                    width: 40 * bar.unit; height: 46 * bar.unit
                    cursorShape: Qt.PointingHandCursor
                    onClicked: launcherProcess.start()
                }

                // Six slim slanted workspace markers, centered around the badge.
                // Each marker is clickable and requests the matching Niri workspace.
                Repeater {
                    model: 6
                    delegate: Item {
                        id: workspaceMarker
                        property real markerWidth: 34 * bar.unit
                        property real markerHeight: 20 * bar.unit
                        property real gap: 5 * bar.unit
                        property real wingStart: 176 * bar.unit
                        property real centerGap: 28 * bar.unit
                        x: index < 3
                           ? wingStart + index * (markerWidth + gap)
                           : 315 * bar.unit + centerGap + (index - 3) * (markerWidth + gap)
                        y: 18 * bar.unit
                        width: markerWidth
                        height: markerHeight

                        Shape {
                            anchors.fill: parent
                            antialiasing: true
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: index === 0 ? "#61c8c3" : "#c66d94"
                                strokeWidth: 1.8 * bar.unit
                                startX: 1 * bar.unit; startY: 1.5 * bar.unit
                                PathLine { x: 23 * bar.unit; y: 1.5 * bar.unit }
                                PathLine { x: 33 * bar.unit; y: 18.5 * bar.unit }
                                PathLine { x: 11 * bar.unit; y: 18.5 * bar.unit }
                                PathLine { x: 1 * bar.unit; y: 1.5 * bar.unit }
                            }
                        }

                        Process {
                            id: focusWorkspace
                            command: ["niri", "msg", "action", "focus-workspace", String(index + 1)]
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: focusWorkspace.start()
                        }
                    }
                }

                // Raised center hexagon: deep teal core with a warm orange rim.
                Shape {
                    anchors.fill: parent
                    z: 4
                    antialiasing: true
                    ShapePath {
                        fillGradient: LinearGradient {
                            x1: 0; y1: 3 * bar.unit
                            x2: 0; y2: 53 * bar.unit
                            GradientStop { position: 0.0; color: "#f2a04a" }
                            GradientStop { position: 0.48; color: "#d97926" }
                            GradientStop { position: 1.0; color: "#a9551d" }
                        }
                        strokeColor: "#98511e"
                        strokeWidth: 0.8 * bar.unit
                        startX: 315 * bar.unit; startY: 2 * bar.unit
                        PathLine { x: 337 * bar.unit; y: 14 * bar.unit }
                        PathLine { x: 337 * bar.unit; y: 42 * bar.unit }
                        PathLine { x: 315 * bar.unit; y: 54 * bar.unit }
                        PathLine { x: 293 * bar.unit; y: 42 * bar.unit }
                        PathLine { x: 293 * bar.unit; y: 14 * bar.unit }
                        PathLine { x: 315 * bar.unit; y: 2 * bar.unit }
                    }
                    Shape {
                        x: 5 * bar.unit; y: 5 * bar.unit
                        width: 44 * bar.unit; height: 44 * bar.unit
                        antialiasing: true
                        ShapePath {
                            fillColor: "#073238"
                            strokeColor: "#244a50"
                            strokeWidth: 0.7 * bar.unit
                            startX: 22 * bar.unit; startY: 1 * bar.unit
                            PathLine { x: 41 * bar.unit; y: 11.5 * bar.unit }
                            PathLine { x: 41 * bar.unit; y: 32.5 * bar.unit }
                            PathLine { x: 22 * bar.unit; y: 43 * bar.unit }
                            PathLine { x: 3 * bar.unit; y: 32.5 * bar.unit }
                            PathLine { x: 3 * bar.unit; y: 11.5 * bar.unit }
                            PathLine { x: 22 * bar.unit; y: 1 * bar.unit }
                        }
                    }
                }

                // Right-aligned clock with a fixed 24 px inset.
                Text {
                    x: 455 * bar.unit
                    y: 15 * bar.unit
                    width: 151 * bar.unit
                    height: 26 * bar.unit
                    horizontalAlignment: Text.AlignRight
                    verticalAlignment: Text.AlignVCenter
                    text: root.clockText
                    color: "#17272b"
                    font.family: "Noto Sans, DejaVu Sans, sans-serif"
                    font.pixelSize: 17 * bar.unit
                    font.weight: Font.Medium
                    renderType: Text.QtRendering
                }
            }
        }
    }
}
