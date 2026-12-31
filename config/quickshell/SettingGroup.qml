import QtQuick

Column {
  id: group
  property string title: ""
  default property alias rows: body.data
  width: parent.width
  spacing: 10
  Text {
    visible: text !== ""
    width: parent.width
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: group.title
    font.family: Theme.font
    font.pixelSize: 16
    font.weight: Font.DemiBold
    color: Theme.text
  }
  Rectangle {
    width: parent.width
    height: body.implicitHeight + 8
    radius: 14
    color: "transparent"
    border.color: Theme.line
    Column {
      id: body
      x: 18
      y: 4
      width: parent.width - 36
    }
  }
}
