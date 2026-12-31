import QtQuick
import QtQuick.Controls

Item {
  required property bool subscribed
  readonly property var stats: Stats.snapshot
  property bool registered: false
  onSubscribedChanged: {
    if (registered === subscribed) return
    Stats.subscribers += subscribed ? 1 : -1
    registered = subscribed
  }
  Component.onDestruction: if (registered) Stats.subscribers--
  required property real availableHeight
  width: parent.width
  height: Math.min(280, availableHeight - 60)
  Text {
    text: "SYSTEM"
    color: Theme.text
    font.family: Theme.font
    font.bold: true
    font.pixelSize: Theme.small
  }
  Flickable {
    anchors { top: parent.top; topMargin: 24; bottom: parent.bottom; left: parent.left; right: parent.right }
    contentHeight: statsColumn.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { }
    Column {
      id: statsColumn
      width: parent.width - 8
      spacing: Theme.gap
      Repeater {
        model: stats.rows
        Row {
          required property var modelData
          width: statsColumn.width
          height: 18
          Text {
            width: parent.width * 0.46
            text: modelData.label
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.font
            font.bold: true
            style: Text.Outline
            styleColor: "#47ffffff"
            font.pixelSize: Theme.small
          }
          Text {
            width: parent.width * 0.54
            text: modelData.value
            horizontalAlignment: Text.AlignRight
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.small
          }
        }
      }
      Text {
        visible: stats.rows.length === 0
        text: "Reading sensors…"
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.small
      }
    }
  }
}
