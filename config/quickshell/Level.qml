import QtQuick
import QtQuick.Controls.Basic

Slider {
  id: slider
  width: 194
  implicitHeight: 36
  from: 0
  to: 100
  stepSize: 1
  background: Rectangle {
    x: slider.leftPadding
    y: (slider.height - height) / 2
    width: slider.availableWidth
    height: 5
    radius: 3
    color: "#484b56"
    Rectangle { width: slider.visualPosition * parent.width; height: parent.height; radius: 3; color: Theme.accent }
  }
  handle: Rectangle {
    x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
    y: (slider.height - height) / 2
    width: 16
    height: 16
    radius: 8
    color: slider.pressed ? Theme.accent : Theme.text
    border.color: slider.visualFocus ? Theme.muted : "transparent"
  }
}
