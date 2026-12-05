pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string path: Quickshell.env("WALLPICK_CONFIG") ? Quickshell.env("WALLPICK_CONFIG") : (home + "/.config/wallpick/config.json")
    readonly property string appDir: Quickshell.env("WALLPICK_DIR") ? Quickshell.env("WALLPICK_DIR") : (Quickshell.shellDir + "/..")
    readonly property string cacheDir: Quickshell.env("WALLPICK_CACHE") ? Quickshell.env("WALLPICK_CACHE") : (home + "/.cache/wallpick")
    readonly property string thumbsDir: cacheDir + "/thumbs"

    property var raw: ({})
    property bool ready: false

    function expand(p) {
        if (typeof p === "string" && p.startsWith("~")) return home + p.slice(1);
        return p;
    }

    readonly property string wallpaperDir: expand(raw.wallpaperDir || "~/Pictures/Wallpapers")
    readonly property bool applyOnSelect: raw.applyOnSelect !== false
    readonly property string sort: raw.sort === "modified" ? "modified" : "name"
    readonly property int thumbHeight: raw.thumbHeight > 0 ? raw.thumbHeight : 150
    readonly property real previewHeight: raw.previewHeight > 0 ? raw.previewHeight : 0.55
    readonly property string font: raw.font || "sans-serif"
    readonly property int borderRadius: raw.borderRadius !== undefined ? raw.borderRadius : 12
    readonly property string screen: raw.screen || "all"
    readonly property bool videoThumbnails: raw.videoThumbnails !== false
    readonly property string transition: raw.transition || "fade"
    readonly property var colors: Object.assign({ bg: "#1e1e2e", fg: "#cdd6f4", accent: "#f5c2e7", backdrop: "#66000000" }, raw.colors || {})

    function parse(txt) {
        let parsed = {};
        try {
            parsed = txt.trim() !== "" ? JSON.parse(txt) : {};
        } catch (e) {
            console.warn("wallpick: config.json is not valid json:", e);
        }
        root.raw = parsed;
        root.ready = true;
    }

    FileView {
        path: root.path
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parse(text())
        onLoadFailed: root.parse("")
    }
}
