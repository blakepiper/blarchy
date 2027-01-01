import QtQuick

Text {
  signal clicked()
  height: 28
  verticalAlignment: Text.AlignVCenter
  horizontalAlignment: Text.AlignHCenter
  color: hit.containsMouse ? "#fff6b8" : "#f3f1e7"
  font.family: Theme.font
  font.pixelSize: 19
  font.letterSpacing: -1
  MouseArea {
    id: hit
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: parent.clicked()
  }
}
