pragma Singleton
import QtQuick

QtObject {
  readonly property color text: "#eceff4"
  readonly property color surface: "#2e3440"
  // Match Ghostty's background without fading text or controls.
  readonly property real windowOpacity: 0.92
  readonly property color windowGlass: Qt.rgba(surface.r, surface.g, surface.b, windowOpacity)
  readonly property color raised: "#2e3440"
  readonly property color accent: "#81a1c1"
  readonly property color muted: "#91a1b9"
  readonly property color selected: "#38eceff4"
  readonly property color hover: "#15eceff4"
  readonly property color border: "#40eceff4"
  readonly property color glass: "#eb2e3440"
  readonly property string symbols: "Symbols Nerd Font Mono"
  readonly property color secondary: "#d8dee9"
  readonly property color line: "#18eceff4"
  readonly property color field: "#434c5e"
  readonly property color card: "#3b4252"
  readonly property string font: "JetBrainsMono Nerd Font"
  readonly property color navigation: "#434c5e"
  readonly property color warning: "#bf616a"
  readonly property color buttonInk: "#2e3440"
  readonly property color buttonHover: "#4c566a"
  readonly property color selectedHover: "#a3be8c"
  readonly property color launcherSelection: "#3581a1c1"
  readonly property color launcherBorder: "#60eceff4"
  readonly property int launcherFrame: 1
  readonly property color launcherLine: "#35eceff4"
  readonly property color placeholder: "#cceceff4"
  readonly property color caption: "#eceff4"
  readonly property int small: 12
  readonly property int gap: 6
  readonly property int radius: 6
  readonly property int panelRadius: 15
  readonly property int quick: 110
  readonly property int motion: 240
  readonly property int slow: 300
}
