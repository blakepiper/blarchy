import QtQuick
import QtQuick.Controls.Basic

SpinBox {
  id: box
  property string suffix: ""
  width: 154
  implicitHeight: 36
  editable: true
  font.family: Theme.font
  font.pixelSize: 14
  palette.text: Theme.text
  textFromValue: v => v + suffix
  valueFromText: t => parseInt(t, 10)
  background: Rectangle {
    color: Theme.field
    radius: 9
    border.color: box.activeFocus ? Theme.accent : Theme.line
  }
  component Step: Text {
    font.family: Theme.font
    width: 34
    height: box.height
    font.pixelSize: 18
    color: enabled ? Theme.accent : Theme.secondary
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
  }
  down.indicator: Step { text: "−" }
  up.indicator: Step { text: "+"; x: box.width - width }
}
