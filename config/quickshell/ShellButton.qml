import QtQuick
import QtQuick.Controls.Basic

Button {
  id: button
  property bool selected: false
  property bool quiet: false
  font.family: Theme.font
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
    color: button.selected ? Theme.buttonInk : button.quiet ? Theme.accent : Theme.text
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
  }
  background: Rectangle {
    implicitHeight: 36
    radius: Math.min(9, Theme.panelRadius)
    color: button.selected ? (button.hovered ? Theme.selectedHover : Theme.accent)
      : button.down ? Theme.selected : button.hovered ? Theme.buttonHover : button.quiet ? "transparent" : Theme.field
    border.color: button.visualFocus ? Theme.text : button.quiet ? "transparent" : Theme.line
    Behavior on color { ColorAnimation { duration: Theme.quick } }
  }
}
