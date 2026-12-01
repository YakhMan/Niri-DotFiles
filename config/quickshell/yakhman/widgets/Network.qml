import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Networking
import qs

Item {
    id: networkWidget

    property bool isOpen: false
    property bool panelVisible: false

    property string connectionName: ""
    property string connectionType: ""
    property bool isConnected: false
    property string internetStatus: "full" 

    property var wifiNetworks: []
    
    property bool showPasswordUI: false
    property string selectedNetwork: ""
    property string passwordInput: ""
    property string errorMessage: ""

    
    Process {
        id: nmcliProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show", "--active"]
        stdout: StdioCollector {
            onStreamFinished: {
                var text = this.text.trim()
                if (text === "") {
                    networkWidget.isConnected = false
                    networkWidget.connectionName = "No Connection"
                    networkWidget.connectionType = ""
                    return
                }
                
                var lines = text.split("\n")
                var foundRealConnection = false
                
                for (var i = 0; i < lines.length; i++) {
                    
                    var lastColonIdx = lines[i].lastIndexOf(":")
                    if (lastColonIdx !== -1) {
                        var name = lines[i].substring(0, lastColonIdx)
                        var type = lines[i].substring(lastColonIdx + 1)
                        
                        if (type === "loopback") continue
                        
                        networkWidget.isConnected = true
                        networkWidget.connectionName = name
                        
                        if (type.includes("wireless")) networkWidget.connectionType = "wifi"
                        else if (type.includes("ethernet")) networkWidget.connectionType = "ethernet"
                        else networkWidget.connectionType = type
                        
                        foundRealConnection = true
                        break
                    }
                }
                if (!foundRealConnection) {
                    networkWidget.isConnected = false
                    networkWidget.connectionName = "No Connection"
                    networkWidget.connectionType = ""
                }
            }
        }
    }

    
    Process {
        id: connectivityProc
        command: ["nmcli", "networking", "connectivity"]
        stdout: StdioCollector {
            onStreamFinished: {
                var status = this.text.trim()
                if (status !== "") {
                    networkWidget.internetStatus = status
                }
            }
        }
    }

    
    Process {
        id: wifiScanProc
        command: ["nmcli", "-t", "-f", "SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                var text = this.text.trim()
                var networks = []
                if (text === "") {
                    networkWidget.wifiNetworks = []
                    return
                }
                
                var lines = text.split("\n")
                var seen = {}
                for (var i = 0; i < lines.length; i++) {
                    
                    var lastColon = lines[i].lastIndexOf(":")
                    if (lastColon !== -1) {
                        var security = lines[i].substring(lastColon + 1)
                        var rest = lines[i].substring(0, lastColon)
                        var secondLastColon = rest.lastIndexOf(":")
                        if (secondLastColon !== -1) {
                            var signal = parseInt(rest.substring(secondLastColon + 1)) || 0
                            var ssid = rest.substring(0, secondLastColon)
                            
                            if (!ssid || seen[ssid]) continue
                            seen[ssid] = true
                            
                            networks.push({
                                name: ssid,
                                strength: signal,
                                isSecure: security !== "" && security !== "--"
                            })
                        }
                    }
                }
                networks.sort(function(a, b) { return b.strength - a.strength })
                networkWidget.wifiNetworks = networks
            }
        }
    }

    
    Process {
        id: connectProc
        running: false
        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.includes("Error")) {
                    networkWidget.errorMessage = "Authentication failed. Try again."
                }
            }
        }
        onRunningChanged: {
            if (!running) {
                nmcliProc.running = true
                connectivityProc.running = true
                if (networkWidget.errorMessage === "") {
                    networkWidget.isOpen = false
                    networkFadeAnimation.start()
                    networkHideTimer.restart()
                }
            }
        }
    }

    
    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            nmcliProc.running = true
            connectivityProc.running = true
        }
    }

    
    PanelWindow {
        id: networkPanel
        anchors.top: true
        anchors.right: true
        margins.top: 4
        margins.right: 96
        implicitWidth: 46
        implicitHeight: 30
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        Rectangle {
            anchors.centerIn: parent
            width: 30
            height: 30
            radius: 8
            color: networkBtnMouseArea.containsMouse ? Theme.primary : Theme.surface
            Text {
                anchors.centerIn: parent
                font.family: "Symbols Nerd Font"
                font.pointSize: 14
                font.bold: false
                color: networkBtnMouseArea.containsMouse ? Theme.textonprimary : Theme.primary
                text: {
                    if (!networkWidget.isConnected) return String.fromCodePoint(0xf0a8e) 
                    if (networkWidget.internetStatus === "limited") return String.fromCodePoint(0xf16b5) 
                    if (networkWidget.connectionType === "wifi") return String.fromCodePoint(0xF1EB) 
                    if (networkWidget.connectionType === "ethernet") return String.fromCodePoint(0xF0E8) 
                    return String.fromCodePoint(0xF0AC) 
                }
            }
            MouseArea {
                id: networkBtnMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (networkWidget.isOpen) {
                        networkWidget.isOpen = false
                        networkFadeAnimation.start()
                        networkHideTimer.restart()
                    } else {
                        networkWidget.isOpen = true
                        networkWidget.panelVisible = true
                        networkWidget.showPasswordUI = false
                        networkWidget.errorMessage = ""
                        networkCloseTimer.stop()
                        wifiScanProc.running = true
                    }
                }
            }
        }

        
        PopupWindow {
            id: networkPopup
            anchor.window: networkPanel
            anchor.rect.x: networkPanel.width - networkPopup.width
            anchor.rect.y: networkPanel.height + 4
            visible: networkWidget.panelVisible
            color: "transparent"
            width: 260
            
            height: {
                if (networkWidget.showPasswordUI) return 230
                var count = networkWidget.wifiNetworks.length
                if (count === 0) return 110
                return Math.min(350, 110 + (count * 30))
            }
            Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutQuad } }

            HoverHandler {
                onHoveredChanged: {
                    if (hovered) networkCloseTimer.stop()
                    else networkCloseTimer.restart()
                }
            }

            Item {
                id: networkPopupContent
                anchors.fill: parent
                opacity: 0.0
                states: State {
                    name: "visible"
                    when: networkWidget.isOpen
                    PropertyChanges { target: networkPopupContent; opacity: 1.0 }
                }
                transitions: Transition {
                    NumberAnimation { property: "opacity"; duration: 500; easing.type: Easing.OutQuad }
                }
                NumberAnimation on opacity {
                    id: networkFadeAnimation
                    running: false
                    to: 0.0
                    duration: 500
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

                        
                        Row {
                            spacing: 10
                            Text {
                                font.family: "Symbols Nerd Font"
                                font.pointSize: 18
                                color: Theme.primary
                                text: {
                                    if (!networkWidget.isConnected) return String.fromCodePoint(0xf0a8e)
                                    if (networkWidget.internetStatus === "limited") return String.fromCodePoint(0xf16b5)
                                    if (networkWidget.connectionType === "wifi") return String.fromCodePoint(0xF1EB)
                                    if (networkWidget.connectionType === "ethernet") return String.fromCodePoint(0xF0E8)
                                    return String.fromCodePoint(0xF0AC)
                                }
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Column {
                                spacing: 2
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    font.pixelSize: 13
                                    font.bold: true
                                    color: Theme.fixedwhite
                                    text: networkWidget.connectionName || "No Connection"
                                }
                                Text {
                                    font.pixelSize: 11
                                    color: networkWidget.internetStatus === "limited" ? Theme.error : Theme.primary
                                    text: {
                                        if (!networkWidget.isConnected) return "Disconnected"
                                        if (networkWidget.internetStatus === "limited") return "No Internet Access"
                                        if (networkWidget.internetStatus === "portal") return "Login Required"
                                        return "Connected"
                                    }
                                }
                            }
                        }

                        Rectangle { width: parent.width; height: 1; color: Theme.border }

                        
                        Column {
                            visible: networkWidget.showPasswordUI
                            width: parent.width
                            spacing: 12
                            
                            Text {
                                text: "Connect to: " + networkWidget.selectedNetwork
                                font.pixelSize: 12
                                font.bold: true
                                color: Theme.primary
                            }

                            Rectangle {
                                width: parent.width
                                height: 36
                                radius: 8
                                color: Theme.secondarysurface
                                border.color: passwordField.activeFocus ? Theme.primary : "transparent"
                                border.width: 1

                                TextInput {
                                    id: passwordField
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.fixedwhite
                                    font.pixelSize: 12
                                    echoMode: TextInput.Password
                                    focus: networkWidget.showPasswordUI
                                    
                                    onTextChanged: networkWidget.passwordInput = text
                                    onAccepted: {
                                        if (text !== "") {
                                            networkWidget.errorMessage = ""
                                            connectProc.command = ["nmcli", "device", "wifi", "connect", networkWidget.selectedNetwork, "password", text]
                                            connectProc.running = true
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: networkWidget.errorMessage !== ""
                                text: networkWidget.errorMessage
                                color: Theme.error
                                font.pixelSize: 11
                            }

                            Row {
                                spacing: 8
                                width: parent.width
                                
                                Rectangle {
                                    width: (parent.width - 8) / 2
                                    height: 30
                                    radius: 6
                                    color: cancelBtnArea.containsMouse ? "#555555" : "transparent"
                                    border.color: "#555555"
                                    border.width: 1
                                    Text { anchors.centerIn: parent; text: "Cancel"; color: Theme.fixedwhite; font.pixelSize: 11 }
                                    MouseArea {
                                        id: cancelBtnArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: networkWidget.showPasswordUI = false
                                    }
                                }

                                Rectangle {
                                    width: (parent.width - 8) / 2
                                    height: 30
                                    radius: 6
                                    color: connectBtnArea.containsMouse ? Theme.primary : Theme.primary
                                    Text { anchors.centerIn: parent; text: "Connect"; color: Theme.textonprimary; font.pixelSize: 11; font.bold: true }
                                    MouseArea {
                                        id: connectBtnArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (passwordField.text !== "") {
                                                networkWidget.errorMessage = ""
                                                connectProc.command = ["nmcli", "device", "wifi", "connect", networkWidget.selectedNetwork, "password", passwordField.text]
                                                connectProc.running = true
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        
                        Column {
                            visible: !networkWidget.showPasswordUI
                            width: parent.width
                            spacing: 4

                            Text {
                                text: networkWidget.wifiNetworks.length === 0 ? "No Wi-Fi Networks Found" : "Available Networks"
                                font.pixelSize: 11
                                font.bold: true
                                color: Theme.primary
                            }

                            ListView {
                                width: parent.width
                                height: parent.height - 20
                                model: networkWidget.wifiNetworks
                                clip: true
                                spacing: 2

                                delegate: Rectangle {
                                    required property var modelData
                                    width: ListView.view.width
                                    height: 30
                                    radius: 6
                                    color: wifiItemMouseArea.containsMouse ? Theme.primary : "transparent"

                                    Row {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 8

                                        Text {
                                            font.family: "Symbols Nerd Font"
                                            font.pixelSize: 12
                                            color: wifiItemMouseArea.containsMouse ? Theme.textonprimary : Theme.primary
                                            text: String.fromCodePoint(0xF1EB)
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        Text {
                                            text: modelData.name
                                            font.pixelSize: 12
                                            color: wifiItemMouseArea.containsMouse ? Theme.textonprimary : Theme.fixedwhite
                                            anchors.verticalCenter: parent.verticalCenter
                                            elide: Text.ElideRight
                                            width: parent.width - 60
                                        }
                                        Text {
                                            text: modelData.strength + "%"
                                            font.pixelSize: 10
                                            color: wifiItemMouseArea.containsMouse ? Theme.textonprimary : Theme.primary
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    MouseArea {
                                        id: wifiItemMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (modelData.isSecure) {
                                                networkWidget.selectedNetwork = modelData.name
                                                networkWidget.showPasswordUI = true
                                                networkWidget.errorMessage = ""
                                                passwordField.text = ""
                                                passwordField.forceActiveFocus()
                                            } else {
                                                connectProc.command = ["nmcli", "device", "wifi", "connect", modelData.name]
                                                connectProc.running = true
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

    
    Timer {
        id: networkCloseTimer
        interval: 2000
        running: false; repeat: false
        onTriggered: {
            networkWidget.isOpen = false
            networkFadeAnimation.start()
            networkHideTimer.restart()
        }
    }

    Timer {
        id: networkHideTimer
        interval: 500
        running: false; repeat: false
        onTriggered: {
            if (!networkWidget.isOpen) {
                networkWidget.panelVisible = false
            }
        }
    }
}