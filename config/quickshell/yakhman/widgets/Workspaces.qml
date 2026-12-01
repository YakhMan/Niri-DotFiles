import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import qs

PanelWindow {
    anchors.top: true
    anchors.left: true
    anchors.right:true
    margins.top: 4
    implicitHeight: 37
    color: "transparent"
    
    exclusionMode: ExclusionMode.Ignore
    mask: Region { item: centerIsland }

    Rectangle {
        id: centerIsland
        anchors.horizontalCenter: parent.horizontalCenter
        width: workspaceDots.implicitWidth + 24
        height: 30
        radius: 15
        color: Theme.surface

        Item {
            id: workspaceDots
            anchors.centerIn: parent
            implicitWidth: dotRow.implicitWidth
            implicitHeight: 30

            property var workspaces: []
            property var focusedId: -1
            
            
            readonly property int maxSlots: 10

            Row {
                id: dotRow
                anchors.centerIn: parent
                spacing: 6

                Repeater {
                    model: workspaceDots.workspaces

                    Rectangle {
                        required property var modelData
                        
                        width: modelData.is_focused ? 50 : 20
                        height: 20
                        radius: 10
                        color: modelData.is_focused ? Theme.primary : Theme.surface_variant

                        Text {
                            anchors.centerIn: parent
                            text: modelData.idx
                            color: modelData.is_focused ? Theme.textonprimary : Theme.primary
                            font.pointSize: 9
                            font.bold: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                focusProc.command = ["niri", "msg", "action", "focus-workspace", String(modelData.idx)]
                                focusProc.running = true
                            }
                        }
                    }
                }
            }

            Process {
                id: listProc
                command: ["niri", "msg", "--json", "workspaces"]
                running: true

                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            var list = JSON.parse(this.text)
                            if (!list || list.length === 0) return
                            list.sort(function(a, b) { return a.idx - b.idx })

                            
                            var focusedIdx = -1
                            for (var i = 0; i < list.length; i++) {
                                if (list[i].is_focused) {
                                    focusedIdx = i
                                    break
                                }
                            }
                            if (focusedIdx < 0) return

                            var visibleList = []
                            var total = list.length
                            var max = workspaceDots.maxSlots

                            if (total <= max) {
                                
                                visibleList = list
                            } else {
                                
                                var startIdx = 0

                                
                                if (focusedIdx >= max - 1) {
                                    startIdx = focusedIdx - (max - 2)
                                }

                                
                                if (startIdx + max > total) {
                                    startIdx = total - max
                                }
                                
                                if (startIdx < 0) startIdx = 0

                                
                                for (var i = startIdx; i < startIdx + max; i++) {
                                    visibleList.push(list[i])
                                }
                            }

                            workspaceDots.workspaces = visibleList
                        } catch (e) {}
                    }
                }
            }

            Timer {
                interval: 200
                running: true
                repeat: true
                onTriggered: listProc.running = true
            }

            Process {
                id: focusProc
                running: false
            }
        }
    }
}