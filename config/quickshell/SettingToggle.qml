import QtQuick
import QtQuick.Controls.Basic

Switch {
  id: toggle
  padding: 0
  indicator: Rectangle {
    implicitWidth: 44
    implicitHeight: 26
    radius: 13
    color: toggle.checked ? Theme.accent : "#545763"
    border.color: toggle.visualFocus ? Theme.text : "transparent"
    Rectangle {
      x: toggle.checked ? 21 : 3
      y: 3
      width: 20
      height: 20
      radius: 10
      color: toggle.checked ? Theme.surface : Theme.text
      Behavior on x { NumberAnimation { duration: Theme.quick } }
    }
  }
}
