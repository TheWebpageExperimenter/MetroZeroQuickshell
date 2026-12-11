import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property string wallpaperDirectory:
        Quickshell.env("HOME") + "/.config/quickshell/hex-hud/background"

    property string statePath:
        Quickshell.env("HOME") + "/.local/state/hex-hud-wallpaper/current"

    property string currentWallpaper: ""

    FileView {
        id: wallpaperState
        path: root.statePath
        watchChanges: true

        onLoaded: {
            const path = wallpaperState.text().trim()
            if (path.length > 0)
                root.currentWallpaper = path
        }

        onFileChanged: reload()
    }

    PanelWindow {
        id: wallpaperBackground

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "hex-hud-wallpaper"

        focusable: false
        color: "#000000"

        Image {
            anchors.fill: parent
            source: root.currentWallpaper.length > 0
                ? "file://" + root.currentWallpaper
                : ""

            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
        }
    }

    Carousel {
        id: carousel

        anchors.fill: parent

        wlrNamespace: "hex-hud-wallpaper-carousel"

        defaultWallpaperFolder: root.wallpaperDirectory
        currentWallpaperPath: root.currentWallpaper

        getFocusedScreen: () => Quickshell.screens[0] ?? null

        cfg: ({
            carouselMode: "wrap",
            cacheSize: 12,
            wallpaperDirectory: root.wallpaperDirectory
        })

        hasWallpaperConfigured: true

        shellSettingsHint: "Add images to your Hex HUD background directory."

        scrimColor: "#DD061222"
        searchBackgroundColor: "#F20B1B30"
        searchTextColor: "#DDF5FF"
        searchPlaceholderColor: "#77AACC"
        searchBorderColor: "#5577CCEE"
        searchFocusBorderColor: "#00BFFF"

        fontFamily: "Oxanium"

        onWallpaperPicked: (fullPath, screenName) => {
            Quickshell.execDetached([
                Quickshell.env("HOME") + "/.local/bin/hex-hud-wallpaper-set",
                fullPath
            ])
        }
    }

    IpcHandler {
        target: "wallpaperCarousel"

        function toggle(): string {
            carousel.toggle()
            return carousel.overlayVisible ? "opened" : "closed"
        }

        function open(): string {
            carousel.open()
            return "opened"
        }

        function close(): string {
            carousel.close()
            return "closed"
        }

        function cycleNext(): string {
            return carousel.cycle(1)
        }

        function cyclePrevious(): string {
            return carousel.cycle(-1)
        }
    }
}
