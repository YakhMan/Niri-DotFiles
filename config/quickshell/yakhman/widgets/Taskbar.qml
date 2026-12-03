import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs

Item {
    id: taskbarWidget
    
    property bool isOpen: false
    property bool isHovered: false
    property var openWindows: []
    property int focusedWindowId: -1

    Process {
        id: fetchProc
        command: ["niri", "msg", "--json", "windows"]
        running: true
        
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var list = JSON.parse(this.text)
                    list.sort(function(a, b) { return a.id - b.id })
                    
                    var focusId = -1
                    for (var i = 0; i < list.length; i++) {
                        if (list[i].is_focused) {
                            focusId = list[i].id
                            break
                        }
                    }
                    
                    if (list.length !== taskbarWidget.openWindows.length || focusId !== taskbarWidget.focusedWindowId) {
                        taskbarWidget.focusedWindowId = focusId
                        taskbarWidget.openWindows = list
                    } else {
                        var changed = false
                        for (var j = 0; j < list.length; j++) {
                            if (list[j].id !== taskbarWidget.openWindows[j].id) {
                                changed = true
                                break
                            }
                        }
                        if (changed) {
                            taskbarWidget.focusedWindowId = focusId
                            taskbarWidget.openWindows = list
                        }
                    }
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 250
        running: true
        repeat: true
        onTriggered: fetchProc.running = true
    }

    function getGroupedWindows() {
        var groups = {}
        for (var i = 0; i < openWindows.length; i++) {
            var win = openWindows[i]
            var appId = win.app_id
            if (!groups[appId]) {
                groups[appId] = { app_id: appId, windows: [] }
            }
            groups[appId].windows.push(win)
        }
        var result = []
        for (var key in groups) {
            result.push(groups[key])
        }
        return result
    }

    
    PanelWindow {
        id: hoverTrigger
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 15 
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore

        MouseArea {
            width: 400 
            height: parent.height
            anchors.horizontalCenter: parent.horizontalCenter
            hoverEnabled: true
            onEntered: {
                taskbarWidget.isHovered = true
                taskbarWidget.isOpen = true
            }
            onExited: {
                taskbarWidget.isHovered = false
            }
        }
    }

    
    PanelWindow {
        id: taskbarWindow
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 45
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore

        Rectangle {
            id: dockContent
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(100, appRow.implicitWidth + 24)
            height: 43
            radius: 16
            color: Theme.surface 
            border.color: Theme.border
            border.width: 1

            y: taskbarWidget.isOpen ? 0 : 80 
            Behavior on y { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

            HoverHandler {
                onHoveredChanged: {
                    taskbarWidget.isHovered = hovered
                }
            }

            Row {
                id: appRow
                anchors.centerIn: parent
                spacing: 12
                
                Repeater {
                    model: taskbarWidget.getGroupedWindows()
                    
                    Rectangle {
                        required property var modelData
                        width: 36
                        height: 36
                        radius: 8
                        
                        property bool hasFocus: {
                            for (var i = 0; i < modelData.windows.length; i++) {
                                if (modelData.windows[i].id === taskbarWidget.focusedWindowId) return true
                            }
                            return false
                        }
                        
                        color: hasFocus ? Theme.surface_variant : (appMouseArea.containsMouse ? Theme.surface_variant  : "transparent")
                        Behavior on color { ColorAnimation { duration: 150 } }
                        
                        property var desktopEntry: DesktopEntries.byId(modelData.app_id)
                        property string iconName: desktopEntry ? desktopEntry.icon : ""

                        IconImage {
                            anchors.centerIn: parent
                            source: Quickshell.iconPath(parent.iconName)
                            implicitSize: 25
                            visible: parent.iconName !== ""
                            
                            Text {
                                anchors.centerIn: parent
                                visible: parent.status !== Image.Ready
                                text: modelData.app_id.substring(0, 2).toUpperCase()
                                color: appMouseArea.containsMouse ? Theme.textonprimary : Theme.primary
                                font.pointSize: 8
                                font.bold: true
                            }
                        }
                        
                        Text {
                            anchors.centerIn: parent
                            visible: parent.iconName === ""
                            text: modelData.app_id.substring(0, 2).toUpperCase()
                            color: appMouseArea.containsMouse ? Theme.textonprimary : Theme.primary
                            font.pointSize: 8
                            font.bold: true
                        }
                        
                        Text {
                            anchors.bottom: parent.bottom
                            anchors.right: parent.right
                            anchors.margins: 2
                            visible: modelData.windows.length > 1
                            text: modelData.windows.length
                            color: appMouseArea.containsMouse ? Theme.textonprimary : Theme.primary
                            font.pointSize: 8
                            font.bold: true
                        }
                        
                        MouseArea {
                            id: appMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var wins = modelData.windows
                                var targetId = wins[0].id 

                                for (var i = 0; i < wins.length; i++) {
                                    if (wins[i].id === taskbarWidget.focusedWindowId) {
                                        var nextIndex = (i + 1) % wins.length 
                                        targetId = wins[nextIndex].id
                                        break
                                    }
                                }

                                Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(targetId)])
                            }
                        }
                    }
                }
            }
        }
    }

    
    Timer {
        interval: 250
        running: taskbarWidget.isOpen
        repeat: true
        onTriggered: {
            if (!taskbarWidget.isHovered) {
                taskbarWidget.isOpen = false
            }
        }
    }
}