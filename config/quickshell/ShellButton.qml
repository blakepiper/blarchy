import QtQuick
import QtQuick.Controls.Basic

Button {
  id: button
  property bool selected: false
  property bool quiet: false
  font.family: Theme.uiFont
  font.pixelSize: 14
  font.weight: Font.Medium
  horizontalPadding: 15
  verticalPadding: 8
  hoverEnabled: true
  opacity: enabled ? 1 : 0.45
  contentItem: Text {
    text: button.text
    textFormat: Text.PlainText
    font: button.font
    color: button.selected ? "#171b2c" : button.quiet ? Theme.accent : Theme.text
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
  }
  background: Rectangle {
    implicitHeight: 36
    radius: 9
    color: button.selected ? (button.hovered ? "#dbe1ff" : Theme.accent)
      : button.down ? Theme.selected : button.hovered ? "#454854" : button.quiet ? "transparent" : Theme.field
    border.color: button.visualFocus ? Theme.text : button.quiet ? "transparent" : Theme.line
    Behavior on color { ColorAnimation { duration: Theme.quick } }
  }
}
