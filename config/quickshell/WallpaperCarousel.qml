// Adapted from 43PR/dotfiles, modules/wallpapers/shell.qml (MIT).
// See WallpaperCarousel.LICENSE for copyright and permission notice.
import QtQuick
import QtCore
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
  id: picker
  visible: false
  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  color: "#99000000"
  WlrLayershell.namespace: "desktop-wallpapers"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  property var previews: ({})
  Timer {
    id: rebuild
    interval: 150
    onTriggered: {
      if (builder.running) restart()
      else builder.exec(["python3", "-B", Quickshell.shellPath("../hypr/desktop-settings/previews.py"), files.folder.toString()])
    }
  }
  Process {
    id: builder
    stdout: StdioCollector {
      onStreamFinished: if (text.trim()) picker.previews = JSON.parse(text)
    }
  }
  onCountChanged: if (count) rebuild.restart()
  property int selection: 0
  property real position: selection
  property string error: ""
  readonly property int count: files.status === FolderListModel.Ready ? files.count : 0
  readonly property int current: wrap(selection, count)
  function wrap(value, length) {
    return length ? ((value % length) + length) % length : 0
  }
  Behavior on position {
    NumberAnimation { duration: Theme.motion; easing.type: Easing.OutCubic }
  }
  function move(delta) {
    if (apply.running || count < 2) return
    error = ""
    selection += delta
  }
  function choose() {
    if (!count || apply.running) return
    error = ""
    apply.exec(["python3", "-B", Quickshell.shellPath("../hypr/desktop-settings/shell.py"),
      "wallpaper", files.get(current, "fileUrl").toString()])
    // The service returns only after the new background is fully opaque.
    visible = false
  }
  onVisibleChanged: if (visible) {
    error = ""
    rebuild.restart()
    stage.forceActiveFocus()
  }
  FolderListModel {
    id: files
    folder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
    showDirs: false
    caseSensitive: false
    nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
  }
  Process {
    id: apply
    stderr: StdioCollector { onStreamFinished: picker.error = text.trim() }
    onExited: code => {
      if (code === 0) return
      const message = picker.error || "Could not apply wallpaper"
      picker.visible = true
      picker.error = message
    }
  }
  Item {
    id: stage
    anchors.fill: parent
    focus: true
    Keys.onPressed: event => {
      switch (event.key) {
        case Qt.Key_Left: picker.move(-1); break
        case Qt.Key_Right: picker.move(1); break
        case Qt.Key_Return:
        case Qt.Key_Enter: picker.choose(); break
        case Qt.Key_Escape: picker.visible = false; break
        default: return
      }
      event.accepted = true
    }
    MouseArea {
      anchors.fill: parent
      onClicked: picker.visible = false
      onWheel: event => picker.move(event.angleDelta.y > 0 ? -1 : 1)
    }
    // Recycle a fixed number of cards beyond the faded edges of the strip.
    Repeater {
      id: strip
      model: picker.count && (picker.visible || Object.keys(picker.previews).length) ? (picker.count === 1 ? 1 : 17) : 0
      delegate: Item {
        id: card
        required property int index
        readonly property int origin: index % 2 ? -(index + 1) / 2 : index / 2
        readonly property int slot: origin + strip.count * Math.round((picker.position - origin) / Math.max(1, strip.count))
        readonly property real offset: slot - picker.position
        readonly property real fraction: Math.min(1, Math.abs(offset) / 7)
        readonly property real fade: Math.max(0, (fraction - 0.65) / 0.35)
        readonly property real scaleFactor: 1 - 0.42 * Math.pow(fraction, 1.4)
        readonly property real focusAmount: Math.max(0, 1 - Math.abs(offset))
        readonly property real step: stage.width / 13
        width: step * (1.06 * scaleFactor + 0.56 * focusAmount)
        height: Math.min(stage.height * 0.52, step * 3.7) * scaleFactor
        x: stage.width / 2 + offset * step - width / 2
        y: (stage.height - height) / 2
        z: 10 - Math.abs(offset)
        opacity: (0.86 + 0.14 * focusAmount) * (1 - fade * fade * (3 - 2 * fade))
        // Perspective around the tile center, mirroring the tilt on each side.
        transform: Matrix4x4 {
          matrix: {
            const a = -Math.sign(card.offset) * 25 * Math.pow(card.fraction, 1.25) * Math.PI / 180
            const c = Math.cos(a), sn = Math.sin(a)
            const cx = card.width / 2, cy = card.height / 2
            const d = Math.max(1, card.width * 3)
            return Qt.matrix4x4(
              c + cx * sn / d, 0, sn - cx * c / d, cx * (1 - c) - cx * cx * sn / d,
              cy * sn / d, 1, -cy * c / d, -cy * sn * cx / d,
              0, 0, 1, 0,
              sn / d, 0, -c / d, 1 - sn * cx / d)
          }
        }
        Rectangle { anchors.fill: parent; color: Theme.raised }
        Image {
          anchors.fill: parent
          readonly property int fileIndex: picker.wrap(card.slot, picker.count)
          source: picker.count ? picker.previews[files.get(fileIndex, "fileName")] ||
            (picker.visible ? files.get(fileIndex, "fileUrl") : "") : ""
          sourceSize.height: 800
          asynchronous: true
          autoTransform: true
          fillMode: Image.PreserveAspectCrop
        }
        Rectangle {
          anchors.fill: parent
          color: "transparent"
          border.color: Theme.accent
          opacity: card.focusAmount
        }
        MouseArea {
          anchors.fill: parent
          onClicked: card.slot === picker.selection ? picker.choose() : picker.move(card.slot - picker.selection)
        }
      }
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      y: stage.height / 2 + Math.min(stage.height * 0.26, stage.width / 13 * 1.85) + 24
      width: parent.width * 0.8
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideMiddle
      font.family: Theme.font
      color: Theme.text
      text: apply.running ? "Applying…" : picker.error || (picker.count
        ? files.get(picker.current, "fileName") : "Add images to Pictures or choose a file in Settings")
    }
  }
}
