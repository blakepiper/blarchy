import QtQuick

Item {
  required property DesktopStatus desktop
  width: parent.width
  height: desktop.profileButtons.length ? 58 + modeColumn.implicitHeight : 52

  Text {
    text: "BATTERY"
    color: Theme.text
    font.family: Theme.font
    font.bold: true
    font.pixelSize: Theme.small
  }
  Text {
    anchors.right: parent.right
    text: desktop.battery + "%"
    color: Theme.text
    font.family: Theme.font
    font.bold: true
    font.pixelSize: 14
  }
  Rectangle {
    y: 22
    width: parent.width
    height: 6
    radius: 3
    color: Theme.selected
    Rectangle {
      width: Math.max(0, Math.min(1, Number(desktop.battery) / 100)) * parent.width
      height: parent.height
      radius: 3
      color: Theme.text
    }
  }
  Text {
    y: 34
    width: parent.width
    text: desktop.batteryEta
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: Theme.small
    elide: Text.ElideRight
  }
  Column {
    id: modeColumn
    y: 54
    width: parent.width
    spacing: 4
    Repeater {
      model: desktop.profileButtons
      Rectangle {
        required property var modelData
        width: modeColumn.width
        height: 24
        radius: Theme.radius
        color: desktop.powerMode === modelData.value ? Theme.selected : Theme.hover
        border.color: desktop.powerMode === modelData.value ? "#aaffffff" : "#33ffffff"
        border.width: 1
        Text {
          anchors.left: parent.left
          anchors.leftMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          text: modelData.label
          color: Theme.text
          font.family: Theme.font
          font.bold: true
          font.pixelSize: Theme.small
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: desktop.setPowerMode(modelData.value)
        }
      }
    }
  }
}
