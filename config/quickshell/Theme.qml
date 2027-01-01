pragma Singleton
import QtQuick

QtObject {
  readonly property color text: "#ffffff"
  readonly property color surface: "#171717"
  // Match Ghostty's background without fading text or controls.
  readonly property real windowOpacity: 0.36
  readonly property color windowGlass: Qt.rgba(surface.r, surface.g, surface.b, windowOpacity)
  readonly property color raised: "#202023"
  readonly property color accent: "#c0caf5"
  readonly property color muted: "#77819d"
  readonly property color selected: "#38ffffff"
  readonly property color hover: "#15ffffff"
  readonly property color border: "#40ffffff"
  readonly property color glass: "#18141414"
  readonly property string symbols: "Symbols Nerd Font Mono"
  readonly property color secondary: "#afb4c2"
  readonly property color line: "#18ffffff"
  readonly property color field: "#34363e"
  readonly property color card: "#24252b"
  readonly property string font: "JetBrainsMono Nerd Font"
  readonly property color navigation: "#353c51"
  readonly property color warning: "#ffbcab"
  readonly property color buttonInk: "#171b2c"
  readonly property color buttonHover: "#454854"
  readonly property color selectedHover: "#dbe1ff"
  readonly property color launcherSelection: "#35dbe6ff"
  readonly property color launcherBorder: "#60ffffff"
  readonly property int launcherFrame: 1
  readonly property color launcherLine: "#35ffffff"
  readonly property color placeholder: "#ccffffff"
  readonly property color caption: "#ffffff"
  readonly property int small: 12
  readonly property int gap: 6
  readonly property int radius: 6
  readonly property int panelRadius: 15
  readonly property int quick: 110
  readonly property int motion: 240
  readonly property int slow: 300
}
