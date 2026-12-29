import QtQuick
import Quickshell.Hyprland

Column {
  required property var actions
  required property var popup
  width: parent.width
  spacing: 3
  Repeater {
    model: actions
    delegate: Rectangle {
      required property var modelData
      width: parent.width
      height: 35
      radius: 10
      color: actionMouse.containsMouse ? "#30ffffff" : "transparent"
      Text {
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        text: modelData[1]
        color: "white"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 14
      }
      MouseArea {
        id: actionMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          popup.visible = false;
          const command = '"$HOME/.local/bin/control-menu" ' + modelData[0];
          Hyprland.dispatch("hl.dsp.exec_cmd(" + JSON.stringify(command) + ")");
        }
      }
    }
  }
}
