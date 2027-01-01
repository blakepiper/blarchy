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

  property bool themes: false
  property var entries: []
  readonly property var selected: themes ? entries[current] : null
  readonly property string backend: Quickshell.shellPath("../hypr/desktop-settings/shell.py")
  function toggle(showThemes) {
    if (visible && themes === showThemes) { visible = false; return }
    if (themes !== showThemes) selection = 0
    themes = showThemes
    error = ""
    if (!themes) rebuild.restart()
    if (themes && !catalog.running) catalog.exec(["python3", "-B", backend, "themes"])
    visible = true
    stage.forceActiveFocus()
  }
  Process {
    id: catalog
    stdout: StdioCollector {
      onStreamFinished: {
        if (!text.trim()) return
        picker.entries = JSON.parse(text)
        if (!picker.entries.length) picker.error = "No valid themes installed"
        if (picker.themes) picker.selection = Math.max(0, picker.entries.findIndex(t => t.active))
      }
    }
    onExited: code => { if (code) picker.error = "Could not load themes" }
  }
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
  onCountChanged: if (!themes && count) rebuild.restart()
  property int selection: 0
  property real position: selection
  property string error: ""
  readonly property int count: themes ? entries.length : files.status === FolderListModel.Ready ? files.count : 0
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
    selection = themes ? wrap(selection + delta, count) : selection + delta
  }
  function choose() {
    if (!count || apply.running || (themes && catalog.running)) return
    error = ""
    if (themes) {
      // Keep activation alive across a Quickshell configuration reload.
      apply.exec(["systemd-run", "--user", "--quiet", "--collect", "/usr/bin/python3", "-B",
                  Quickshell.shellPath("../hypr/desktop-settings/themes.py"), "apply", selected.id])
    } else {
      apply.exec(["python3", "-B", backend, "wallpaper", files.get(current, "fileUrl").toString()])
    }
    visible = false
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
      const message = picker.error || (picker.themes ? "Could not apply theme" : "Could not apply wallpaper")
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
      model: picker.themes ? picker.count : picker.count && (picker.visible || Object.keys(picker.previews).length) ? (picker.count === 1 ? 1 : 17) : 0
      delegate: Item {
        id: card
        required property int index
        readonly property int origin: index % 2 ? -(index + 1) / 2 : index / 2
        readonly property int slot: picker.themes ? index : origin + strip.count * Math.round((picker.position - origin) / Math.max(1, strip.count))
        readonly property real offset: slot - picker.position
        readonly property real fraction: Math.min(1, Math.abs(offset) / 7)
        readonly property real fade: Math.max(0, (fraction - 0.65) / 0.35)
        readonly property real scaleFactor: 1 - 0.42 * Math.pow(fraction, 1.4)
        readonly property real focusAmount: Math.max(0, 1 - Math.abs(offset))
        readonly property real step: picker.themes ? Math.min(stage.width * 0.38, stage.height * 0.55) : stage.width / 13
        width: picker.themes ? step * (0.87 + 0.38 * focusAmount) : step * (1.06 * scaleFactor + 0.56 * focusAmount)
        height: picker.themes ? width * 0.625 : Math.min(stage.height * 0.52, step * 3.7) * scaleFactor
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
          source: {
            if (picker.themes) return picker.entries[fileIndex]?.preview ?? ""
            if (!files.count || fileIndex >= files.count) return ""
            return picker.previews[files.get(fileIndex, "fileName")] ||
              (picker.visible ? files.get(fileIndex, "fileUrl") || "" : "")
          }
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
    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      y: stage.height / 2 + (picker.themes ? Math.min(stage.width * 0.38, stage.height * 0.55) * 0.391
                                          : Math.min(stage.height * 0.26, stage.width / 13 * 1.85)) + 24
      spacing: 10
      width: parent.width * 0.8
      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideMiddle
        font.family: Theme.font
        color: Theme.caption
        text: apply.running ? "Applying…" : picker.error || (picker.themes
          ? (picker.selected ? picker.selected.name + (picker.selected.active ? "  ✓" : "") : "Loading themes…")
          : picker.count
          ? files.get(picker.current, "fileName") || "" : "Add images to Pictures or choose a file in Settings")
      }
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        Repeater {
          model: picker.selected?.palette ?? []
          Rectangle {
            required property string modelData
            width: 16
            height: 16
            radius: 8
            color: modelData
            border.color: Theme.border
          }
        }
      }
    }
  }
}
