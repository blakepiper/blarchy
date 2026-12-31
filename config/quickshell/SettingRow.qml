import QtQuick

Item {
  id: row
  property string label: ""
  property string detail: ""
  default property alias actions: controls.data
  width: parent.width
  readonly property bool stacked: width - controls.implicitWidth < 160 && label !== "" && controls.implicitWidth > 0
  implicitHeight: (stacked ? copy.height + 10 + controls.height : Math.max(copy.height, controls.height)) + 26
  Rectangle { visible: row.y > 0; width: parent.width; height: 1; color: Theme.line }
  Column {
    id: copy
    spacing: 3
    width: row.stacked || !controls.width ? row.width : Math.max(1, row.width - controls.width - 16)
    y: row.stacked ? 13 : (parent.height - height) / 2
    Text {
      width: parent.width
      visible: !!text
      text: row.label
      textFormat: Text.PlainText
      wrapMode: Text.Wrap
      font.family: Theme.uiFont
      font.pixelSize: 14
      font.weight: Font.Medium
      color: Theme.text
    }
    Text {
      width: parent.width
      visible: !!text
      text: row.detail
      textFormat: Text.PlainText
      wrapMode: Text.Wrap
      font.family: Theme.uiFont
      font.pixelSize: 13
      color: Theme.secondary
    }
  }
  Row {
    id: controls
    spacing: 8
    x: row.stacked ? 0 : parent.width - width
    y: row.stacked ? copy.height + 23 : (parent.height - height) / 2
  }
}
