import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: launcher
  visible: false
  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
  implicitWidth: Math.min(560, screen.width - 32)
  implicitHeight: Math.min(460, screen.height - 56)
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "desktop-launcher"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  HyprlandFocusGrab {
    active: launcher.visible
    windows: [launcher]
    onCleared: launcher.visible = false
  }
  onVisibleChanged: {
    search.clear()
    results.currentIndex = 0
    if (visible) search.forceActiveFocus()
  }
  function launch(entry) {
    if (!entry) return
    visible = false
    entry.execute()
  }
  Rectangle {
    anchors.fill: parent
    color: Theme.surface
    border.color: Theme.border
    radius: Theme.panelRadius
    SearchBox {
      id: search
      anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
      placeholderText: "Search applications"
      onTextChanged: results.currentIndex = 0
      Keys.onEscapePressed: launcher.visible = false
      Keys.onDownPressed: results.incrementCurrentIndex()
      Keys.onUpPressed: results.decrementCurrentIndex()
      onAccepted: launcher.launch(results.model[results.currentIndex])
    }
    ListView {
      id: results
      anchors { top: search.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 16 }
      clip: true
      keyNavigationWraps: true
      highlightMoveDuration: Theme.quick
      model: {
        if (!launcher.visible) return []
        const q = search.text.trim().toLowerCase()
        return DesktopEntries.applications.values.filter(app =>
          [app.name, app.genericName, app.id, ...(app.keywords || [])].join(" ").toLowerCase().includes(q)
        ).sort((a, b) => Number(b.name.toLowerCase().startsWith(q)) -
          Number(a.name.toLowerCase().startsWith(q)) || a.name.localeCompare(b.name))
      }
      onModelChanged: currentIndex = 0
      Text {
        visible: !results.count
        text: "No matching applications"
        color: Theme.accent
        font.family: Theme.font
      }
      delegate: Rectangle {
        required property var modelData
        width: results.width
        height: 48
        radius: Theme.radius
        color: ListView.isCurrentItem ? Theme.selected : mouse.containsMouse ? Theme.hover : "transparent"
        Image {
          x: 10
          anchors.verticalCenter: parent.verticalCenter
          sourceSize.width: 28
          sourceSize.height: 28
          source: Quickshell.iconPath(parent.modelData.icon || "", true) || "arch-white.png"
        }
        Text {
          x: 52
          width: parent.width - 64
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.text
          font.family: Theme.font
          text: parent.modelData.name
          elide: Text.ElideRight
        }
        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          onClicked: launcher.launch(parent.modelData)
        }
      }
    }
  }
}
