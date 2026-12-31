import QtQuick
import QtQuick.Controls

Button {
  id: button
  property bool selected: false
  font.family: Theme.font
  font.pixelSize: 13
  padding: 10
  opacity: enabled ? 1 : 0.5
  contentItem: Text {
    text: button.text
    font: button.font
    color: button.selected ? Theme.surface : Theme.text
    elide: Text.ElideRight
    horizontalAlignment: Text.AlignHCenter
  }
  background: Rectangle {
    radius: Theme.radius
    color: button.selected ? Theme.accent : button.hovered || button.down ? Theme.selected : Theme.hover
    border.color: button.visualFocus ? Theme.accent : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.quick } }
  }
}
