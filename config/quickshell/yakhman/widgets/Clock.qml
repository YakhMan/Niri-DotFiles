import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs

PanelWindow {
    anchors.top: true
    anchors.right: true
    margins.top: 4
    margins.right: 150
    implicitWidth: 180
    implicitHeight: 30
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
        anchors.fill: parent
        radius: 28
        color: Theme.surface
        
        Text {
            id: clock
            
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.primary
            font.bold: true
            font.pointSize: 11
        }

        Process {
            id: dateProc
            command: ["date", "+%I:%M %p | %Y/%m/%d"]
            running: true

            stdout: StdioCollector {
                onStreamFinished: clock.text = this.text.trim()
            }
        }

        Timer {
            interval: 30000
            running: true
            repeat: true
            onTriggered: dateProc.running = true
        }
    }
}