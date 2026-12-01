import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs


Item {
    id:root
    property bool isOpen: false
    property bool panelVisible: false

    


    PanelWindow {
        id: appLauncherPanel
        anchors.top: true
        anchors.left: true
        margins.left: 4
        margins.top: 4
        implicitWidth: 46
        implicitHeight: 30
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        focusable: true

        Rectangle {
            id: appLauncherButton
            width: 30
            height: 30
            radius: 8
            anchors.centerIn: parent
            color: appButtonMouseArea.containsMouse ? Theme.primary : Theme.surface

            Text {
                anchors.centerIn: parent
                font.family: "Symbols Nerd Font"
                text: String.fromCodePoint(0xF40E)
                font.pixelSize: 16
                color: appButtonMouseArea.containsMouse ? Theme.textonprimary: Theme.primary
            }

            MouseArea {
                id: appButtonMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (appLauncherWidget.isOpen) {
                        appLauncherWidget.isOpen = false
                        appFadeAnimation.start()
                        appSlideAnimation.start()
                        appHideTimer.restart()
                    } else {
                        appLauncherWidget.isOpen = true
                        appLauncherWidget.panelVisible = true
                        appSearchField.text = ""
                        appList.currentIndex = 0
                        appSearchField.forceActiveFocus()
                    }
                }
            }
        }

        PopupWindow {
            id: appLauncherPopup
            anchor.window: appLauncherPanel
            anchor.rect.x: 0
            anchor.rect.y: appLauncherPanel.height + 4

            visible: appLauncherWidget.panelVisible
            grabFocus: true
            color: "transparent"
            width: 340
            height: 400

            Item {
                id: appPopupContent
                anchors.fill: parent
                opacity: 0.0
                property real slideX: -340
                transform: Translate { x: appPopupContent.slideX }

                states: State {
                    name: "visible"
                    when: appLauncherWidget.isOpen
                    PropertyChanges { target: appPopupContent; opacity: 1.0; slideX: 0 }
                }

                transitions: Transition {
                    NumberAnimation { property: "opacity"; duration: 400; easing.type: Easing.OutExpo }
                    NumberAnimation { property: "slideX"; duration: 400; easing.type: Easing.OutExpo }
                }

                NumberAnimation on opacity {
                    id: appFadeAnimation
                    running: false
                    to: 1.0
                    duration: 400
                    easing.type: Easing.InOutQuad
                }

                NumberAnimation on slideX {
                    id: appSlideAnimation
                    running: false
                    to: -340
                    duration: 300
                    easing.type: Easing.InOutQuad
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.surface
                    radius: 12
                    border.color: Theme.border
                    border.width: 1

                    Column {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        Rectangle {
                            width: parent.width
                            height: 36
                            radius: 8
                            color: Theme.surface
                            border.color: appSearchField.activeFocus ? Theme.primary : "transparent"
                            border.width: 1

                            TextInput {
                                id: appSearchField
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.primary
                                font.pointSize: 10
                                font.bold: true
                                selectByMouse: true
                                focus: true

                                cursorDelegate: Rectangle {
                                    width: 1
                                    color: Theme.primary
                                    visible: appSearchField.cursorVisible
                                }

                                Keys.onPressed: (event) => {
                                    if (event.key === Qt.Key_Down) {
                                        if (appList.currentIndex < appList.count - 1)
                                            appList.currentIndex++
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Up) {
                                        if (appList.currentIndex > 0)
                                            appList.currentIndex--
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Escape) {
                                        appLauncherWidget.isOpen = false
                                        appFadeAnimation.start()
                                        appSlideAnimation.start()
                                        appHideTimer.restart()
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        var app = appList.model.values[appList.currentIndex]
                                        if (app) {
                                            app.execute()
                                            appLauncherWidget.isOpen = false
                                            appFadeAnimation.start()
                                            appSlideAnimation.start()
                                            appHideTimer.restart()
                                        }
                                        event.accepted = true
                                    }
                                }
                            }
                        }

                             ListView {
                            id: appList
                            width: parent.width
                            height: parent.height - 44
                            clip: true
                            spacing: 4
                            currentIndex: 0
                            maximumFlickVelocity: 5000
                            flickDeceleration: 400 

                            model: ScriptModel {
                                values: {
                                    var all = DesktopEntries.applications.values
                                    var q = appSearchField.text.toLowerCase()
                                    return q === "" ? all : all.filter(function(a) {
                                        return a.name.toLowerCase().includes(q)
                                    })
                                }
                                objectProp: "id"
                            }

                            Keys.onPressed: (event) => {
                                if (event.key === Qt.Key_Down) {
                                    if (appList.currentIndex < appList.count - 1)
                                        appList.currentIndex++
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Up) {
                                    if (appList.currentIndex > 0)
                                        appList.currentIndex--
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Escape) {
                                    appLauncherWidget.isOpen = false
                                    appFadeAnimation.start()
                                    appSlideAnimation.start()
                                    appHideTimer.restart()
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    var app = appList.model.values[appList.currentIndex]
                                    if (app) {
                                        app.execute()
                                        appLauncherWidget.isOpen = false
                                        appFadeAnimation.start()
                                        appSlideAnimation.start()
                                        appHideTimer.restart()
                                    }
                                    event.accepted = true
                                }
                            }

                             delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: ListView.view.width
                                height: 40
                                radius: 8

                                // Background color
                                color: index === appList.currentIndex ? Theme.surface_variant : "transparent"

                                Behavior on color {
                                    ColorAnimation { duration: 150; easing.type: Easing.OutQuad }
                                }

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 10

                                    Item {
                                        width: 20
                                        height: 20
                                        anchors.verticalCenter: parent.verticalCenter

                                        IconImage {
                                            id: appIcon
                                            anchors.fill: parent
                                            source: Quickshell.iconPath(modelData.icon)
                                            visible: source !== "" && status === Image.Ready
                                        }

                                        // Fallback icon text (hidden if icon loads)
                                        Text {
                                            anchors.centerIn: parent
                                            visible: !appIcon.visible
                                            font.family: "Symbols Nerd Font"
                                            text: String.fromCodePoint(0xF02D)
                                            font.pixelSize: 16
                                            color: index === appList.currentIndex ? Theme.textonprimary: Theme.primary
                                        }
                                    }

                                    // App Name
                                    Text {
                                        text: modelData.name
                                        font.bold: true
                                        font.pointSize: 10
                                        color: index === appList.currentIndex ? Theme.textonsurface : Theme.primary
                                        anchors.verticalCenter: parent.verticalCenter
                                        elide: Text.ElideRight
                                        width: parent.width - 30
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: appList.currentIndex = index
                                    onClicked: {
                                        modelData.execute()
                                        appLauncherWidget.isOpen = false
                                        appFadeAnimation.start()
                                        appSlideAnimation.start()
                                        appHideTimer.restart()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Timer {
        id: appHideTimer
        interval: 500
        running: false; repeat: false
        onTriggered: {
            if (!appLauncherWidget.isOpen)
                appLauncherWidget.panelVisible = false
        }
    }
}