import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import qs

PanelWindow {
    anchors.top: true
    anchors.left: true
    margins.top: 4
    margins.left: 200
    implicitWidth: 160
    implicitHeight: 30
    color: "transparent"
    
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.surface
        implicitHeight: 30

        Text {
            id: ramText
            anchors.centerIn: parent
            color: Theme.primary
            font.pointSize: 10
            font.bold: true
            font.family: "Symbols Nerd Font"
            text: "--%"
        }

        Process {
            id: ramProc
            command: ["cat", "/proc/meminfo"]
            running: false

            stdout: StdioCollector {
                onStreamFinished: {
                    var text = this.text
                    var totalMatch = text.match(/MemTotal:\s+(\d+)/)
                    var availMatch = text.match(/MemAvailable:\s+(\d+)/)
                    if (totalMatch && availMatch) {
                        var total = parseInt(totalMatch[1])
                        var avail = parseInt(availMatch[1])
                        var pct = Math.round(((total - avail) / total) * 100)
                        ramText.text = String.fromCodePoint(0xefc5) + "  Memory : " + pct + "%"
                    }
                }
            }
        }

        Timer {
            interval: 1500
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: ramProc.running = true
        }
    }
}