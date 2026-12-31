import QtQuick
import QtQuick.Dialogs
import QtCore
import Qt.labs.folderlistmodel

Column {
  id: picker
  required property string current
  property url chosen: ""
  signal applyImage(string uri)
  spacing: Theme.gap * 2
  FolderListModel {
    id: pictures
    folder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
    showDirs: false
    caseSensitive: false
    nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
  }
  FolderDialog {
    id: folderDialog
    currentFolder: pictures.folder
    onAccepted: pictures.folder = selectedFolder
  }
  FileDialog {
    id: fileDialog
    currentFolder: pictures.folder
    nameFilters: ["Images (*.jpg *.jpeg *.png *.webp *.bmp)"]
    onAccepted: picker.chosen = selectedFile
  }
  Rectangle {
    width: parent.width
    height: Math.min(280, width * 0.54)
    color: "#1a1b26"
    radius: Theme.radius
    clip: true
    Image {
      id: preview
      anchors.fill: parent
      source: picker.chosen.toString() || picker.current
      asynchronous: true
      cache: false
      sourceSize.width: 1100
      fillMode: Image.PreserveAspectCrop
    }
    Text {
      anchors.centerIn: parent
      visible: preview.status === Image.Error
      text: "Unable to preview this image"
      color: Theme.text
    }
  }
  ListView {
    id: strip
    width: parent.width
    height: count ? 90 : 0
    model: pictures
    orientation: ListView.Horizontal
    spacing: Theme.gap
    clip: true
    activeFocusOnTab: true
    highlightMoveDuration: Theme.motion
    Keys.onReturnPressed: if (preview.status === Image.Ready && picker.chosen.toString()) picker.applyImage(picker.chosen)
    Keys.onLeftPressed: { decrementCurrentIndex(); selectImage() }
    Keys.onRightPressed: { incrementCurrentIndex(); selectImage() }
    function selectImage() {
      if (currentItem) picker.chosen = currentItem.fileUrl
    }
    delegate: Rectangle {
      required property url fileUrl
      required property int index
      height: 90
      width: 148
      color: picker.chosen === fileUrl ? Theme.accent : Theme.raised
      radius: Theme.radius
      Image {
        anchors.fill: parent
        anchors.margins: 3
        source: parent.fileUrl
        sourceSize.width: 280
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
      }
      MouseArea {
        anchors.fill: parent
        onClicked: {
          strip.forceActiveFocus()
          strip.currentIndex = parent.index
          strip.selectImage()
        }
      }
    }
  }
  Flow {
    width: parent.width
    spacing: Theme.gap
    ShellButton { text: "Browse folder"; onClicked: folderDialog.open() }
    ShellButton { text: "Choose image"; onClicked: fileDialog.open() }
    ShellButton {
      text: "Apply wallpaper"
      selected: true
      enabled: preview.status === Image.Ready && picker.chosen.toString() !== ""
      onClicked: picker.applyImage(picker.chosen)
    }
  }
}
