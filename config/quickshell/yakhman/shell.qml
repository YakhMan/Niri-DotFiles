import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import Quickshell.Networking
import"."
import"widgets"

ShellRoot{


PanelWindow {
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 30 
    color: "transparent"
    exclusiveZone: 38
    
}

IpcHandler {
    target: "launcher"
    function toggle() {
        
        toggleLauncher()
    }
}

function toggleLauncher() {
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


    IpcHandler {
        target: "notifPanel"
        
        function toggle(): void {
            myNotifPanel.togglePanel()
        }
    }

// Widgets :
Launcher { id:appLauncherWidget }
Cpu{}
Memory{}
Workspaces{}
Clock{}
Network{}
Volume{}
Poweroptions{}
Taskbar{}  
Notification { id: myNotifPanel }

}