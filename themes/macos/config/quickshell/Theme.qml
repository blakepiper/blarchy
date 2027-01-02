pragma Singleton
import QtQuick

QtObject {
  readonly property color text: "#ffffff"
  readonly property color surface: "#1c1c20"
  // Match Ghostty's background without fading text or controls.
  readonly property real windowOpacity: 0.36
  readonly property color windowGlass: Qt.rgba(surface.r, surface.g, surface.b, windowOpacity)
  readonly property color raised: "#29292f"
  readonly property color accent: "#64b5ff"
  readonly property color muted: "#a0a0a8"
  readonly property color selected: "#38ffffff"
  readonly property color hover: "#15ffffff"
  readonly property color border: "#40ffffff"
  readonly property color glass: "#801c1c20"
  readonly property string symbols: "Symbols Nerd Font Mono"
  readonly property color secondary: "#f2f2f7"
  readonly property color line: "#18ffffff"
  readonly property color field: "#3a3a40"
  readonly property color card: "#2c2c30"
  readonly property string font: "Adwaita Sans"
  readonly property color navigation: "#3a3a40"
  readonly property color warning: "#ff6961"
  readonly property color buttonInk: "#1c1c20"
  readonly property color buttonHover: "#56565c"
  readonly property color selectedHover: "#55d980"
  readonly property color launcherSelection: "#3564b5ff"
  readonly property color launcherBorder: "#60ffffff"
  readonly property int launcherFrame: 1
  readonly property color launcherLine: "#35ffffff"
  readonly property color placeholder: "#ccffffff"
  readonly property color caption: "#ffffff"
  readonly property int small: 13
  readonly property int gap: 6
  readonly property int radius: 8
  readonly property int panelRadius: 15
  readonly property int quick: 110
  readonly property int motion: 240
  readonly property int slow: 300
}
