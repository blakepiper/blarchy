import QtQuick
import QtQuick.Controls

TextField {
  color: Theme.text
  font.family: Theme.uiFont
  font.pixelSize: 15
  padding: 12
  placeholderTextColor: Theme.accent
  selectionColor: Theme.accent
  selectedTextColor: Theme.surface
  background: Rectangle {
    radius: 10
    color: Theme.card
    border.color: parent.activeFocus ? Theme.accent : Theme.line
  }
}
