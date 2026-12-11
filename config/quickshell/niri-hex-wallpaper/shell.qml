import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    property string wallpaperFolder: "/home/ubuntux/.config/quickshell/hex-hud/background"
    property string stateFile: "/home/ubuntux/.cache/hyprquickpaper/current_wallpaper"
    property string scanScript: "/home/ubuntux/.config/quickshell/niri-hex-wallpaper/scan.py"
    property string applyScript: "/home/ubuntux/.local/bin/niri-wallpaper-apply"
    property var wallpapers: []
    property string currentWallpaper: ""
    property int focusIndex: 0
    property bool waylandLayerShellReady: false

    function acceptScan(payload) {
        try {
            var data = JSON.parse(payload.trim() || "{}")
            root.wallpapers = data.items || []
            root.currentWallpaper = data.current || ""
            if (root.focusIndex >= root.wallpapers.length)
                root.focusIndex = Math.max(0, root.wallpapers.length - 1)
        } catch (error) {
            console.error("HEX HUD wallpaper scan failed:", error)
        }
    }

    function scan() {
        if (!wallpaperScanner.running)
            wallpaperScanner.running = true
    }

    function openStrip() {
        if (!root.waylandLayerShellReady) {
            console.error("HEX HUD: native Wayland layer-shell is not ready; no X11 fallback will be used")
            return
        }
        if (root.wallpapers.length === 0) {
            root.scan()
            return
        }
        if (stripWindow.visible && !stripContent.closing)
            return

        var index = 0
        for (var i = 0; i < root.wallpapers.length; ++i) {
            if (root.wallpapers[i].path === root.currentWallpaper) {
                index = i
                break
            }
        }
        root.focusIndex = index

        closeAnimation.stop()
        stripContent.closing = false
        stripContent.revealProgress = 0.015
        stripContent.glitchIntensity = 1.0
        stripContent.glitchSeed = Math.floor(Math.random() * 100000)
        stripWindow.visible = true

        Qt.callLater(function() {
            if (!stripWindow.visible || stripContent.closing)
                return
            stripContent.forceActiveFocus()
            tileRow.positionViewAtIndex(root.focusIndex, ListView.Contain)
            glitchTimer.restart()
            openAnimation.start()
        })
    }

    function closeStrip() {
        if (!stripWindow.visible || stripContent.closing)
            return
        openAnimation.stop()
        stripContent.closing = true
        stripContent.glitchIntensity = 0.42
        stripContent.glitchSeed = Math.floor(Math.random() * 100000)
        glitchTimer.restart()
        closeAnimation.start()
    }

    function toggleStrip() {
        if (stripWindow.visible)
            root.closeStrip()
        else
            root.openStrip()
    }

    function moveFocus(delta) {
        if (root.wallpapers.length === 0)
            return
        root.focusIndex = Math.max(0, Math.min(root.wallpapers.length - 1, root.focusIndex + delta))
        tileRow.positionViewAtIndex(root.focusIndex, ListView.Contain)
    }

    function applyWallpaper(path) {
        if (!path || applyProcess.running)
            return
        applyProcess.command = ["/bin/bash", root.applyScript, path]
        applyProcess.running = true
        root.currentWallpaper = path
        root.closeStrip()
    }

    Process {
        id: wallpaperScanner
        command: ["python3", root.scanScript, root.wallpaperFolder, root.stateFile]
        stdout: StdioCollector {
            onStreamFinished: root.acceptScan(this.text)
        }
        running: true
    }

    Process {
        id: applyProcess
        onExited: function(exitCode, exitStatus) {
            if (exitCode !== 0)
                console.error("HEX HUD: wallpaper backend failed with exit code", exitCode)
            root.scan()
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: true
        onTriggered: root.scan()
    }

    PanelWindow {
        id: stripWindow
        visible: false
        // The picker is a temporary overlay, not a reserved desktop panel.
        // -1 tells the compositor not to resize/reflow tiled application windows.
        exclusiveZone: -1
        color: "transparent"
        implicitHeight: screen ? Math.max(260, Math.min(560, Math.round(screen.height * 0.52))) : 540
        implicitWidth: 8192
        anchors {
            top: true
            left: true
            right: true
        }
        margins {
            top: screen ? Math.max(0, Math.round((screen.height - implicitHeight) / 2)) : 0
            left: 0
            right: 0
        }
        // Overlay is the only layer that stays above fullscreen windows in Niri.
        WlrLayershell.layer: WlrLayer.Overlay
        // Take keyboard focus only while shown; release it as soon as the picker closes.
        WlrLayershell.keyboardFocus: visible
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None
        Component.onCompleted: {
            if (this.WlrLayershell !== null) {
                this.WlrLayershell.layer = WlrLayer.Overlay
                this.WlrLayershell.namespace = "hex-hud-wallpaper-strip"
                root.waylandLayerShellReady = true
            } else {
                root.waylandLayerShellReady = false
                console.error("HEX HUD: PanelWindow has no WlrLayershell backend")
            }
        }

        Item {
            id: stripContent
            width: parent.width
            height: Math.max(0, parent.height - 16)
            anchors.centerIn: parent
            property real revealProgress: 0
            property real glitchIntensity: 0
            property int glitchSeed: 1
            property bool closing: false
            opacity: 0.12 + (0.88 * revealProgress)
            scale: 0.985 + (0.015 * revealProgress)
            transformOrigin: Item.Center
            transform: Scale {
                origin.x: stripContent.width / 2
                origin.y: stripContent.height / 2
                xScale: 1.0
                yScale: 0.006 + (0.994 * stripContent.revealProgress)
            }
            clip: true

            focus: true
                Timer {
                    id: glitchTimer
                    interval: 34
                    repeat: true
                    onTriggered: stripContent.glitchSeed = Math.floor(Math.random() * 100000)
                }

                ParallelAnimation {
                    id: openAnimation
                    onFinished: {
                        glitchTimer.stop()
                        stripContent.glitchIntensity = 0
                    }
                    NumberAnimation {
                        target: stripContent
                        property: "revealProgress"
                        to: 1
                        duration: 170
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: stripContent
                        property: "glitchIntensity"
                        to: 0
                        duration: 190
                        easing.type: Easing.OutQuad
                    }
                }

                ParallelAnimation {
                    id: closeAnimation
                    onFinished: {
                        glitchTimer.stop()
                        stripWindow.visible = false
                        stripContent.revealProgress = 0
                        stripContent.glitchIntensity = 0
                        stripContent.closing = false
                    }
                    NumberAnimation {
                        target: stripContent
                        property: "revealProgress"
                        to: 0.012
                        duration: 130
                        easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: stripContent
                        property: "glitchIntensity"
                        to: 1
                        duration: 120
                        easing.type: Easing.OutQuad
                    }
                }

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    root.closeStrip()
                    event.accepted = true
                } else if (event.key === Qt.Key_Left) {
                    root.moveFocus(-1)
                    event.accepted = true
                } else if (event.key === Qt.Key_Right) {
                    root.moveFocus(1)
                    event.accepted = true
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (root.focusIndex >= 0 && root.focusIndex < root.wallpapers.length)
                        root.applyWallpaper(root.wallpapers[root.focusIndex].path)
                    event.accepted = true
                }
            }

            Rectangle {
    id: cyberFaceplate
    anchors.fill: parent
    gradient: Gradient {
        GradientStop { position: 0.0; color: "#29475F" }
        GradientStop { position: 0.12; color: "#132B40" }
        GradientStop { position: 0.46; color: "#071321" }
        GradientStop { position: 0.78; color: "#0B1929" }
        GradientStop { position: 1.0; color: "#20384E" }
    }
    border.width: 2
    border.color: "#39E9FF"
    radius: 4
}
            Rectangle {
                anchors.fill: parent
                anchors.margins: 5
                color: "transparent"
                border.width: 1
                border.color: "#E43BCB"
                radius: 0
            }
            Rectangle {
                x: 9
                y: 9
                width: parent.width - 18
                height: 2
                color: "#1B647A"
            }
            Rectangle {
                x: 9
                y: parent.height - 11
                width: parent.width - 18
                height: 2
                color: "#1B647A"
            }

            // Metallic faceplate sheen, separate from the wallpaper previews.
            Rectangle {
                anchors.fill: parent
                z: 2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#2B8CC7" }
                    GradientStop { position: 0.22; color: "#142C4500" }
                    GradientStop { position: 0.72; color: "#06111C00" }
                    GradientStop { position: 1.0; color: "#285B81" }
                }
                opacity: 0.16
            }

            // CRT scanlines.
            Item {
                anchors.fill: parent
                z: 30
                enabled: false
                opacity: 0.10
                Repeater {
                    model: 76
                    Rectangle {
                        x: 8
                        y: 8 + (index * 10)
                        width: Math.max(0, parent.width - 16)
                        height: 1
                        color: index % 2 === 0 ? "#7AAAC8" : "#28465E"
                    }
                }
            }

            // Animated RGB signal tears and phosphor flash during CRT power-on/power-off.
            Item {
                id: cyberGlitchLayer
                anchors.fill: parent
                z: 90
                enabled: false
                visible: stripContent.glitchIntensity > 0.015
                opacity: stripContent.glitchIntensity
                Rectangle {
                    anchors.fill: parent
                    color: "#3CA9D8E8"
                    opacity: 0.09 * stripContent.glitchIntensity
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 2 + (24 * stripContent.glitchIntensity)
                    color: "#E8FBFF"
                    opacity: 0.38 * stripContent.glitchIntensity
                }
                Repeater {
                    model: 20
                    Rectangle {
                        required property int index
                        width: Math.max(40, parent.width * (0.08 + ((index * 17) % 34) / 100))
                        height: 1 + (index % 3)
                        x: Math.floor((stripContent.glitchSeed * (index + 3) + index * 149) % Math.max(1, parent.width - width))
                        y: Math.floor((stripContent.glitchSeed * (index + 11) + index * 83) % Math.max(1, parent.height - height))
                        color: index % 3 === 0 ? "#FF36D4" : (index % 3 === 1 ? "#35E9FF" : "#D7F7FF")
                        opacity: (0.18 + ((index * 7) % 6) * 0.07) * stripContent.glitchIntensity
                    }
                }
                Repeater {
                    model: 5
                    Rectangle {
                        required property int index
                        x: 0
                        y: Math.floor((stripContent.glitchSeed * (index + 23) + index * 127) % Math.max(1, parent.height - 8))
                        width: parent.width
                        height: 2 + (index % 3) * 2
                        color: index % 2 === 0 ? "#3CEBFF" : "#F735CC"
                        opacity: 0.18 * stripContent.glitchIntensity
                    }
                }
            }

            // MECHA_FRAME_LAYER_BEGIN
            Item {
                id: mechaFrameLayer
                anchors.fill: parent
                z: 5
                enabled: false
            
                // Inner armor perimeter: dark steel rails and twin illuminated seams.
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 12
                    color: "transparent"
                    border.width: 1
                    border.color: "#29475D"
                    radius: 5
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 17
                    color: "transparent"
                    border.width: 1
                    border.color: "#163246"
                    radius: 3
                }
            
                // Upper and lower armored cross-members.
                Rectangle {
                    x: 34
                    y: 25
                    width: Math.max(0, parent.width - 68)
                    height: 5
                    color: "#102638"
                    border.width: 1
                    border.color: "#31536A"
                }
                Rectangle {
                    x: 34
                    y: parent.height - 30
                    width: Math.max(0, parent.width - 68)
                    height: 5
                    color: "#102638"
                    border.width: 1
                    border.color: "#31536A"
                }
                Rectangle {
                    x: 38
                    y: 26
                    width: Math.max(0, parent.width - 76)
                    height: 1
                    color: "#35E8F5"
                    opacity: 0.78
                }
                Rectangle {
                    x: 38
                    y: parent.height - 27
                    width: Math.max(0, parent.width - 76)
                    height: 1
                    color: "#E83CCB"
                    opacity: 0.72
                }
            
                // Side armor pods stay outside the centered preview viewport.
                Rectangle {
                    x: 22
                    y: 78
                    width: 15
                    height: Math.max(90, parent.height - 156)
                    color: "#0A1B2A"
                    border.width: 1
                    border.color: "#2A5268"
                }
                Rectangle {
                    x: parent.width - 37
                    y: 78
                    width: 15
                    height: Math.max(90, parent.height - 156)
                    color: "#0A1B2A"
                    border.width: 1
                    border.color: "#2A5268"
                }
                Rectangle {
                    x: 27
                    y: 92
                    width: 3
                    height: Math.max(50, parent.height - 184)
                    color: "#27DDED"
                    opacity: 0.82
                }
                Rectangle {
                    x: parent.width - 30
                    y: 92
                    width: 3
                    height: Math.max(50, parent.height - 184)
                    color: "#D936BD"
                    opacity: 0.82
                }
            
                // Vent slots in the upper armor: cyan-to-magenta alternating status fins.
                Repeater {
                    model: 9
                    Rectangle {
                        x: 52 + index * 11
                        y: 38
                        width: 6
                        height: 2
                        color: index % 3 === 0 ? "#EA45CD" : "#45E7F4"
                        opacity: 0.72
                    }
                }
                Repeater {
                    model: 9
                    Rectangle {
                        x: parent.width - 151 + index * 11
                        y: 38
                        width: 6
                        height: 2
                        color: index % 3 === 0 ? "#45E7F4" : "#EA45CD"
                        opacity: 0.72
                    }
                }
            
                // Four beveled corner clamps and their pin lights.
                Rectangle { x: 18; y: 18; width: 54; height: 3; color: "#43E8F5" }
                Rectangle { x: 18; y: 18; width: 3; height: 39; color: "#43E8F5" }
                Rectangle { x: parent.width - 72; y: 18; width: 54; height: 3; color: "#E63CC9" }
                Rectangle { x: parent.width - 21; y: 18; width: 3; height: 39; color: "#E63CC9" }
                Rectangle { x: 18; y: parent.height - 21; width: 54; height: 3; color: "#E63CC9" }
                Rectangle { x: 18; y: parent.height - 57; width: 3; height: 39; color: "#E63CC9" }
                Rectangle { x: parent.width - 72; y: parent.height - 21; width: 54; height: 3; color: "#43E8F5" }
                Rectangle { x: parent.width - 21; y: parent.height - 57; width: 3; height: 39; color: "#43E8F5" }
            
                // Recessed lower reactor ring: decorative only, no text or input handling.
                Rectangle {
                    x: parent.width / 2 - 17
                    y: parent.height - 51
                    width: 34
                    height: 28
                    radius: 14
                    color: "#091827"
                    border.width: 2
                    border.color: "#287A91"
                }
                Rectangle {
                    x: parent.width / 2 - 6
                    y: parent.height - 40
                    width: 12
                    height: 6
                    radius: 3
                    color: "#EA42CA"
                    opacity: 0.88
                }
            
                // Fine metallic fasteners at the panel corners.
                Repeater {
                    model: 4
                    Rectangle {
                        x: index % 2 === 0 ? 29 : parent.width - 35
                        y: index < 2 ? 29 : parent.height - 35
                        width: 6
                        height: 6
                        radius: 3
                        color: "#8FB9C8"
                        border.width: 1
                        border.color: "#294B60"
                    }
                }
            }
            // MECHA_FRAME_LAYER_END
            ListView {
                id: tileRow
                property int visibleCount: Math.max(1, Math.min(3, root.wallpapers.length))
                property real tileWidth: Math.max(160, Math.min(560, (parent.width - 96 - ((visibleCount - 1) * 24)) / visibleCount))
                width: Math.min(parent.width - 48, tileWidth * visibleCount + ((visibleCount - 1) * 24))
                height: Math.max(140, Math.min(parent.height - 80, tileWidth * 0.5625))
                anchors.centerIn: parent
                orientation: ListView.Horizontal
                spacing: 24
                clip: true
                interactive: contentWidth > width
                boundsBehavior: Flickable.StopAtBounds
                model: root.wallpapers
                currentIndex: root.focusIndex
                highlightRangeMode: ListView.ApplyRange
                preferredHighlightBegin: 0
                preferredHighlightEnd: width

                z: 10
delegate: Item {
                    id: tile
                    required property var modelData
                    required property int index
                    property bool hovered: false
                    property bool activeTile: index === root.focusIndex
                    width: tileRow.tileWidth
                    height: tileRow.height
                    clip: true

                    Rectangle {
                        anchors.fill: parent
                        color: "#071521"
                    }
                    Image {
                        anchors.fill: parent
                        source: tile.modelData.path
                        fillMode: Image.PreserveAspectCrop
                       scale: tile.activeTile ? 1.025 : 1.0
                       Behavior on scale { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
                        asynchronous: true
                        cache: true
                        smooth: true
                        mipmap: true
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: "#18020B18"
                    }

                    // Corner masks turn the rectangular image into a slanted parallelogram.
                    Shape {
                        anchors.fill: parent
                        ShapePath {
                            fillColor: "#050912"
                            strokeColor: "#050912"
                            startX: 0; startY: 0
                            PathLine { x: 25; y: 0 }
                            PathLine { x: 0; y: tile.height }
                        }
                        ShapePath {
                            fillColor: "#050912"
                            strokeColor: "#050912"
                            startX: tile.width - 25; startY: 0
                            PathLine { x: tile.width; y: 0 }
                            PathLine { x: tile.width; y: tile.height }
                            PathLine { x: tile.width - 25; y: tile.height }
                        }
                    }
                    Shape {
                        anchors.fill: parent
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: tile.activeTile || tile.hovered ? "#FF35C9" : "#28EAF5"
                            strokeWidth: tile.activeTile || tile.hovered ? 3 : 2
                            startX: 25; startY: 2
                            PathLine { x: tile.width - 2; y: 2 }
                            PathLine { x: tile.width - 25; y: tile.height - 2 }
                            PathLine { x: 2; y: tile.height - 2 }
                            PathLine { x: 25; y: 2 }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.focusIndex = tile.index
                        onClicked: root.applyWallpaper(tile.modelData.path)
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "hexHudWallpaperSwitcher"
        function toggle(): void { root.toggleStrip() }
        function open(): void { root.openStrip() }
        function close(): void { root.closeStrip() }
        function ping(): string {
            return root.waylandLayerShellReady ? "native-wayland-ok" : "layer-shell-not-ready"
        }
    }
}
