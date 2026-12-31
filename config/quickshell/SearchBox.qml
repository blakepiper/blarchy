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
    radius: Theme.radius
    color: Theme.raised
    border.color: parent.activeFocus ? Theme.accent : Theme.border
  }
}
