import QtQuick
import QtQuick.Controls

TextField {
  color: Theme.text
  font.family: Theme.font
  font.pixelSize: 15
  padding: 12
  placeholderTextColor: Theme.accent
  selectionColor: Theme.accent
  selectedTextColor: Theme.surface
  background: Rectangle {
    radius: Math.min(10, Theme.panelRadius)
    color: Theme.card
    border.color: parent.activeFocus ? Theme.accent : Theme.line
  }
}
