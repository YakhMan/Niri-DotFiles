
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs

Item {
    id: notifWidget

    property bool isOpen: false
    property bool isLockedOpen: false

    property var makoHistory: []
    property var cliphistList: []

    property int popupHeight: 350

    // ==========================================
    // IPC TOGGLE
    // ==========================================

    function togglePanel() {
        if (isOpen && isLockedOpen) {
            isLockedOpen = false
            isOpen = false
        } else {
            closeTimer.stop()
            isLockedOpen = true
            isOpen = true
        }
    }

    function closePanel() {
        closeTimer.stop()
        isLockedOpen = false
        isOpen = false
    }

    // ==========================================
    // ANIMATION CONTROL
    // ==========================================

    onIsOpenChanged: {
        if (isOpen) {
            makoHistoryProcess.running = true
            cliphistProcess.running = true

            popupShown = true

            slideOut.stop()
            slideIn.start()
        } else {
            slideIn.stop()
            slideOut.start()
        }
    }

    property bool popupShown: false
    property real popupOffset: 350

    NumberAnimation {
        id: slideIn

        target: notifWidget
        property: "popupOffset"

        to: 0
        duration: 300

        easing.type: Easing.OutExpo
    }

    NumberAnimation {
        id: slideOut

        target: notifWidget
        property: "popupOffset"

        to: notifWidget.popupHeight
        duration: 400

        easing.type: Easing.InExpo

        onFinished: {
            if (!notifWidget.isOpen)
                notifWidget.popupShown = false
        }
    }

    // ==========================================
    // CLOSE TIMER
    // ==========================================

    Timer {
        id: closeTimer

        interval: 150
        repeat: false

        onTriggered: {
            if (!notifWidget.isLockedOpen &&
                !triggerHover.containsMouse &&
                !popupHover.containsMouse) {
                notifWidget.isOpen = false
            }
        }
    }

    // ==========================================
    // PROCESSES
    // ==========================================

    Process {
        id: makoHistoryProcess

        command: ["makoctl", "history", "-j"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let data = JSON.parse(text)

                    if (Array.isArray(data)) {
                        data.sort((a, b) =>
                            parseInt(b.id) - parseInt(a.id)
                        )

                        notifWidget.makoHistory = data
                    }
                } catch(e) {
                    notifWidget.makoHistory = []
                }
            }
        }
    }

    Process {
        id: cliphistProcess

        command: ["cliphist", "list"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                let lines = text.trim().split("\n")
                let result = []

                for (let line of lines) {
                    if (!line) continue

                    let parts = line.split("\t")

                    if (parts.length >= 2) {
                        result.push({
                            id: parts[0],
                            text: parts[1]
                        })
                    }
                }

                notifWidget.cliphistList = result
            }
        }
    }

    Process {
        id: cliphistCopyProcess
        command: ["sh", "-c", ""]
        running: false
    }

    Process {
        id: cliphistDeleteProcess
        command: ["sh", "-c", ""]
        running: false
    }

    Process {
        id: cliphistClearProcess

        command: [
            "sh",
            "-c",
            "cliphist wipe; pkill -f 'wl-paste --watch cliphist store'; wl-paste --watch cliphist store &"
        ]

        running: false

        onExited: {
            notifWidget.cliphistList = []
        }
    }

    Process {
        id: focusWindowProcess
        command: ["sh", "-c", ""]
        running: false
    }

    Component.onCompleted: {
        makoHistoryProcess.running = true
        cliphistProcess.running = true
    }

    // ==========================================
    // ANCHOR WINDOW
    // ==========================================

    PanelWindow {
        id: anchorWindow

        anchors {
            bottom: true
            right: true
        }

        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 250
        implicitHeight: 20

        Item {
            id: triggerZone

            anchors.fill: parent

            MouseArea {
                id: triggerHover
                anchors.fill: parent
                hoverEnabled: true

                onEntered: {
                    closeTimer.stop()
                    if(!notifWidget.isOpen) {
                        notifWidget.isOpen = true
                        notifWidget.popupShown =true
                    }
                }
            }
        }

        // ==========================================
        // POPUP WINDOW
        // ==========================================

        PopupWindow {
            id: notificationPopup
            color: "transparent"
            anchor.item: triggerZone

            anchor.edges: Edges.Bottom | Edges.Right
            anchor.gravity: Edges.Top | Edges.Left

            implicitWidth: 250
            implicitHeight: 350

            visible: notifWidget.popupShown

            grabFocus: false

            Item {
                anchors.fill: parent

                // Hover detection
                MouseArea {
                    id: popupHover

                    anchors.fill: parent

                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton

                    onEntered: {
                        closeTimer.stop()
                    }

                    onExited: {
                        if (!notifWidget.isLockedOpen)
                            closeTimer.start()
                    }
                }

                // ==========================================
                // ANIMATED CONTENT
                // ==========================================

                Item {
                    id: animatedContent

                    width: parent.width
                    height: parent.height

                    transform: Translate {
                        y: notifWidget.popupOffset
                        
                    }

                    Rectangle {
                        anchors.fill: parent

                        color: Theme.surface
                        radius: 16

                        border.width: 1
                        border.color: Theme.border

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12

                            spacing: 12

                            // ==================================
                            // NOTIFICATIONS
                            // ==================================

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                color: Theme.surface_variant
                                radius: 8

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 8

                                    spacing: 4

                                    Text {
                                        text: "Notifications"

                                        font.bold: true
                                        color: Theme.primary
                                    }

                                    ListView {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        clip: true
                                        spacing: 6

                                        model: notifWidget.makoHistory

                                        onModelChanged: {
                                            positionViewAtBeginning()
                                        }

                                        delegate: Rectangle {
                                            required property var modelData

                                            width: ListView.view.width
                                            implicitHeight: contentCol.implicitHeight + 16

                                            radius: 6

                                            color: Theme.surface_variant

                                            border.width: 1
                                            border.color: Theme.primary

                                            MouseArea {
                                                anchors.fill: parent

                                                cursorShape: Qt.PointingHandCursor

                                                onClicked: {
                                                    let appName =
                                                        modelData.app_name ||
                                                        modelData.desktop_entry ||
                                                        ""

                                                    if (appName !== "") {
                                                        let cmd =
                                                            `niri msg --json windows | jq -r '.[] | select(.app_id | ascii_downcase | contains("${appName.toLowerCase()}")) | .id' | head -n1 | xargs -r -I {} niri msg action focus-window --id {}`

                                                        focusWindowProcess.command = [
                                                            "sh",
                                                            "-c",
                                                            cmd
                                                        ]

                                                        focusWindowProcess.running = true
                                                    }

                                                    notifWidget.closePanel()
                                                }
                                            }

                                            Column {
                                                id: contentCol

                                                anchors.fill: parent
                                                anchors.margins: 8

                                                spacing: 4

                                                Text {
                                                    text: modelData.summary ||
                                                          modelData.app_name ||
                                                          "Notification"

                                                    font.bold: true
                                                    color: Theme.textonsurface

                                                    elide: Text.ElideRight
                                                    width: parent.width
                                                }

                                                Text {
                                                    text: modelData.body || ""

                                                    color: Theme.textonsurface

                                                    wrapMode: Text.Wrap
                                                    width: parent.width

                                                    maximumLineCount: 3
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ==================================
                            // CLIPBOARD
                            // ==================================

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                color: Theme.surface_variant
                                radius: 8

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 8

                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true

                                        Text {
                                            text: "Clipboard History"

                                            font.bold: true
                                            color: Theme.primary

                                            Layout.fillWidth: true
                                        }

                                        Text {
                                            text: "󰃢"

                                            font.family: "Symbols Nerd Font"
                                            font.pixelSize: 14

                                            color: clipClearHover.containsMouse
                                                   ? "red"
                                                   : Theme.textonsurface

                                            MouseArea {
                                                id: clipClearHover

                                                anchors.fill: parent
                                                hoverEnabled: true

                                                cursorShape: Qt.PointingHandCursor

                                                onClicked: {
                                                    cliphistClearProcess.running = true
                                                    closeTimer.stop()
                                                }
                                            }
                                        }
                                    }

                                    ListView {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        clip: true
                                        spacing: 4

                                        model: notifWidget.cliphistList

                                        onModelChanged: {
                                            positionViewAtBeginning()
                                        }

                                        delegate: Rectangle {
                                            required property var modelData
                                            required property int index

                                            width: ListView.view.width
                                            height: 40

                                            radius: 6

                                            color: Theme.surface_variant

                                            Text {
                                                anchors.fill: parent

                                                anchors.margins: 6
                                                anchors.rightMargin: 50

                                                text: modelData.text || ""

                                                color: Theme.textonsurface

                                                elide: Text.ElideRight

                                                verticalAlignment: Text.AlignVCenter
                                            }

                                            Row {
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter

                                                anchors.rightMargin: 8

                                                spacing: 10
                                                z: 99

                                                // COPY

                                                Text {
                                                    text: "󰆏"

                                                    font.family: "Symbols Nerd Font"
                                                    font.pixelSize: 14

                                                    color: copyHover2.containsMouse
                                                           ? Theme.primary
                                                           : Theme.textonsurface

                                                    MouseArea {
                                                        id: copyHover2

                                                        anchors.fill: parent
                                                        hoverEnabled: true

                                                        cursorShape: Qt.PointingHandCursor

                                                        onClicked: {
                                                            cliphistCopyProcess.command = [
                                                                "sh",
                                                                "-c",
                                                                `echo "${modelData.id}" | cliphist decode | wl-copy`
                                                            ]

                                                            cliphistCopyProcess.running = true

                                                            closeTimer.stop()
                                                        }
                                                    }
                                                }

                                                // DELETE

                                                Text {
                                                    text: "󰩹"

                                                    font.family: "Symbols Nerd Font"
                                                    font.pixelSize: 14

                                                    color: delHover2.containsMouse
                                                           ? "red"
                                                           : Theme.textonsurface

                                                    MouseArea {
                                                        id: delHover2

                                                        anchors.fill: parent
                                                        hoverEnabled: true

                                                        cursorShape: Qt.PointingHandCursor

                                                        onClicked: {
                                                            cliphistDeleteProcess.command = [
                                                                "sh",
                                                                "-c",
                                                                `echo "${modelData.id}" | cliphist delete`
                                                            ]

                                                            cliphistDeleteProcess.running = true

                                                            let newList =
                                                                notifWidget.cliphistList.slice()

                                                            newList.splice(index, 1)

                                                            notifWidget.cliphistList = newList

                                                            closeTimer.stop()

                                                            refreshCliphistTimer.start()
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ==========================================
    // CLIPBOARD REFRESH
    // ==========================================

    Timer {
        id: refreshCliphistTimer

        interval: 100

        onTriggered: {
            cliphistProcess.running = true
        }
    }







}
