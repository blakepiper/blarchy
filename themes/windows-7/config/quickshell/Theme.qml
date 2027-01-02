pragma Singleton
import QtQuick

QtObject {
  readonly property color text: "#f5fbff"
  readonly property color surface: "#0b1d37"
  // Match Ghostty's background without fading text or controls.
  readonly property real windowOpacity: 0.36
  readonly property color windowGlass: Qt.rgba(surface.r, surface.g, surface.b, windowOpacity)
  readonly property color raised: "#204a76"
  readonly property color accent: "#63b5f5"
  readonly property color muted: "#a9c9e8"
  readonly property color selected: "#3863b5f5"
  readonly property color hover: "#1563b5f5"
  readonly property color border: "#4063b5f5"
  readonly property color glass: "#b30b1d37"
  readonly property string symbols: "Symbols Nerd Font Mono"
  readonly property color secondary: "#e7f3ff"
  readonly property color line: "#1863b5f5"
  readonly property color field: "#204a76"
  readonly property color card: "#15365b"
  readonly property string font: "Adwaita Sans"
  readonly property color navigation: "#204a76"
  readonly property color warning: "#ff6b68"
  readonly property color buttonInk: "#0b1d37"
  readonly property color buttonHover: "#32628e"
  readonly property color selectedHover: "#75d7bb"
  readonly property color launcherSelection: "#3563b5f5"
  readonly property color launcherBorder: "#6063b5f5"
  readonly property int launcherFrame: 1
  readonly property color launcherLine: "#3563b5f5"
  readonly property color placeholder: "#cce7f3ff"
  readonly property color caption: "#f5fbff"
  readonly property int small: 13
  readonly property int gap: 6
  readonly property int radius: 8
  readonly property int panelRadius: 15
  readonly property int quick: 110
  readonly property int motion: 240
  readonly property int slow: 300
}
