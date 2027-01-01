pragma Singleton
import QtQuick

QtObject {
  readonly property color text: "#22241e"
  readonly property color surface: "#f0eee6"
  // Match Ghostty's background without fading text or controls.
  readonly property real windowOpacity: 0.96
  readonly property color windowGlass: Qt.rgba(surface.r, surface.g, surface.b, windowOpacity)
  readonly property color raised: "#e2e1d4"
  readonly property color accent: "#4d5136"
  readonly property color muted: "#64654d"
  readonly property color selected: "#cdcdb2"
  readonly property color hover: "#dcdcc6"
  readonly property color border: "#696b50"
  readonly property color glass: "#595c44"
  readonly property string symbols: "Symbols Nerd Font Mono"
  readonly property color secondary: "#50533d"
  readonly property color line: "#a7a98e"
  readonly property color field: "#e4e2d6"
  readonly property color card: "#e9e7dd"
  readonly property string font: "Nimbus Mono PS"
  readonly property color navigation: "#d0d0b6"
  readonly property color warning: "#8f3626"
  readonly property color buttonInk: "#f9f6e8"
  readonly property color buttonHover: "#d4d3b9"
  readonly property color selectedHover: "#343621"
  readonly property color launcherSelection: "#ceceb4"
  readonly property color launcherBorder: "#595c44"
  readonly property int launcherFrame: 7
  readonly property color launcherLine: "#777958"
  readonly property color placeholder: "#66694f"
  readonly property color caption: "#f6f3e5"
  readonly property int small: 14
  readonly property int gap: 6
  readonly property int radius: 0
  readonly property int panelRadius: 0
  readonly property int quick: 110
  readonly property int motion: 240
  readonly property int slow: 300
}
