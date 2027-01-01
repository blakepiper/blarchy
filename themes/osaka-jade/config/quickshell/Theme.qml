pragma Singleton
import QtQuick

QtObject {
  readonly property color text: "#f6f5dd"
  readonly property color surface: "#111c18"
  // Match Ghostty's background without fading text or controls.
  readonly property real windowOpacity: 0.92
  readonly property color windowGlass: Qt.rgba(surface.r, surface.g, surface.b, windowOpacity)
  readonly property color raised: "#11221c"
  readonly property color accent: "#71cead"
  readonly property color muted: "#89aa98"
  readonly property color selected: "#38f6f5dd"
  readonly property color hover: "#15f6f5dd"
  readonly property color border: "#40f6f5dd"
  readonly property color glass: "#eb11221c"
  readonly property string symbols: "Symbols Nerd Font Mono"
  readonly property color secondary: "#c1c497"
  readonly property color line: "#18f6f5dd"
  readonly property color field: "#364538"
  readonly property color card: "#23372b"
  readonly property string font: "JetBrainsMono Nerd Font"
  readonly property color navigation: "#214237"
  readonly property color warning: "#db9f9c"
  readonly property color buttonInk: "#111c18"
  readonly property color buttonHover: "#456550"
  readonly property color selectedHover: "#9eebb3"
  readonly property color launcherSelection: "#3571cead"
  readonly property color launcherBorder: "#60f6f5dd"
  readonly property int launcherFrame: 1
  readonly property color launcherLine: "#35f6f5dd"
  readonly property color placeholder: "#ccf6f5dd"
  readonly property color caption: "#f6f5dd"
  readonly property int small: 12
  readonly property int gap: 6
  readonly property int radius: 6
  readonly property int panelRadius: 15
  readonly property int quick: 110
  readonly property int motion: 240
  readonly property int slow: 300
}
