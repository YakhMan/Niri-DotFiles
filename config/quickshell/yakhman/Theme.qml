// Theme.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    property color primary: "#96d3f8"
    property color surface_variant: "#636363"
    property color surface: "#cc111111"
    property color textonprimary: "#030303"
    property color textonerror: "#030303"
    property color textonsurface: "#1a1b26"
    property color border: "#333333"
    property color fixedwhite: '#f4f3f3' 
    property color error: "#f38ba8" 

    property FileView colorsFile: FileView {
        path: Quickshell.env("HOME") + "/.cache/matugen/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text())
                
                
                if (data.primary) root.primary = data.primary
                if (data.on_primary) root.textonprimary = data.on_primary
                if (data.surface) root.surface = data.surface
                if (data.on_surface) root.textonsurface = data.on_surface
                if (data.surface_variant) root.surface_variant = data.surface_variant
                if (data.error) root.error = data.error
                if (data.on_error) root.textonerror = data.textonprimary
                if (data.outline_variant) root.border = data.outline_variant
                
            } catch (e) {
                console.log("Theme: Failed to parse Matugen colors.json", e)
            }
        }
    }
}