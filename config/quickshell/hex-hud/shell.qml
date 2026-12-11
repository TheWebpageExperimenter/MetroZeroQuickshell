import Quickshell
import Quickshell.Io
import QtQuick

// Hex HUD Ultimate: one compact Wayland layer-shell surface.
// The menus expand this same PanelWindow; no FloatingWindow/toplevel is created.
PanelWindow {
    id: root

    property real uiScale: 0.84
    property real horizontalScale: 0.99
    property bool startOpen: false
    property bool profileOpen: false
    property bool musicOpen: false
    property bool glitchVisible: false
    property real glitchPhase: 0.0
    property string lastMenu: ""
    readonly property bool menuOpen: startOpen || profileOpen
    readonly property real panelW: menuOpen || musicOpen || glitchVisible ? 720 : 644 * uiScale * horizontalScale
    readonly property real panelH: menuOpen ? 482 : ((musicOpen || (glitchVisible && lastMenu === 'music')) ? 188 : (glitchVisible ? 482 : 72 * uiScale))

    implicitWidth: panelW
    implicitHeight: panelH
    Behavior on implicitWidth {
        NumberAnimation { duration: 230; easing.type: Easing.OutCubic }
    }
    Behavior on implicitHeight {
        NumberAnimation { duration: 230; easing.type: Easing.OutCubic }
    }
    color: "transparent"
    aboveWindows: true
    focusable: menuOpen || musicOpen
    exclusiveZone: 0
    anchors.top: true
    margins.top: 8

    // Keep input restricted to the bar when closed. While a menu is open,
    // the expanded transparent layer surface becomes the input region.
    mask: Region { item: (root.menuOpen || root.musicOpen || root.glitchVisible) ? expandedInputRegion : artwork }

    property int activeWorkspace: 1

    property var usedWorkspaces: [1]
    property string clockText: Qt.formatDateTime(new Date(), "h:mm AP")
    property string weatherText: "WEATHER DATA LOADING"
    property string calendarTitle: Qt.formatDate(new Date(), "MMMM yyyy")
    property var calendarCursor: new Date()
    property int brightnessValue: 70
    property bool darkMode: true
    property string searchText: ""
    property string operatorName: "USER"
    property string musicHelperPath: Qt.resolvedUrl("music-playerctl.py").toString().replace("file://", "")
    property string musicPlayerId: ""
    property string musicTitle: "NO MEDIA PLAYING"
    property string musicArtist: "Start Spotify, SoundCloud or browser audio"
    property string musicSource: "MPRIS WAITING"
    property string musicArtUrl: ""
    property string musicStatus: "Stopped"
    property real musicPosition: 0
    property real musicLength: 0
    readonly property real musicProgress: musicLength > 0 ? Math.max(0, Math.min(1, musicPosition / musicLength)) : 0
    property string ipcHelperPath: Qt.resolvedUrl("niri-ipc.sh").toString().replace("file://", "")
    property var slotPositions: [190, 224, 258, 339, 373, 407]

    property var appEntries: [
        { label: "TERMINAL", detail: "Kitty console", icon: "⌁", command: "kitty", c1: "#1b6eaa", c2: "#082d54" },
        { label: "FILES", detail: "File manager", icon: "▣", command: "nautilus", c1: "#e98a35", c2: "#9a401e" },
        { label: "BROWSER", detail: "Firefox web", icon: "◎", command: "firefox", c1: "#c44f91", c2: "#67285f" },
        { label: "SETTINGS", detail: "System settings", icon: "⚙", command: "gnome-control-center", c1: "#418fc7", c2: "#17466d" },
        { label: "SOFTWARE", detail: "Application store", icon: "✚", command: "ubuntu-software", c1: "#d95c4b", c2: "#862e43" },
        { label: "MONITOR", detail: "System monitor", icon: "▥", command: "gnome-system-monitor", c1: "#36a69d", c2: "#145b67" }
    ]

    function playGlitch() {
        glitchVisible = true
        glitchPhase = 0.0
        glitchAnimation.stop()
        glitchAnimation.start()
    }


    function closeMenus() {
        if (startOpen) lastMenu = "start"
        else if (profileOpen) lastMenu = "profile"
        startOpen = false
        profileOpen = false
        searchText = ""
        playGlitch()
    }

    function toggleStart() {
        if (root.startOpen !== undefined) root.startOpen = false
        if (root.profileOpen !== undefined) root.profileOpen = false
        if (!fuzzelProcess.running) fuzzelProcess.running = true
    }

    function toggleProfile() {
        if (profileOpen) {
            closeMenus()
            return
        }
        startOpen = false
        musicOpen = false
        lastMenu = "profile"
        profileOpen = true
        playGlitch()
        if (!weatherProcess.running) weatherProcess.running = true
    }

    function toggleMusic() {
        if (musicOpen) {
            closeMusic()
            return
        }
        startOpen = false
        profileOpen = false
        lastMenu = "music"
        musicOpen = true
        playGlitch()
        refreshMusic()
        Qt.callLater(function() {
            if (root.musicOpen)
                musicPanel.forceActiveFocus()
        })
    }

    function closeMusic() {
        if (!musicOpen)
            return
        lastMenu = "music"
        musicOpen = false
        playGlitch()
    }

    function refreshMusic() {
        if (!musicQuery.running)
            musicQuery.running = true
    }

    function applyMusicPayload(raw) {
        try {
            var data = JSON.parse(raw || "{}")
            musicPlayerId = data.ok ? (data.playerId || "") : ""
            musicTitle = data.ok ? (data.title || "Unknown track") : (data.error || "NO MEDIA PLAYING")
            musicArtist = data.ok ? (data.artist || "Unknown artist") : "Start Spotify, SoundCloud or browser audio"
            musicSource = data.ok ? (data.source || "Media player") : "MPRIS WAITING"
            musicArtUrl = data.ok ? (data.artUrl || "") : ""
            musicStatus = data.ok ? (data.status || "Stopped") : "Stopped"
            musicPosition = data.ok ? Math.max(0, Number(data.position) || 0) : 0
            musicLength = data.ok ? Math.max(0, Number(data.length) || 0) : 0
        } catch (error) {
            musicPlayerId = ""
            musicTitle = "MEDIA METADATA UNAVAILABLE"
            musicArtist = "Check playerctl and the active MPRIS player"
            musicSource = "MPRIS ERROR"
            musicArtUrl = ""
            musicStatus = "Stopped"
            musicPosition = 0
            musicLength = 0
            console.warn("Hex HUD music metadata error:", error)
        }
    }

    function formatMusicTime(value) {
        var total = Math.max(0, Math.floor(Number(value) || 0))
        var minutes = Math.floor(total / 60)
        var seconds = total % 60
        return minutes + ":" + (seconds < 10 ? "0" : "") + seconds
    }

    function controlMusic(action, value) {
        if (!musicPlayerId || musicActionProcess.running)
            return
        var args = ["/usr/bin/python3", musicHelperPath, "action", musicPlayerId, action]
        if (value !== undefined)
            args.push(String(value))
        musicActionProcess.command = args
        musicActionProcess.running = true
    }

    function launchProgram(program) {
        if (launchProcess.running || !program || program.length === 0) return
        launchProcess.command = ["/usr/bin/setsid", "-f", program]
        launchProcess.running = true
        closeMenus()
    }

    function searchStart(query) {
        var q = String(query || "").trim().toLowerCase()
        if (!q) return
        for (var i = 0; i < appEntries.length; ++i) {
            if (appEntries[i].label.toLowerCase().indexOf(q) >= 0 || appEntries[i].detail.toLowerCase().indexOf(q) >= 0) {
                launchProgram(appEntries[i].command)
                return
            }
        }
        if (!launchProcess.running) {
            launchProcess.command = ["xdg-open", "https://www.google.com/search?q=" + encodeURIComponent(query)]
            launchProcess.running = true
            closeMenus()
        }
    }

    function markWorkspaceUsed(number) {
        var workspaceNumber = Number(number)
        if (!isFinite(workspaceNumber) || workspaceNumber < 1 || workspaceNumber > 6)
            return
        if (root.usedWorkspaces.indexOf(workspaceNumber) >= 0)
            return
        root.usedWorkspaces = root.usedWorkspaces.concat([workspaceNumber])
    }

    function focusWorkspace(number) {
        if (number < 1 || number > 6 || focusWorkspaceProcess.running) return
        focusWorkspaceProcess.command = ["/bin/bash", root.ipcHelperPath, "focus", String(number)]
        focusWorkspaceProcess.running = true
    }

    function findWorkspaceArray(value) {
        if (Array.isArray(value)) return value
        if (value && typeof value === "object") {
            var keys = ["workspaces", "Workspaces", "Ok", "ok"]
            for (var i = 0; i < keys.length; ++i) {
                if (value[keys[i]] !== undefined) {
                    var nested = findWorkspaceArray(value[keys[i]])
                    if (nested.length > 0) return nested
                }
            }
            for (var key in value) {
                if (keys.indexOf(key) >= 0) continue
                var child = value[key]
                if (child && typeof child === "object") {
                    var found = findWorkspaceArray(child)
                    if (found.length > 0) return found
                }
            }
        }
        return []
    }

    function applyWorkspaceJson(raw) {
        try {
            var arr = findWorkspaceArray(JSON.parse(raw))
            for (var i = 0; i < arr.length; ++i) {
                var ws = arr[i]
                if (ws && (ws.is_focused === true || ws.isFocused === true)) {
                    var index = Number(ws.idx !== undefined ? ws.idx : ws.index)
                    if (index >= 1 && index <= 6) {
                            activeWorkspace = index
                            root.markWorkspaceUsed(index)
                        }
                    return
                }
            }
        } catch (error) {
            console.warn("Hex HUD: unable to parse Niri workspace state:", error)
        }
    }

    function dayAt(index) {
        var first = new Date(calendarCursor.getFullYear(), calendarCursor.getMonth(), 1).getDay()
        var count = new Date(calendarCursor.getFullYear(), calendarCursor.getMonth() + 1, 0).getDate()
        var day = index - first + 1
        return day >= 1 && day <= count ? day : 0
    }

    function isToday(day) {
        var now = new Date()
        return day > 0 && calendarCursor.getFullYear() === now.getFullYear() && calendarCursor.getMonth() === now.getMonth() && day === now.getDate()
    }

    function moveMonth(delta) {
        calendarCursor = new Date(calendarCursor.getFullYear(), calendarCursor.getMonth() + delta, 1)
        calendarTitle = Qt.formatDate(calendarCursor, "MMMM yyyy")
    }

    function setBrightness(value) {
        brightnessValue = Math.max(1, Math.min(100, Math.round(value)))
        brightnessDebounce.restart()
    }

    function toggleTheme() {
        darkMode = !darkMode
        if (!themeProcess.running) {
            themeProcess.command = ["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", darkMode ? "prefer-dark" : "prefer-light"]
            themeProcess.running = true
        }
    }

    Item {
        id: expandedInputRegion
        anchors.fill: parent
    }

    // Background click closes either menu; z-order leaves the bar and card interactive.
    MouseArea {
        anchors.fill: parent
        visible: root.menuOpen || root.musicOpen
        z: 1
        onClicked: { if (root.musicOpen) root.closeMusic(); else root.closeMenus() }
    }

    // ---------------- Compact HUD artwork ----------------
    Item {
        id: artwork
        width: 640
        height: 72
        transform: Scale {
            xScale: root.uiScale * root.horizontalScale
            yScale: root.uiScale
            origin.x: artwork.width / 2
            origin.y: artwork.height / 2
        }
        x: (root.width - width) / 2
        // Extra transparent canvas below the artwork gives the soft drop shadow room.
        // The visible bar geometry itself stays the same size and top position.
        y: -5.76
        z: 4

        Canvas {
            id: hudCanvas
            anchors.fill: parent
            antialiasing: true

            function polygon(ctx, points) {
                ctx.beginPath(); ctx.moveTo(points[0][0], points[0][1])
                for (var i = 1; i < points.length; ++i) ctx.lineTo(points[i][0], points[i][1])
                ctx.closePath()
            }
            function hexagon(cx, cy, rx, ry) {
                return [[cx,cy-ry],[cx+rx,cy-ry*0.5],[cx+rx,cy+ry*0.5],[cx,cy+ry],[cx-rx,cy+ry*0.5],[cx-rx,cy-ry*0.5]]
            }
            function drawSlot(ctx, x, rightSide, used, selected, slotNumber) {
                // Reference-matched glass workspace tabs: cyan on the left,
                // magenta on the right. Geometry and click targets stay fixed.
                var y = 21
                var outer = rightSide
                    ? [[x+16,y-1],[x+38,y-1],[x+28,y+19],[x+6,y+19]]
                    : [[x+6,y-1],[x+28,y-1],[x+38,y+19],[x+16,y+19]]
                var inner = rightSide
                    ? [[x+18,y+2],[x+34,y+2],[x+27,y+16],[x+11,y+16]]
                    : [[x+10,y+2],[x+26,y+2],[x+33,y+16],[x+17,y+16]]
                // Workspace state controls material color: used = ice blue, unused = pink.
                // Side orientation changes only the slant, never the state palette.
                var edge = used ? "#35D9F1" : "#E98BBB"
                var deep = used ? "#12618B" : "#79265D"
                var top = used ? "#F1FFFF" : "#FFF5FC"
                var mid = used ? "#A9F1FA" : "#F6B6D8"
                var low = used ? "#34BBD9" : "#D64A91"

                ctx.save()
                polygon(ctx, outer)
                ctx.shadowColor = selected
                    ? (used ? "rgba(77,239,255,0.78)" : "rgba(255,151,207,0.72)")
                    : (used ? "rgba(58,211,239,0.30)" : "rgba(238,72,166,0.28)")
                ctx.shadowBlur = selected ? 7 : 2
                ctx.shadowOffsetX = 0
                ctx.shadowOffsetY = 1
                ctx.fillStyle = deep
                ctx.fill()
                ctx.restore()

                polygon(ctx, outer)
                ctx.lineWidth = 1.1
                ctx.strokeStyle = used ? "#E8FFFF" : "#FFE5F4"
                ctx.stroke()

                polygon(ctx, inner)
                var glass = ctx.createLinearGradient(0, y+1, 0, y+17)
                glass.addColorStop(0, top)
                glass.addColorStop(0.34, mid)
                glass.addColorStop(0.78, low)
                glass.addColorStop(1, used ? "#167EAA" : "#A82D70")
                ctx.fillStyle = glass
                ctx.fill()
                ctx.lineWidth = 0.75
                ctx.strokeStyle = edge
                ctx.stroke()

                // Narrow white specular bevel, like the glass tabs in the reference.
                ctx.save()
                polygon(ctx, inner)
                ctx.clip()
                var shine = ctx.createLinearGradient(0, y+1, 0, y+11)
                shine.addColorStop(0, "rgba(255,255,255,0.82)")
                shine.addColorStop(0.55, "rgba(255,255,255,0.20)")
                shine.addColorStop(1, "rgba(255,255,255,0)")
                ctx.fillStyle = shine
                ctx.fillRect(x+5, y, 35, 12)
                ctx.restore()

                // Fine colored lower edge remains visible without adding numbers or clutter.
                ctx.beginPath()
                if (rightSide) {
                    ctx.moveTo(x+12,y+17); ctx.lineTo(x+27,y+17); ctx.lineTo(x+32,y+11)
                } else {
                    ctx.moveTo(x+17,y+17); ctx.lineTo(x+32,y+17); ctx.lineTo(x+27,y+11)
                }
                ctx.lineWidth = selected ? 1.15 : 0.7
                ctx.strokeStyle = selected ? "#FFFFFF" : edge
                ctx.stroke()
            }
            onPaint: {
                var c = getContext("2d")
                c.clearRect(0, 0, width, height)
                c.save()
                c.lineJoin = "round"
                c.lineCap = "round"

                var body = [[2,30],[24,5],[616,5],[638,30],[616,55],[24,55]]

                // Deep navy chassis and soft shadow.
                polygon(c, body)
                c.save()
                c.shadowColor = "rgba(0,8,26,0.82)"
                c.shadowBlur = 13
                c.shadowOffsetX = 0
                c.shadowOffsetY = 5
                c.fillStyle = "#09263F"
                c.fill()
                c.restore()

                // Outer machined steel bezel.
                polygon(c, body)
                var steel = c.createLinearGradient(0, 4, 0, 56)
                steel.addColorStop(0, "#F7FFFF")
                steel.addColorStop(0.12, "#A9EAF4")
                steel.addColorStop(0.36, "#2D9DBD")
                steel.addColorStop(0.72, "#0B557A")
                steel.addColorStop(1, "#B8EAF0")
                c.fillStyle = steel
                c.fill()
                c.lineWidth = 1.2
                c.strokeStyle = "#DDFBFF"
                c.stroke()

                // Bright cyan / ocean-blue glossy face, matching the reference palette.
                polygon(c, body)
                c.save()
                c.clip()
                var glass = c.createLinearGradient(0, 5, 0, 55)
                glass.addColorStop(0, "#DDFBFF")
                glass.addColorStop(0.12, "#68D8ED")
                glass.addColorStop(0.34, "#42B6D4")
                glass.addColorStop(0.62, "#287FA8")
                glass.addColorStop(0.86, "#155777")
                glass.addColorStop(1, "#0C3D61")
                c.fillStyle = glass
                c.fillRect(0, 4, 640, 52)

                // Broad upper reflection and a quieter lower metallic reflection.
                var sheen = c.createLinearGradient(0, 5, 0, 34)
                sheen.addColorStop(0, "rgba(255,255,255,0.88)")
                sheen.addColorStop(0.23, "rgba(226,251,255,0.42)")
                sheen.addColorStop(0.68, "rgba(177,239,250,0.10)")
                sheen.addColorStop(1, "rgba(255,255,255,0)")
                c.fillStyle = sheen
                c.fillRect(0, 5, 640, 30)

                // Angular end-cap facets and restrained brushed-glass streaks.
                polygon(c, [[5,30],[24,8],[45,8],[27,28],[45,52],[24,52]])
                c.fillStyle = "rgba(255,255,255,0.22)"
                c.fill()
                polygon(c, [[635,30],[616,8],[595,8],[613,28],[595,52],[616,52]])
                c.fillStyle = "rgba(255,255,255,0.19)"
                c.fill()
                for (var stripe=0; stripe<18; ++stripe) {
                    var sx = 76 + stripe * 28
                    c.fillStyle = stripe % 2 === 0
                        ? "rgba(255,255,255,0.026)"
                        : "rgba(3,35,64,0.022)"
                    c.fillRect(sx, 18, 1, 27)
                }
                var lowerShade = c.createLinearGradient(0, 38, 0, 55)
                lowerShade.addColorStop(0, "rgba(4,34,61,0)")
                lowerShade.addColorStop(1, "rgba(2,23,48,0.48)")
                c.fillStyle = lowerShade
                c.fillRect(0, 38, 640, 17)
                c.restore()

                // Double inner cyan rail and crisp white upper/bottom bevels.
                polygon(c, [[15,30],[30,10],[610,10],[625,30],[610,50],[30,50]])
                c.lineWidth = 1.05
                c.strokeStyle = "rgba(128,237,250,0.74)"
                c.stroke()
                c.beginPath()
                c.moveTo(27, 8); c.lineTo(613, 8)
                c.lineWidth = 1.15
                c.strokeStyle = "rgba(255,255,255,0.96)"
                c.stroke()
                c.beginPath()
                c.moveTo(28, 52); c.lineTo(612, 52)
                c.lineWidth = 0.9
                c.strokeStyle = "rgba(5,48,80,0.72)"
                c.stroke()

                // Left application launcher: circular blue badge with a four-pane app mark.
                c.save()
                c.beginPath(); c.arc(38, 30, 14.2, 0, Math.PI*2)
                c.fillStyle = "#0B547A"; c.fill()
                c.lineWidth = 1.6; c.strokeStyle = "#E9FCFF"; c.stroke()
                c.beginPath(); c.arc(38, 30, 11.7, 0, Math.PI*2)
                var badge = c.createLinearGradient(26, 18, 49, 43)
                badge.addColorStop(0, "#F7FFFF")
                badge.addColorStop(0.24, "#B8F1F8")
                badge.addColorStop(0.68, "#55BBD9")
                badge.addColorStop(1, "#217BA8")
                c.fillStyle = badge; c.fill()
                c.lineWidth = 0.8; c.strokeStyle = "rgba(255,255,255,0.90)"; c.stroke()
                c.beginPath(); c.arc(38, 30, 9.4, Math.PI*1.08, Math.PI*1.92)
                c.lineWidth = 0.65; c.strokeStyle = "rgba(255,255,255,0.62)"; c.stroke()
                // Four white, slightly perspective-skewed application panes.
                polygon(c, [[32.5,24.0],[37.4,23.3],[37.4,29.0],[32.5,29.6]])
                c.fillStyle = "#FFFFFF"; c.fill()
                polygon(c, [[39.0,23.1],[44.0,22.4],[44.0,28.2],[39.0,28.9]])
                c.fillStyle = "#F9FFFF"; c.fill()
                polygon(c, [[32.5,31.0],[37.4,30.4],[37.4,36.1],[32.5,36.8]])
                c.fillStyle = "#FFFFFF"; c.fill()
                polygon(c, [[39.0,30.3],[44.0,29.7],[44.0,35.4],[39.0,36.0]])
                c.fillStyle = "#F9FFFF"; c.fill()
                c.restore()

                // Six slanted glass workspace indicators: cyan left bank, magenta right bank.
                for (var n = 0; n < 6; ++n) {
                    var workspaceNumber = n + 1
                    var workspaceUsed = root.usedWorkspaces.indexOf(workspaceNumber) >= 0
                    drawSlot(c, root.slotPositions[n], n >= 3, workspaceUsed, root.activeWorkspace === workspaceNumber, workspaceNumber)
                }

                // Central gold hexagonal PFP socket. The existing avatar image is layered above this.
                var centerHex = hexagon(320, 30, 24, 28)
                polygon(c, centerHex)
                c.save()
                c.shadowColor = "rgba(255,196,65,0.68)"
                c.shadowBlur = 7
                var gold = c.createLinearGradient(296, 3, 344, 57)
                gold.addColorStop(0, "#FFF4C8")
                gold.addColorStop(0.22, "#F1C65A")
                gold.addColorStop(0.56, "#C48B1D")
                gold.addColorStop(0.82, "#9A650E")
                gold.addColorStop(1, "#FFE8A0")
                c.fillStyle = gold
                c.fill()
                c.restore()
                polygon(c, hexagon(320, 30, 19.5, 22.5))
                c.fillStyle = "#EAFBFF"
                c.fill()
                c.lineWidth = 0.9
                c.strokeStyle = "#FFF5D6"
                c.stroke()
                c.restore()
            }
            Component.onCompleted: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }

        Image {
            id: profilePicture
            x: 301; y: 8; width: 38; height: 44
            source: Qt.resolvedUrl("avatar-hex.png")
            fillMode: Image.Stretch; smooth: true; mipmap: true
            asynchronous: true; cache: true
        }

        Canvas {
            id: centerFrame
            x: 0; y: 0; width: 640; height: 60; antialiasing: true
            onPaint: {
                var c = getContext("2d")
                c.clearRect(0, 0, width, height)
                c.save()
                c.lineJoin = "round"
                c.lineCap = "round"
                c.beginPath()
                c.moveTo(320,2); c.lineTo(344,16); c.lineTo(344,44)
                c.lineTo(320,58); c.lineTo(296,44); c.lineTo(296,16); c.closePath()
                c.shadowColor = "rgba(255,198,64,0.82)"
                c.shadowBlur = 8
                c.lineWidth = 3.6
                var rim = c.createLinearGradient(296, 4, 344, 57)
                rim.addColorStop(0, "#FFF9DF")
                rim.addColorStop(0.24, "#FFE28B")
                rim.addColorStop(0.56, "#D49A25")
                rim.addColorStop(0.82, "#A66D12")
                rim.addColorStop(1, "#FFF0B8")
                c.strokeStyle = rim
                c.stroke()
                c.shadowBlur = 0
                c.beginPath()
                c.moveTo(320,6); c.lineTo(340,18); c.lineTo(340,42)
                c.lineTo(320,54); c.lineTo(300,42); c.lineTo(300,18); c.closePath()
                c.lineWidth = 1.15
                c.strokeStyle = "rgba(255,250,226,0.98)"
                c.stroke()
                c.restore()
            }
            Component.onCompleted: requestPaint()
        }

        MouseArea {
            x: 20; y: 10; width: 36; height: 40
            hoverEnabled: true; acceptedButtons: Qt.LeftButton; cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleStart()
        }
        Repeater {
            model: 6
            delegate: MouseArea {
                required property int index
                x: root.slotPositions[index]+7; y: 20; width: 29; height: 20
                hoverEnabled: true; acceptedButtons: Qt.LeftButton; cursorShape: Qt.PointingHandCursor
                onClicked: root.focusWorkspace(index+1)
            }
        }
        MouseArea {
            x: 294; y: 1; width: 52; height: 58
            hoverEnabled: true; acceptedButtons: Qt.LeftButton; cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleProfile()
        }
        Text {
            x: 462; y: 8; width: 150; height: 42
            text: root.clockText; color: "#f5fdff"
            font.family: "Pilot Command"; font.pixelSize: 25; font.weight: Font.Normal
            horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
            renderType: Text.NativeRendering
        }


    }

    // ---------------- Cyberpunk music playback tray ----------------
    Rectangle {
        id: musicPanel
        x: 20; y: 66; width: 680; height: 108; z: 3
        visible: root.musicOpen || (root.glitchVisible && root.lastMenu === "music")
        opacity: root.musicOpen ? 1.0 : 0.0
        focus: root.musicOpen
        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        radius: 9
        border.width: 1.5
        border.color: "#9AF4FF"
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#B9F4FF" }
            GradientStop { position: 0.16; color: "#287FA8" }
            GradientStop { position: 0.54; color: "#0B3B5D" }
            GradientStop { position: 1.0; color: "#061D35" }
        }
        Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 7; color: "transparent"; border.width: 1; border.color: "#44D8F2" }
        Rectangle { x: 9; y: 8; width: parent.width - 18; height: 1; color: "#DDFBFF"; opacity: 0.75 }
        Rectangle { x: 9; y: parent.height - 9; width: parent.width - 18; height: 1; color: "#E94AAB"; opacity: 0.55 }

        Rectangle {
            x: 13; y: 14; width: 60; height: 60; radius: 6
            color: "#09263F"; border.width: 1; border.color: "#84ECFA"
            Text { anchors.centerIn: parent; text: "♫"; color: "#DDFBFF"; font.pixelSize: 30 }
            Image {
                anchors.fill: parent; anchors.margins: 1
                source: root.musicArtUrl
                visible: root.musicArtUrl.length > 0
                fillMode: Image.PreserveAspectCrop
                asynchronous: true; cache: true; smooth: true
            }
        }

        Text {
            x: 88; y: 12; width: 270; height: 23
            text: root.musicTitle
            color: "#F4FDFF"; font.family: "Pilot Command"; font.pixelSize: 13
            elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter
        }
        Text {
            x: 88; y: 36; width: 270; height: 17
            text: root.musicArtist
            color: "#BDEBF5"; font.pixelSize: 11
            elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter
        }
        Text {
            x: 88; y: 56; width: 270; height: 14
            text: root.musicSource.toUpperCase() + "  /  " + root.musicStatus.toUpperCase()
            color: "#FFB8E0"; font.family: "Pilot Command"; font.pixelSize: 8
            elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter
        }

        // Physical-style transport controls.
        Rectangle {
            x: 372; y: 25; width: 34; height: 34; radius: 17
            color: "#174E70"; border.width: 1; border.color: "#8FEFFF"
            Text { anchors.centerIn: parent; text: "|◀"; color: "#F1FDFF"; font.pixelSize: 14 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.controlMusic("previous") }
        }
        Rectangle {
            x: 414; y: 20; width: 44; height: 44; radius: 22
            gradient: Gradient { GradientStop { position: 0; color: "#F4FFFF" } GradientStop { position: 0.45; color: "#79DDEE" } GradientStop { position: 1; color: "#1977A3" } }
            border.width: 1.4; border.color: "#FFFFFF"
            Text { anchors.centerIn: parent; text: root.musicStatus === "Playing" ? "Ⅱ" : "▶"; color: "#073452"; font.pixelSize: 19 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.controlMusic("play-pause") }
        }
        Rectangle {
            x: 466; y: 25; width: 34; height: 34; radius: 17
            color: "#174E70"; border.width: 1; border.color: "#8FEFFF"
            Text { anchors.centerIn: parent; text: "▶|"; color: "#F1FDFF"; font.pixelSize: 14 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.controlMusic("next") }
        }
        Rectangle {
            x: 512; y: 27; width: 29; height: 29; radius: 14
            color: "#173D5B"; border.width: 1; border.color: "#65D5EC"
            Text { anchors.centerIn: parent; text: "−"; color: "#EAFBFF"; font.pixelSize: 17 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.controlMusic("volume-down") }
        }
        Rectangle {
            x: 546; y: 27; width: 29; height: 29; radius: 14
            color: "#173D5B"; border.width: 1; border.color: "#65D5EC"
            Text { anchors.centerIn: parent; text: "+"; color: "#EAFBFF"; font.pixelSize: 16 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.controlMusic("volume-up") }
        }
        Rectangle {
            x: 640; y: 9; width: 25; height: 22; radius: 5
            color: "#8B315F"; border.width: 1; border.color: "#FFC5E6"
            Text { anchors.centerIn: parent; text: "×"; color: "white"; font.pixelSize: 17 }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.closeMusic() }
        }

        Text {
            x: 88; y: 77; width: 55; height: 13
            text: root.formatMusicTime(root.musicPosition)
            color: "#D9F8FF"; font.pixelSize: 9; verticalAlignment: Text.AlignVCenter
        }
        Text {
            x: 602; y: 77; width: 63; height: 13
            text: root.formatMusicTime(root.musicLength)
            color: "#D9F8FF"; font.pixelSize: 9
            horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
        }
        Rectangle {
            x: 88; y: 94; width: 577; height: 5; radius: 2.5
            color: "#08243D"; border.width: 0.6; border.color: "#6ACFE2"
            Rectangle {
                width: parent.width * root.musicProgress; height: parent.height; radius: 2.5
                gradient: Gradient { GradientStop { position: 0; color: "#F5FFFF" } GradientStop { position: 0.45; color: "#65E2F4" } GradientStop { position: 1; color: "#EE75C2" } }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: if (root.musicLength > 0) root.controlMusic("seek", root.musicLength * Math.max(0, Math.min(1, mouse.x / width)))
            }
        }
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) { root.closeMusic(); event.accepted = true }
        }
    }

    // ---------------- Windows 8-style Start menu ----------------
    Rectangle {
        id: startMenu
        visible: root.startOpen || (root.glitchVisible && root.lastMenu === "start")
        opacity: root.startOpen ? 1.0 : 0.0
        scale: root.startOpen ? 1.0 : 0.975
        transformOrigin: Item.Top
        Behavior on opacity { NumberAnimation { duration: 165; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.18 } }
        x: 20; y: 66; width: 680; height: 400; z: 3
        radius: 17; border.width: 1.5; border.color: "#a7efff"
        gradient: Gradient {
            GradientStop { position: 0; color: "#e6fbff" }
            GradientStop { position: .20; color: "#8acff1" }
            GradientStop { position: .58; color: "#286eaa" }
            GradientStop { position: 1; color: "#092b50" }
        }
        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 15; color: "transparent"; border.width: 1; border.color: "#70ffffff" }
        Text { x: 20; y: 12; text: "START  /  UBUNTU METRO"; color: "#092a45"; font.family: "Pilot Command"; font.pixelSize: 17 }
        Text { x: 505; y: 15; width: 150; text: "SYSTEM ONLINE"; color: "#e9fbff"; font.pixelSize: 10; horizontalAlignment: Text.AlignRight }

        Rectangle {
            x: 18; y: 42; width: 644; height: 37; radius: 8
            color: "#c9f4ff"; border.width: 1; border.color: "#eaffff"
            Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "⌕"; color: "#286eaa"; font.pixelSize: 22 }
            TextInput {
                id: startSearch
                x: 42; y: 2; width: 590; height: 33
                color: "#0b2a45"; font.pixelSize: 15; selectByMouse: true
                clip: true
                onAccepted: root.searchStart(text)
            }
            Text { x: 42; y: 9; text: "Search apps, settings or the web…"; color: "#567c93"; font.pixelSize: 13; visible: startSearch.text.length===0 }
        }

        Repeater {
            model: root.appEntries
            delegate: Rectangle {
                required property int index
                required property var modelData
                x: 18 + (index%3)*216; y: 91 + Math.floor(index/3)*101
                width: 204; height: 92; radius: 9
                gradient: Gradient {
                    GradientStop { position: 0; color: modelData.c1 }
                    GradientStop { position: 1; color: modelData.c2 }
                }
                border.width: 1; border.color: "#aef5ff"
                Rectangle { x: 2; y: 2; width: parent.width-4; height: 22; radius: 7; color: "#52ffffff" }
                Text { x: 15; y: 16; text: modelData.icon; color: "#ffffff"; font.pixelSize: 31 }
                Text { x: 58; y: 18; text: modelData.label; color: "#ffffff"; font.family: "Pilot Command"; font.pixelSize: 13 }
                Text { x: 58; y: 43; text: modelData.detail; color: "#dff8ff"; font.pixelSize: 10 }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.launchProgram(modelData.command) }
            }
        }

        Text { x: 20; y: 304; text: "POWER"; color: "#e9fbff"; font.family: "Pilot Command"; font.pixelSize: 12 }
        Repeater {
            model: [ {label:"LOCK",cmd:"lock"}, {label:"SUSPEND",cmd:"suspend"}, {label:"RESTART",cmd:"reboot"}, {label:"POWER OFF",cmd:"poweroff"} ]
            delegate: Rectangle {
                required property int index
                required property var modelData
                x: 92 + index*143; y: 300; width: 132; height: 34; radius: 7
                color: "#233f5b"; border.width: 1; border.color: index===3 ? "#ffb1a6" : "#9eeaff"
                Text { anchors.centerIn: parent; text: modelData.label; color: "#ffffff"; font.family: "Pilot Command"; font.pixelSize: 10 }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        var cmd = modelData.cmd
                        if (cmd === "lock") root.runSystemCommand(["loginctl","lock-session"])
                        else root.runSystemCommand(["systemctl",cmd])
                    }
                }
            }
        }
        Text { x: 20; y: 348; text: "Tiles open installed desktop applications. Search opens matching apps or a browser search."; color: "#d9f7ff"; font.pixelSize: 10 }
    }

    // ---------------- Mechanized profile / iOS-like Control Center ----------------
    Rectangle {
        id: profileMenu
        visible: root.profileOpen || (root.glitchVisible && root.lastMenu === "profile")
        opacity: root.profileOpen ? 1.0 : 0.0
        scale: root.profileOpen ? 1.0 : 0.975
        transformOrigin: Item.Top
        Behavior on opacity { NumberAnimation { duration: 165; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.18 } }
        x: 20; y: 66; width: 680; height: 400; z: 3
        radius: 17; border.width: 1.5; border.color: "#b2efff"
        gradient: Gradient {
            GradientStop { position: 0; color: "#e8fbff" }
            GradientStop { position: .24; color: "#a7def4" }
            GradientStop { position: .66; color: "#4a9bc8" }
            GradientStop { position: 1; color: "#123a63" }
        }
        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 15; color: "transparent"; border.width: 1; border.color: "#70ffffff" }

        Image { x: 17; y: 13; width: 48; height: 48; source: Qt.resolvedUrl("avatar-hex.png"); fillMode: Image.PreserveAspectFit; smooth: true }
        Text { x: 74; y: 14; text: root.operatorName.toUpperCase(); color: "#0b2e4c"; font.family: "Pilot Command"; font.pixelSize: 17 }
        Text { x: 74; y: 38; text: "UBUNTU NIRI  /  LOCAL OPERATOR"; color: "#255d7d"; font.pixelSize: 10 }
        Text { x: 465; y: 20; width: 194; text: Qt.formatDate(new Date(), "dddd, d MMMM yyyy"); color: "#123c5b"; font.pixelSize: 11; horizontalAlignment: Text.AlignRight }
        // Small warm Aero status accents: pink, red, orange, and yellow.
        Rectangle { x: 615; y: 48; width: 8; height: 5; radius: 2; color: "#f4a8d0" }
        Rectangle { x: 626; y: 48; width: 8; height: 5; radius: 2; color: "#ef7d80" }
        Rectangle { x: 637; y: 48; width: 8; height: 5; radius: 2; color: "#f2a34f" }
        Rectangle { x: 648; y: 48; width: 8; height: 5; radius: 2; color: "#f3d36d" }

        // Calendar card.
        Rectangle {
            x: 17; y: 76; width: 306; height: 305; radius: 12
            color: "#bcecff"; border.width: 1; border.color: "#f2ffff"
            Text { x: 13; y: 11; text: "CALENDAR"; color: "#164363"; font.family: "Pilot Command"; font.pixelSize: 13 }
            Text { x: 13; y: 37; text: root.calendarTitle; color: "#0b2f4f"; font.pixelSize: 15; font.bold: true }
            Rectangle {
                x: 244; y: 9; width: 25; height: 25; radius: 6; color: "#4d91bf"
                Text { anchors.centerIn: parent; text: "‹"; color: "white"; font.pixelSize: 20 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.moveMonth(-1) }
            }
            Rectangle {
                x: 273; y: 9; width: 25; height: 25; radius: 6; color: "#4d91bf"
                Text { anchors.centerIn: parent; text: "›"; color: "white"; font.pixelSize: 20 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.moveMonth(1) }
            }
            Text { x: 9; y: 72; width: 288; text: "SUN       MON       TUE       WED       THU       FRI       SAT"; color: "#4c7894"; font.pixelSize: 8 }
            Repeater {
                model: 42
                delegate: Rectangle {
                    required property int index
                    readonly property int dayNumber: root.dayAt(index)
                    x: 9 + (index%7)*41; y: 93 + Math.floor(index/7)*31; width: 34; height: 27; radius: 6
                    visible: dayNumber > 0
                    color: root.isToday(dayNumber) ? "#f29bc7" : (dayNumber%2===0 ? "#8cc9e8" : "#a9ddf2")
                    border.width: root.isToday(dayNumber) ? 1.5 : 0.5; border.color: root.isToday(dayNumber) ? "#ffffff" : "#6ca9ca"
                    Text { anchors.centerIn: parent; text: parent.dayNumber>0 ? String(parent.dayNumber) : ""; color: "#103651"; font.pixelSize: 11; font.bold: root.isToday(parent.dayNumber) }
                }
            }
        }

        // Weather tile, connected to wttr.in when the menu opens.
        Rectangle {
            x: 337; y: 76; width: 326; height: 105; radius: 12
            gradient: Gradient { GradientStop { position: 0; color: "#ecfaff" } GradientStop { position: 1; color: "#80c9ec" } }
            border.width: 1; border.color: "#ffffff"
            Text { x: 14; y: 12; text: "WEATHER  /  TAGUIG"; color: "#194967"; font.family: "Pilot Command"; font.pixelSize: 12 }
            Text { x: 14; y: 43; width: 286; text: root.weatherText; color: "#0e3758"; font.pixelSize: 18; font.bold: true; elide: Text.ElideRight }
            Text { x: 14; y: 77; text: "LIVE WEATHER SERVICE"; color: "#4c7894"; font.pixelSize: 8 }
            Rectangle { x: 286; y: 12; width: 27; height: 27; radius: 7; color: "#3a91c2"; Text { anchors.centerIn: parent; text: "↻"; color: "white"; font.pixelSize: 18 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (!weatherProcess.running) weatherProcess.running = true }
            }
        }

        // Control-center card.
        Rectangle {
            x: 337; y: 192; width: 326; height: 189; radius: 12
            gradient: Gradient { GradientStop { position: 0; color: "#dff8ff" } GradientStop { position: 1; color: "#6caed6" } }
            border.width: 1; border.color: "#ffffff"
            Text { x: 14; y: 11; text: "CONTROL CENTER"; color: "#143f60"; font.family: "Pilot Command"; font.pixelSize: 13 }
            Text { x: 14; y: 41; text: "BRIGHTNESS"; color: "#315e7a"; font.pixelSize: 9 }
            Text { x: 265; y: 39; width: 46; text: String(root.brightnessValue)+"%"; color: "#143f60"; font.pixelSize: 11; horizontalAlignment: Text.AlignRight }
            Rectangle { id: brightnessTrack; x: 14; y: 62; width: 298; height: 13; radius: 7; color: "#32698e"; border.width: 1; border.color: "#e8fbff"
                Rectangle { width: parent.width * root.brightnessValue / 100; height: parent.height; radius: 7; gradient: Gradient { GradientStop { position: 0; color: "#ffffff" } GradientStop { position: 1; color: "#53c9ff" } } }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onPressed: root.setBrightness(mouse.x/width*100)
                    onPositionChanged: if (pressed) root.setBrightness(mouse.x/width*100)
                }
            }
            Rectangle { x: 14; y: 91; width: 143; height: 38; radius: 8; color: root.darkMode ? "#174a70" : "#f2b5d5"; border.width: 1; border.color: "#ffffff"
                Text { anchors.centerIn: parent; text: root.darkMode ? "DARK MODE  ●" : "LIGHT MODE  ○"; color: root.darkMode ? "#e8fbff" : "#59314a"; font.family: "Pilot Command"; font.pixelSize: 10 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleTheme() }
            }
            Rectangle { x: 167; y: 91; width: 145; height: 38; radius: 8; color: "#ed9cc5"; border.width: 1; border.color: "#ffffff"
                Text { anchors.centerIn: parent; text: "SYSTEM SETTINGS"; color: "#3d2740"; font.family: "Pilot Command"; font.pixelSize: 9 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.launchProgram("gnome-control-center") }
            }
            Text { x: 14; y: 145; text: "AERO UI  /  WAYLAND LAYER SHELL  /  NIRI"; color: "#315e7a"; font.pixelSize: 8 }
            Rectangle { x: 278; y: 140; width: 34; height: 34; radius: 9; color: "#e77879"; Text { anchors.centerIn: parent; text: "×"; color: "white"; font.pixelSize: 20 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.closeMenus() }
            }
        }
    }

    // CRT / cyberpunk glitch transition overlay. It is visual-only and never
    // takes input away from the menus. The same short sequence runs on open/close.
    Item {
        id: glitchOverlay
        anchors.fill: parent
        anchors.topMargin: 56
        visible: root.glitchVisible
        enabled: false
        z: 12

        Canvas {
            id: glitchCanvas
            anchors.fill: parent
            antialiasing: false
            onPaint: {
                var c = getContext("2d")
                c.clearRect(0, 0, width, height)
                var p = root.glitchPhase
                var flicker = (Math.sin(p * 41.0) + 1.0) * 0.5
                // Fine CRT scan lines.
                for (var y = 0; y < height; y += 4) {
                    c.fillStyle = "rgba(225,250,255," + (0.035 + flicker * 0.025) + ")"
                    c.fillRect(0, y, width, 1)
                }
                // Deterministic horizontal signal tears in cyan, white and magenta.
                for (var i = 0; i < 18; ++i) {
                    var seed = Math.abs(Math.sin(i * 91.713 + p * 19.17) * 43758.5453)
                    var r = seed - Math.floor(seed)
                    var yy = Math.floor((i * 53 + r * 47 + p * 97) % Math.max(1, height))
                    var hh = 1 + Math.floor(r * 4)
                    var xx = Math.floor((Math.sin(i * 6.7 + p * 31.0) * 0.5 + 0.5) * width * 0.18)
                    var ww = Math.max(28, Math.floor(width * (0.18 + r * 0.42)))
                    c.fillStyle = i % 3 === 0 ? "rgba(72,238,255,0.48)" : (i % 3 === 1 ? "rgba(255,91,184,0.36)" : "rgba(255,255,255,0.34)")
                    c.fillRect(xx, yy, ww, hh)
                }
                // Moving phosphor sweep, moving down on open and up on close phase loop.
                var sweepY = Math.floor((p < 0.5 ? p * 2.0 : (1.0 - p) * 2.0) * height)
                var beam = c.createLinearGradient(0, sweepY - 12, 0, sweepY + 12)
                beam.addColorStop(0, "rgba(120,240,255,0)")
                beam.addColorStop(0.5, "rgba(232,255,255,0.72)")
                beam.addColorStop(1, "rgba(80,190,255,0)")
                c.fillStyle = beam
                c.fillRect(0, sweepY - 12, width, 24)
                // Short RGB flash near the first frame.
                c.fillStyle = "rgba(255,90,180," + ((1.0 - p) * 0.10) + ")"
                c.fillRect(0, 0, width, height)
            }
        }
    }

    SequentialAnimation {
        id: glitchAnimation
        PropertyAnimation {
            target: root
            property: "glitchPhase"
            from: 0.0
            to: 1.0
            duration: 260
            easing.type: Easing.OutCubic
        }
        ScriptAction { script: root.glitchVisible = false }
    }




    Connections {
        target: root
        function onGlitchPhaseChanged() { glitchCanvas.requestPaint() }
        function onGlitchVisibleChanged() { glitchCanvas.requestPaint() }
    }

    Process {
        id: usernameQuery
        command: ["/usr/bin/id", "-un"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var detected = this.text.trim()
                if (detected.length > 0) root.operatorName = detected
            }
        }
    }
    Process {
        id: musicQuery
        command: ["/usr/bin/python3", root.musicHelperPath, "query"]
        stdout: StdioCollector { onStreamFinished: root.applyMusicPayload(this.text) }
    }
    Process {
        id: musicActionProcess
        onExited: musicPostActionTimer.restart()
    }
    Timer {
        id: musicPostActionTimer
        interval: 260; repeat: false
        onTriggered: root.refreshMusic()
    }
    Timer {
        id: musicPollTimer
        interval: 1200; repeat: true
        running: root.musicOpen
        onTriggered: root.refreshMusic()
    }
    IpcHandler {
        target: "hexHud"
        function toggleMusic(): void { root.toggleMusic() }
        function closeMusic(): void { root.closeMusic() }
    }

    Process { id: workspaceQuery; command: ["/bin/bash", root.ipcHelperPath, "workspaces"]; stdout: StdioCollector { onStreamFinished: root.applyWorkspaceJson(this.text) } }
    Process { id: focusWorkspaceProcess; command: ["/bin/bash", root.ipcHelperPath, "focus", "1"]; onExited: workspaceRefresh.restart() }
Process { id: fuzzelProcess; command: ["fuzzel"] }
    Process { id: launchProcess; command: ["/usr/bin/setsid", "-f", "kitty"] }
    Process { id: weatherProcess; command: ["curl", "-fsS", "--max-time", "8", "https://wttr.in/Taguig?format=%c+%t"]; stdout: StdioCollector { onStreamFinished: { var t=this.text.trim(); root.weatherText=t.length ? t : "WEATHER UNAVAILABLE" } } }
    Process { id: brightnessProcess; command: ["brightnessctl", "set", "70%"] }
    Timer {
        id: brightnessDebounce
        interval: 180; repeat: false
        onTriggered: {
            if (brightnessProcess.running) {
                brightnessDebounce.restart()
            } else {
                brightnessProcess.command = ["brightnessctl", "set", String(root.brightnessValue) + "%"]
                brightnessProcess.running = true
            }
        }
    }
    Process { id: themeProcess; command: ["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", "prefer-dark"] }

    function runSystemCommand(args) {
        systemProcess.command = args
        if (!systemProcess.running) systemProcess.running = true
    }
    Process { id: systemProcess; command: ["systemctl", "suspend"] }

    Timer {
        id: workspaceRefresh
        interval: 180; repeat: true; running: true
        onTriggered: if (!workspaceQuery.running) workspaceQuery.running = true
    }
    Timer {
        interval: 1000; repeat: true; running: true
        onTriggered: root.clockText = Qt.formatDateTime(new Date(), "h:mm AP")
    }
    Component.onCompleted: workspaceQuery.running = true
    onActiveWorkspaceChanged: hudCanvas.requestPaint()
    onUsedWorkspacesChanged: hudCanvas.requestPaint()
}
