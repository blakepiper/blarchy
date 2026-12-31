import QtQuick
import QtQuick.Controls.Basic

ComboBox {
  id: box
  width: 185
  implicitHeight: 36
  leftPadding: 12
  rightPadding: 32
  font.family: Theme.uiFont
  font.pixelSize: 14
  palette.window: Theme.card
  palette.buttonText: Theme.text
  palette.text: Theme.text
  palette.highlight: Theme.selected
  palette.highlightedText: Theme.text
  contentItem: Text {
    text: box.displayText
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
    color: Theme.text
    font: box.font
    elide: Text.ElideRight
  }
  indicator: Text {
    x: parent.width - width - 12
    anchors.verticalCenter: parent.verticalCenter
    text: ""
    font.family: Theme.symbols
    color: Theme.secondary
  }
  background: Rectangle {
    radius: 9
    color: Theme.field
    border.color: box.visualFocus || box.hovered ? Theme.accent : Theme.line
  }
  delegate: ItemDelegate {
    required property int index
    width: box.popup.availableWidth
    highlighted: box.highlightedIndex === index
    contentItem: Text {
      text: box.textAt(index)
      textFormat: Text.PlainText
      elide: Text.ElideRight
      font: box.font
      color: index === box.currentIndex ? Theme.accent : Theme.text
    }
  }
  popup.background: Rectangle { color: Theme.field; radius: 9; border.color: Theme.border }
}
