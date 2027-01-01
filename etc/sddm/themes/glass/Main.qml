import QtQuick
import QtCore

Loader {
  id: greeter
  anchors.fill: parent
  Settings {
    id: selection
    location: "file:///var/lib/desktop-background/theme.ini"
    property string theme: "liquid-glass"
  }
  // Resolve a single identifier beneath the root-owned theme directory.
  source: selection.theme !== "liquid-glass" && /^[a-z][a-z0-9-]*$/.test(selection.theme)
          ? "variants/" + selection.theme + "/Main.qml" : "LiquidGlass.qml"
  onStatusChanged: if (status === Loader.Error && !source.toString().endsWith("/LiquidGlass.qml"))
    source = "LiquidGlass.qml"
  focus: true
}
