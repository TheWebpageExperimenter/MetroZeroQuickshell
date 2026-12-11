import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true
    color: "transparent"

    property string query: ""
    property color cyan: "#76e8ff"
    property color ink: "#effbff"

    Rectangle {
        anchors.fill: parent
        color: "#55071320"
        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
    }

    // Tall, narrow Metro panel. The surrounding glass stays translucent;
    // application tiles remain the strongest, most readable surfaces.
    Rectangle {
        id: shell
        width: Math.min(parent.width - 40, 660)
        height: Math.min(parent.height - 40, 920)
        anchors.centerIn: parent
        radius: 25
        color: "#a8122635"
        border.width: 1.5
        border.color: "#a0e9ff"
        clip: true

        gradient: Gradient {
            GradientStop { position: 0.0; color: "#ad17384a" }
            GradientStop { position: 0.42; color: "#a40d2637" }
            GradientStop { position: 1.0; color: "#b0081b2a" }
        }

        // Layered mechanical frame and restrained cyan edge lighting.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 7
            radius: 19
            color: "transparent"
            border.width: 1
            border.color: "#4f9feaff"
        }
        Rectangle {
            x: 22; y: 18
            width: parent.width - 44; height: 2
            color: "#9c83efff"
            opacity: 0.78
        }
        Rectangle {
            x: 22; y: 24
            width: 82; height: 3
            radius: 2
            color: "#a4f5ff"
        }
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 22
            y: 18
            width: 30; height: 2
            color: "#6edcf5"
            opacity: 0.55
        }
        // Corner brackets give the glass panel a light sci-fi chassis feel.
        Repeater {
            model: [0, 1, 2, 3]
            delegate: Item {
                required property int index
                width: 20; height: 20
                x: index % 2 === 0 ? 15 : shell.width - 35
                y: index < 2 ? 15 : shell.height - 35
                Rectangle {
                    width: 20; height: 2
                    color: "#9beeff"
                    anchors.top: parent.top
                    anchors.left: parent.left
                }
                Rectangle {
                    width: 2; height: 20
                    color: "#9beeff"
                    anchors.top: parent.top
                    anchors.left: parent.left
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 25
            spacing: 15

            TextField {
                id: search
                Layout.fillWidth: true
                Layout.preferredHeight: 54
                placeholderText: "Search apps and settings…"
                color: "#f0fbff"
                placeholderTextColor: "#a9c7d2"
                font.pixelSize: 16
                leftPadding: 48
                rightPadding: 18
                background: Rectangle {
                    radius: 14
                    color: "#b90a1824"
                    border.width: 1.2
                    border.color: search.activeFocus ? "#a1f1ff" : "#6485a8b8"
                }
                Text {
                    text: "⌕"
                    color: "#8ceaff"
                    font.pixelSize: 28
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                }
                onTextChanged: root.query = text
                Keys.onEscapePressed: Qt.quit()
            }

            // Centered account identity; always follows the active Linux user.
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                Item { Layout.fillWidth: true }
                Rectangle {
                    radius: 21
                    color: "#b4143447"
                    border.width: 1.2
                    border.color: "#7b9ceaff"
                    implicitWidth: accountLabel.implicitWidth + 88
                    implicitHeight: 54
                    Row {
                        anchors.centerIn: parent
                        spacing: 10
                        Rectangle {
                            width: 40; height: 40; radius: 10
                            color: "#b62d7189"
                            border.width: 1.2
                            border.color: "#a9efff"
                            clip: true
                            anchors.verticalCenter: parent.verticalCenter
                            Image {
                                anchors.fill: parent
                                source: Qt.resolvedUrl("profile-avatar.png")
                                sourceSize.width: 120
                                sourceSize.height: 120
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                                mipmap: true
                            }
                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: "transparent"
                                border.width: 1
                                border.color: "#70e9ffff"
                            }
                        }
                        Text {
                            id: accountLabel
                            text: Quickshell.env("USER") || "Linux User"
                            color: "#effbff"
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
                Item { Layout.fillWidth: true }
            }

            GridView {
                id: apps
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: Math.max(96, Math.min(144, Math.floor(width / 4)))
                cellHeight: 130
                model: DesktopEntries.applications
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {
                    policy: apps.contentHeight > apps.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                }

                delegate: Item {
                    required property var modelData
                    width: apps.cellWidth
                    height: apps.cellHeight
                    visible: !modelData.noDisplay && (
                        root.query.length === 0 ||
                        String(modelData.name || "").toLowerCase().includes(root.query.toLowerCase()) ||
                        String(modelData.genericName || "").toLowerCase().includes(root.query.toLowerCase()) ||
                        String(modelData.comment || "").toLowerCase().includes(root.query.toLowerCase()) ||
                        (modelData.keywords || []).join(" ").toLowerCase().includes(root.query.toLowerCase())
                    )

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 5
                        radius: 14
                        color: tileMouse.containsMouse ? "#ed28617a" : "#df153246"
                        border.width: tileMouse.containsMouse ? 1.6 : 1
                        border.color: tileMouse.containsMouse ? "#b5f5ff" : "#6488bfd0"
                        Behavior on color { ColorAnimation { duration: 130 } }
                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            Image {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 46; height: 46
                                source: modelData.icon ? Quickshell.iconPath(modelData.icon) : "image://theme/application-x-executable"
                                sourceSize.width: 64; sourceSize.height: 64
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                            Text {
                                width: apps.cellWidth - 22
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.name
                                color: "#f3fcff"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                maximumLineCount: 2
                                wrapMode: Text.Wrap
                            }
                        }
                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { modelData.execute(); Qt.quit() }
                        }
                    }
                }
            }
        }
    }

    Component.onCompleted: search.forceActiveFocus()
}
