import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

FocusScope {

    QtObject {
    id: color
    property color primary: "#96d3f8"
    property color surface_variant: "#636363"
    property color surface: "#cc111111"
    property color textonprimary: "#030303"
    property color textonerror: "#030303"
    property color textonsurface: "#1a1b26"
    property color border: "#333333"
    property color fixedwhite: '#f4f3f3' 
    property color error: "#f38ba8" 

    property FileView colorsFile: FileView {
        path: Quickshell.env("HOME") + "/.cache/matugen/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text())
                
                
                if (data.primary) color.primary = data.primary
                if (data.on_primary) color.textonprimary = data.on_primary
                if (data.surface) color.surface = data.surface
                if (data.on_surface) color.textonsurface = data.on_surface
                if (data.surface_variant) color.surface_variant = data.surface_variant
                if (data.error) color.error = data.error
                if (data.on_error) color.textonerror = data.textonprimary
                if (data.outline_variant) color.border = data.outline_variant
                
            } catch (e) {
                console.log("Theme: Failed to parse Matugen colors.json", e)
            }
        }
    }
 }
    id: root
    Process {
        id:matugenrun
        command: ["sh","-c","~/.config/quickshell/wallpick/scripts/watcher.sh"]
        running: true
    }
    
    signal applyRequested(string path)
    signal closeRequested()

    property string lastApplied: ""
    property int wheelAccum: 0
    readonly property int count: files.count
    readonly property string currentPath: (strip.currentIndex >= 0 && strip.currentIndex < files.count) ? files.get(strip.currentIndex, "filePath") : ""
    readonly property string currentName: (strip.currentIndex >= 0 && strip.currentIndex < files.count) ? files.get(strip.currentIndex, "fileName") : ""
    readonly property int thumbW: Math.round(Config.thumbHeight * 16 / 9)
    readonly property int gap: Math.round(Config.thumbHeight * 0.1)

    function isVideo(p) {
        return /\.(mp4|mkv|webm|mov)$/i.test(p);
    }

    function thumbFor(p) {
        return Config.thumbsDir + "/" + Qt.md5(p) + ".jpg";
    }

    function displaySource(p) {
        if (!p) return "";
        return "file://" + (isVideo(p) ? thumbFor(p) : p);
    }

    function step(delta) {
        if (files.count === 0) return;
        let i = strip.currentIndex + delta;
        if (i < 0) i = 0;
        if (i >= files.count) i = files.count - 1;
        strip.currentIndex = i;
    }

    function confirm() {
        if (!Config.applyOnSelect && root.currentPath !== "") root.applyRequested(root.currentPath);
        root.closeRequested();
        
    }

    function selectInitial() {
        
        let want = currentFile.text().trim();
        let idx = -1;
        if (want !== "") {
            for (let i = 0; i < files.count; i++) {
                if (files.get(i, "filePath") === want) { idx = i; break; }
            }
        }
        if (idx < 0) idx = 0;
        root.lastApplied = idx < files.count ? files.get(idx, "filePath") : "";
        strip.positionViewAtIndex(idx, ListView.Center);
        strip.currentIndex = idx;
        liveApply.stop();
        
        
    }

    FolderListModel {
        id: files
        folder: "file://" + Config.wallpaperDir
        showDirs: false
        showDotAndDotDot: false
        nameFilters: Config.videoThumbnails
            ? ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.bmp", "*.mp4", "*.mkv", "*.webm", "*.mov"]
            : ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.bmp"]
        sortField: Config.sort === "modified" ? FolderListModel.Time : FolderListModel.Name
        sortReversed: Config.sort === "modified"
        sortCaseSensitive: false
        onStatusChanged: if (status === FolderListModel.Ready) root.selectInitial()
    }

    FileView {
        id: currentFile
        path: Config.cacheDir + "/wallpaper/current_default"
        onLoaded: if (files.status === FolderListModel.Ready) root.selectInitial()
    }

    Timer {
        id: liveApply
        interval: 120
        onTriggered: {
            if (!Config.applyOnSelect) return;
            if (root.currentPath === "" || root.currentPath === root.lastApplied) return;
            root.lastApplied = root.currentPath;
            root.applyRequested(root.currentPath);
        }
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Left: case Qt.Key_A: case Qt.Key_H: case Qt.Key_Up: case Qt.Key_K: root.step(-1); break;
        case Qt.Key_Right: case Qt.Key_D: case Qt.Key_L: case Qt.Key_Down: case Qt.Key_J: root.step(1); break;
        case Qt.Key_Home: strip.currentIndex = 0; break;
        case Qt.Key_End: strip.currentIndex = files.count - 1; break;
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: root.confirm(); break;
        case Qt.Key_Escape: case Qt.Key_Q: root.closeRequested(); break;
        default: return;
        }
        event.accepted = true;
    }

    WheelHandler {
        target: null
        onWheel: event => {
            let d = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            root.wheelAccum += d;
            while (root.wheelAccum <= -60) { root.step(1); root.wheelAccum += 60; }
            while (root.wheelAccum >= 60) { root.step(-1); root.wheelAccum -= 60; }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: files.status === FolderListModel.Ready && files.count === 0
        text: "no wallpapers in " + Config.wallpaperDir
        color: color.primary
        font.family: Config.font
        font.pixelSize: 18
    }

    Item {
        id: preview
        visible: files.count > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: caption.top
        anchors.bottomMargin: 18
        height: Math.round(parent.height * Config.previewHeight)
        width: Math.min(Math.round(height * 16 / 9), Math.round(parent.width * 0.8))

        Rectangle {
            id: previewMask
            anchors.fill: parent
            radius: Config.borderRadius * 1.5
            visible: false
            layer.enabled: true
        }

        Rectangle {
            anchors.fill: parent
            radius: Config.borderRadius * 1.5
            color: Config.colors.bg
            border.color: color.primary
            border.width: 2
        }

        Item {
            anchors.fill: parent
            anchors.margins: 2
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: previewMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            Image {
                id: previewImage
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: 1920
                source: root.displaySource(root.currentPath)
                onSourceChanged: fade.restart()
                NumberAnimation on opacity { id: fade; from: 0.35; to: 1; duration: 220 }
            }
        }
    }

    Row {
        id: caption
        visible: files.count > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: strip.top
        anchors.bottomMargin: 22
        spacing: 14

        Text {
            text: root.currentName
            color: color.primary
            font.family: Config.font
            font.pixelSize: 16
            font.bold: true
        }
        Text {
            text: (strip.currentIndex + 1) + " / " + files.count
            color: color.primary
            opacity: 0.6
            font.family: Config.font
            font.pixelSize: 16
        }
    }

    ListView {
        id: strip
        visible: files.count > 0
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(parent.height * 0.06)
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(Config.thumbHeight * 1.3)
        orientation: ListView.Horizontal
        spacing: root.gap
        model: files
        clip: false
        interactive: false
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: Math.round((width - root.thumbW) / 2)
        preferredHighlightEnd: Math.round((width + root.thumbW) / 2)
        highlightMoveDuration: 180
        highlightResizeDuration: 0
        cacheBuffer: root.thumbW * 6
        onCurrentIndexChanged: liveApply.restart()

        delegate: Item {
            id: tile
            required property int index
            required property string filePath
            required property string fileName
            width: root.thumbW
            height: strip.height
            readonly property bool current: ListView.isCurrentItem
            readonly property bool video: root.isVideo(filePath)

            Item {
                id: thumb
                anchors.centerIn: parent
                width: root.thumbW
                height: Config.thumbHeight
                scale: tile.current ? 1.12 : 1.0
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                Rectangle {
                    id: tileMask
                    anchors.fill: parent
                    radius: Config.borderRadius
                    visible: false
                    layer.enabled: true
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Config.borderRadius
                    color: Config.colors.bg
                    border.color: tile.current ? color.primary : "transparent"
                    border.width: 2
                    Behavior on border.color { ColorAnimation { duration: 160 } }
                }

                Item {
                    anchors.fill: parent
                    anchors.margins: 2
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: tileMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }
                    Image {
                        id: thumbImage
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize.height: Config.thumbHeight * 2
                        source: root.displaySource(tile.filePath)
                        opacity: tile.current ? 1 : 0.75
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                        onStatusChanged: if (status === Image.Error && tile.video && !frameProc.running && !frameProc.tried) frameProc.running = true
                    }
                }

                Text {
                    visible: tile.video
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 8
                    text: "video"
                    color: color.primary
                    font.family: Config.font
                    font.pixelSize: 11
                    opacity: 0.8
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: strip.currentIndex = tile.index
                }
            }

            Process {
                id: frameProc
                property bool tried: false
                command: ["ffmpeg", "-y", "-loglevel", "error", "-ss", "1", "-i", tile.filePath, "-frames:v", "1", "-vf", "scale=-2:" + (Config.thumbHeight * 4), root.thumbFor(tile.filePath)]
                onExited: {
                    tried = true;
                    let src = thumbImage.source;
                    thumbImage.source = "";
                    thumbImage.source = src;
                    if (tile.current) { let p = previewImage.source; previewImage.source = ""; previewImage.source = p; }
                }
            }

            
        }
    }
}

