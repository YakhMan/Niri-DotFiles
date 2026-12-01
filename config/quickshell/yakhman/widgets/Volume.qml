import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs

Item {
    id: volumeWidget

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink, Pipewire.defaultAudioSource ]
    }

    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property bool muted: audio?.muted ?? false
    readonly property int volume: audio ? Math.round(audio.volume * 100) : 0

    readonly property var micAudio: Pipewire.defaultAudioSource?.audio ?? null
    readonly property bool micMuted: micAudio?.muted ?? false
    readonly property int micVolume: micAudio ? Math.round(micAudio.volume * 100) : 0

    property bool isOpen: false
    property bool isHovered: false
    property bool showVolumePercent: false
    property bool showMicPercent: false

    Timer {
        id: volumePercentTimer
        interval: 1000
        onTriggered: volumeWidget.showVolumePercent = false
    }

    Timer {
        id: micPercentTimer
        interval: 1000
        onTriggered: volumeWidget.showMicPercent = false
    }

    // Timer to close the panel when not hovered
    Timer {
        id: autoCloseTimer
        interval: 1000
        repeat: false
        onTriggered: {
            if (volumeWidget.isOpen && !volumeWidget.isHovered) {
                volumeWidget.isOpen = false
                volumeFadeAnimation.start()
                volumeSlideAnimation.start()
            }
        }
    }

    Timer {
        id: hoverCloseTimer
        interval: 100
        repeat: false
        onTriggered: {    
         volumeWidget.isOpen = false
         volumeFadeAnimation.start()
         volumeSlideAnimation.start()
        }
    }

    
    

    // Watch for volume/mute changes to trigger the OSD
    onVolumeChanged: { if (isOpen) autoCloseTimer.restart() }
    onMutedChanged: { if (isOpen) autoCloseTimer.restart() }
    onMicVolumeChanged: { if (isOpen) autoCloseTimer.restart() }
    onMicMutedChanged: { if (isOpen) autoCloseTimer.restart() }

    // ---- Original Bar Button ----
    PanelWindow {
        id: volumePanel
        anchors.top: true
        anchors.right: true
        margins.top: 4
        margins.right: 50
        implicitWidth: 46
        implicitHeight: 30
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        Rectangle {
            anchors.centerIn: parent
            width: 30
            height: 30
            radius: 8
            color: volumeButtonMouseArea.containsMouse ? Theme.primary : Theme.surface

            Text {
                anchors.centerIn: parent
                font.family: "Symbols Nerd Font"
                font.pixelSize: 16
                font.bold: true
                color: volumeButtonMouseArea.containsMouse ? Theme.textonprimary : Theme.primary
                text: {
                    if (volumeWidget.muted || volumeWidget.volume === 0) return String.fromCodePoint(0xF026)
                    if (volumeWidget.volume < 50) return String.fromCodePoint(0xF027)
                    return String.fromCodePoint(0xF028)
                }
            }

            MouseArea {
                id: volumeButtonMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (volumeWidget.isOpen) {
                        volumeWidget.isOpen = false
                        volumeFadeAnimation.start()
                        volumeSlideAnimation.start()
                    } else {
                        volumeWidget.isOpen = true
                        autoCloseTimer.restart()
                    }
                }
                onWheel: (wheel) => {
                    if (!volumeWidget.audio) return
                    let step = wheel.angleDelta.y > 0 ? 0.1: -0.1
                    volumeWidget.audio.volume = Math.max(0, Math.min(1, volumeWidget.audio.volume + step))
                    if (!volumeWidget.isOpen) volumeWidget.isOpen = true
                    autoCloseTimer.restart()
                }
            }
        }
    }

    
   

    // ---- Slide-out Panel ----
    PanelWindow {
        id: verticalPanel
        anchors.right: true
        margins.top: 0
        margins.bottom: 0
        margins.right: 0
        implicitWidth: 60
        implicitHeight: 330
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore

        Item {
            id: volumePopupContent
            anchors.fill: parent
            opacity: 0.0
            property real slideX: 60
            transform: Translate { x: volumePopupContent.slideX }

            states: State {
                name: "visible"
                when: volumeWidget.isOpen
                PropertyChanges { target: volumePopupContent; opacity: 1.0; slideX: 0 }
            }

            transitions: Transition {
                NumberAnimation { property: "opacity"; duration: 400; easing.type: Easing.OutExpo }
                NumberAnimation { property: "slideX"; duration: 400; easing.type: Easing.OutExpo }
            }

            NumberAnimation on opacity {
                id: volumeFadeAnimation
                running: false
                to: 1
                duration: 300
                easing.type: Easing.InOutQuad
            }

            NumberAnimation on slideX {
                id: volumeSlideAnimation
                running: false
                to: 60
                duration: 300
                easing.type: Easing.InOutQuad
            }

            Rectangle {
                anchors.centerIn: parent
                width: 52
                height: 330
                color: Theme.surface
                radius: 26
                border.color: Theme.border
                border.width: 1

                // Track if the mouse is hovering over the actual panel
                
                Column {
                    anchors.centerIn: parent
                    spacing: 18

                    // ---- Volume Slider ----
                    Item {
                        width: 28
                        height: 130

                        Rectangle {
                            anchors.fill: parent
                            radius: 15
                            color: Theme.surface_variant
                        }

                        Rectangle {
                            id: bar1
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 28 + ((parent.height - 129) * (volumeWidget.volume))
                            radius: 28
                            color: Theme.primary
                        }
                        RectangularShadow {
                            anchors.fill: soundknob
                             offset.x: 0
                             offset.y: 0
                             radius: soundknob.radius
                             blur: 30
                             spread:-9
                             color: Qt.darker(0.5)
                        }

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 14
                            id: soundknob
                            color: Theme.fixedwhite
                            border.color: "#00000044"
                            border.width: 1
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 102 - ((volumeWidget.volume) * (1))
                              Text {
                                scale: volumeWidget.showVolumePercent ? 1.11 : 1.0
                                Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                                anchors.centerIn: parent
                                font.family:  "","Symbols Nerd Font"
                                font.pointSize: 10
                                font.bold: true
                                color: Theme.textonprimary
                                text: volumeWidget.showVolumePercent ? volumeWidget.volume : (
                                    volumeWidget.muted || volumeWidget.volume === 0 ? String.fromCodePoint(0xF026) :
                                    volumeWidget.volume < 50 ? String.fromCodePoint(0xF027) :
                                    String.fromCodePoint(0xF028)
                                )
                                // Fade animation for the text
                                opacity: volumeWidget.showVolumePercent ? 1.0 : 1.11
                                Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onWheel: (wheel) => {
                                if (!volumeWidget.audio) return
                                let step = wheel.angleDelta.y > 0 ? 0.1 : -0.1
                                volumeWidget.audio.volume = Math.max(0, Math.min(1, volumeWidget.audio.volume + step))
                                volumeWidget.audio.muted = false
                                autoCloseTimer.restart()
                                
                                volumeWidget.showVolumePercent = true
                                volumePercentTimer.restart()
                            }
                            onPositionChanged: {
                                if (pressed && volumeWidget.audio) {
                                    let pct = 1.0 - (mouseY / height)
                                    volumeWidget.audio.volume = Math.max(0, Math.min(1, pct))
                                    volumeWidget.audio.muted = false
                                    autoCloseTimer.restart()
                                    
                                    volumeWidget.showVolumePercent = true
                                    volumePercentTimer.restart()
                                }
                            }
                            onReleased: {
                                volumePercentTimer.restart()
                            }
                        }
                    }

                    // ---- Mic Slider ----
                    Item {
                        width: 28
                        height: 130

                        Rectangle {
                            anchors.fill: parent
                            radius: 14
                            color: Theme.surface_variant
                        }

                        Rectangle {
                            id: bar
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 28 + (((parent.height - 27) * (volumeWidget.micVolume / 100)) - 3)
                            radius: 14
                            color: Theme.primary
                        }
                                      
                        RectangularShadow {
                            anchors.fill: micknob
                             offset.x: 0
                             offset.y: 0
                             radius: soundknob.radius
                             blur: 30
                             spread:-9
                             color: Qt.darker(0.5)
                        }

                        Rectangle {
                            id: micknob
                            width: 28
                            height: 28
                            radius: 14
                            color: Theme.fixedwhite
                            border.color: "#00000044"
                            border.width: 1
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 128 + (bar.height) * (-1)

                            Text {
                                anchors.centerIn: parent
                                font.family: "Symbols Nerd Font"
                                font.pointSize: 10
                                font.bold: true
                                color: Theme.textonprimary
                                text: volumeWidget.showMicPercent ? volumeWidget.micVolume : (
                                    volumeWidget.micMuted ? String.fromCodePoint(0xF131) :
                                    String.fromCodePoint(0xF130)
                                )
                                // Fade animation for the text
                                opacity: volumeWidget.showMicPercent ? 1.11 : 1.0
                                Behavior on opacity { NumberAnimation { duration: 250 } }
                                scale: volumeWidget.showMicPercent ? 1.0: 1.11
                                Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }

                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onWheel: (wheel) => {
                                if (!volumeWidget.micAudio) return
                                let step = wheel.angleDelta.y > 0 ? 0.1 : -0.1
                                volumeWidget.micAudio.volume = Math.max(0, Math.min(1, volumeWidget.micAudio.volume + step))
                                volumeWidget.micAudio.muted = false
                                autoCloseTimer.restart()
                                
                                volumeWidget.showMicPercent = true
                                micPercentTimer.restart()
                            }
                            onPositionChanged: {
                                if (pressed && volumeWidget.micAudio) {
                                    let pct = 1.0 - (mouseY / height)
                                    volumeWidget.micAudio.volume = Math.max(0, Math.min(1, pct))
                                    volumeWidget.micAudio.muted = false
                                    autoCloseTimer.restart()
                                    
                                    volumeWidget.showMicPercent = true
                                    micPercentTimer.restart()
                                }
                            }
                            onReleased: {
                                micPercentTimer.restart()
                            }
                        }
                    }
                }
            }
        }
    
        Item {
            width: parent.width
            height: 330
            anchors.verticalCenter: parent.verticalCenter
            HoverHandler {
                onHoveredChanged: {
                    if (hovered) {
                        volumeWidget.isOpen = true
                        autoCloseTimer.stop()
                    } else {hoverCloseTimer.start()}
                }
            }
        }

 }
}