import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs

 Item {
    id: powerWidget
    
    property bool isOpen: false
    property bool panelVisible: false

    
    PanelWindow {
        id: powerPanel
        anchors.top: true
        anchors.right: true
        margins.top: 4
        margins.right: 4 
        implicitWidth: 46
        implicitHeight: 30
        color: "transparent"
        
        exclusionMode: ExclusionMode.Ignore

        Rectangle {
            anchors.centerIn: parent
            width: 30
            height: 30
            radius: 8
            color: powerBtnMouseArea.containsMouse ? Theme.primary : Theme.surface

            Text {
                anchors.centerIn: parent
                font.family: "Symbols Nerd Font"
                font.pixelSize: 16
                font.bold: true
                color: powerBtnMouseArea.containsMouse ? Theme.textonprimary : Theme.primary
                text: String.fromCodePoint(0xF011)
            }

            MouseArea {
                id: powerBtnMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                
                onClicked: {
                    if (powerWidget.isOpen) {
                        powerWidget.isOpen = false
                        powerFadeAnimation.start()
                        powerSlideAnimation.start()
                        powerHideTimer.restart()
                    } else {
                        powerWidget.isOpen = true
                        powerWidget.panelVisible = true
                        powerCloseTimer.stop()
                    }
                }
                
                onEntered: {
                    powerCloseTimer.stop()
                    powerGraceTimer.stop()
                }
                
                onExited: {
                    if (powerWidget.isOpen) {
                        
                        powerGraceTimer.restart()
                    }
                }
            }
        }

        
        PopupWindow {
            id: powerPopup
            anchor.window: powerPanel
            anchor.rect.x: powerPanel.width - powerPopup.width
            anchor.rect.y: powerPanel.height + 4
            
            visible: powerWidget.panelVisible 
            color: "transparent"
            width: 180
            height: 200

            HoverHandler {
                onHoveredChanged: {
                    if (hovered) {
                        
                        powerGraceTimer.stop()
                        powerCloseTimer.stop()
                    } else {
                        if (powerWidget.isOpen && !powerBtnMouseArea.containsMouse) {
                            powerCloseTimer.restart()
                        }
                    }
                }
            }

            Item {
                id: powerPopupContent
                anchors.fill: parent
                
                opacity: 0.0
                property real slideY: -200
                transform: Translate { y: powerPopupContent.slideY }
                
                states: State {
                    name: "visible"
                    when: powerWidget.isOpen
                    PropertyChanges { target: powerPopupContent; opacity: 1.0; slideY: 0 }
                }
                
                transitions: Transition {
                    NumberAnimation { property: "opacity"; duration: 400; easing.type: Easing.OutExpo }
                    NumberAnimation { property: "slideY"; duration: 400; easing.type: Easing.OutExpo }
                }

                NumberAnimation on opacity {
                    id: powerFadeAnimation
                    running: false
                    to: 0.0
                    duration: 500
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation on slideY {
                    id: powerSlideAnimation
                    running: false
                    to: -200
                    duration: 500
                    easing.type: Easing.InOutQuad
                }

                Column {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    component PowerButton: Rectangle {
                        id: btn
                        anchors.right: parent.right
                        
                        width: btnMouseArea.containsMouse ? 160 : 50
                        Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutQuad } }
                        
                        height: 40
                        radius: 12 
                        color: btnMouseArea.containsMouse ? (btn.isDanger ? Theme.error : Theme.primary) : Theme.surface
                        border.color: btnMouseArea.containsMouse ? "transparent" : Theme.border
                        border.width: 1
                        clip: true

                        property string icon: ""
                        property string label: ""
                        property bool isDanger: false
                        signal clicked()

                        Row {
                            anchors.right: parent.right
                            anchors.rightMargin: 15
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            layoutDirection: Qt.RightToLeft 

                            Text {
                                text: btn.icon
                                font.family: "Symbols Nerd Font"
                                font.pixelSize: 16
                                font.bold: true
                                color: btnMouseArea.containsMouse ? Theme.textonprimary: (btn.isDanger ? Theme.error : Theme.primary)
                            }
                            
                            Text {
                                text: btn.label
                                font.family: "Symbols Nerd Font"
                                font.pixelSize: 12
                                font.bold: true
                                color: btnMouseArea.containsMouse ? Theme.textonprimary : (btn.isDanger ? Theme.error : Theme.primary)
                                opacity: btnMouseArea.containsMouse ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 200 } }
                            }
                        }

                        MouseArea {
                            id: btnMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: btn.clicked()
                        }
                    }

                    PowerButton {
                        icon: String.fromCodePoint(0xF08B)
                        label: "Log Out"
                        onClicked: Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"])
                    }

                    PowerButton {
                        icon: String.fromCodePoint(0xF186)
                        label: "Suspend"
                        onClicked: Quickshell.execDetached(["systemctl", "suspend"])
                    }

                    PowerButton {
                        icon: String.fromCodePoint(0xF021)
                        label: "Restart"
                        onClicked: Quickshell.execDetached(["systemctl", "reboot"])
                    }

                    PowerButton {
                        icon: String.fromCodePoint(0xF011)
                        label: "Shut Down"
                        isDanger: true
                        onClicked: Quickshell.execDetached(["systemctl", "poweroff"])
                    }
                }
            }
        }
    }

    
    Timer {
        id: powerGraceTimer
        interval: 100
        running: false; repeat: false
        onTriggered: powerCloseTimer.restart()
    }

    
    Timer {
        id: powerCloseTimer
        interval: 1000
        running: false; repeat: false
        onRunningChanged: {
            if (running) { 
                powerFadeDelayTimer.restart() 
            }
        }
        onTriggered: {
            powerWidget.isOpen = false
            powerFadeAnimation.start()
            powerSlideAnimation.start()
            powerHideTimer.restart()
        }
    }

    
    Timer {
        id: powerFadeDelayTimer
        interval: 500
        running: false; repeat: false
        onTriggered: powerFadeAnimation.start(), powerSlideAnimation.start()
    }

    
    Timer {
        id: powerHideTimer
        interval: 500
        running: false; repeat: false
        onTriggered: {
            if (!powerWidget.isOpen) {
                powerWidget.panelVisible = false
            }
        }
    }
}