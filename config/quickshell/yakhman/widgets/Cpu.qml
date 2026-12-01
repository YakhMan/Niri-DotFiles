import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs


PanelWindow {
    anchors.top: true
    anchors.left: true
    margins.top: 4
    margins.left: 55
    implicitWidth: 130
    implicitHeight: 30
    color: "transparent"
    
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Theme.surface
        implicitHeight: 30

        Text {
            id: cpuText
            anchors.centerIn: parent
            color: Theme.primary
            font.family: "Symbols Nerd Font"
            font.bold: true
            font.pointSize: 10
            text: "--%"

            property real prevIdle: 0
            property real prevTotal: 0
        }

        Process {
            id: cpuProc
            command: ["cat", "/proc/stat"]
            running: false

            stdout: StdioCollector {
                onStreamFinished: {
                    var lines = this.text.split("\n")
                    var parts = lines[0].trim().split(/\s+/)
                    var idle = parseInt(parts[4]) + parseInt(parts[5])
                    var total = 0
                    for (var i = 1; i < parts.length; i++) total += parseInt(parts[i])

                    if (cpuText.prevTotal > 0) {
                        var dIdle = idle - cpuText.prevIdle
                        var dTotal = total - cpuText.prevTotal
                        if (dTotal > 0)
                            cpuText.text = String.fromCodePoint(0xf4bc) + "  CPU : " + Math.round((1 - dIdle / dTotal) * 100) + "%"
                    }
                    cpuText.prevIdle = idle
                    cpuText.prevTotal = total
                }
            }
        }

        Timer {
            interval: 1500
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: cpuProc.running = true
        }
    }
}