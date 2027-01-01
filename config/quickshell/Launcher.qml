import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: launcher
  property bool opaque: false
  visible: false
  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
  implicitWidth: Math.min(570, screen.width - 32)
  implicitHeight: 88 + 58 * Math.max(2, Math.min(7, Math.floor((screen.height - 150) / 58)))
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
    id: glass
    anchors.fill: parent
    radius: Theme.radius * 4
    antialiasing: true
    color: launcher.opaque ? Theme.surface : Theme.windowGlass
    border.color: Theme.launcherBorder
    border.width: Theme.launcherFrame
    Rectangle {
      anchors.fill: parent
      anchors.margins: 2
      radius: Math.max(0, glass.radius - 2)
      color: "transparent"
      border.color: Theme.line
    }
    Text {
      x: 26
      y: 24
      font.family: Theme.symbols
      font.pixelSize: 21
      color: Theme.accent
      text: ""
    }
    SearchBox {
      id: search
      anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 60; rightMargin: 24 }
      height: 70
      padding: 0
      font.pixelSize: 21
      placeholderText: "Search applications"
      placeholderTextColor: Theme.placeholder
      background: Item {}
      onTextChanged: results.currentIndex = 0
      Keys.onEscapePressed: launcher.visible = false
      Keys.onDownPressed: results.incrementCurrentIndex()
      Keys.onUpPressed: results.decrementCurrentIndex()
      onAccepted: launcher.launch(results.model[results.currentIndex])
    }
    Rectangle { x: 20; y: 69; width: parent.width - 40; height: 1; color: Theme.launcherLine }
    ListView {
      id: results
      anchors { top: search.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 10; topMargin: 8 }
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
      onModelChanged: {
        currentIndex = count ? 0 : -1
        positionViewAtBeginning()
      }
      Text {
        anchors.centerIn: parent
        visible: !results.count
        text: "No matching applications"
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: 16
      }
      delegate: Rectangle {
        id: result
        required property var modelData
        readonly property bool current: ListView.isCurrentItem
        width: results.width
        height: 58
        radius: Math.min(14, Theme.panelRadius)
        clip: true
        color: current ? Theme.launcherSelection : mouse.containsMouse ? Theme.hover : "transparent"
        border.color: current ? Theme.selected : "transparent"
        Image {
          id: icon
          x: 14
          width: 34
          height: 34
          anchors.verticalCenter: parent.verticalCenter
          sourceSize: Qt.size(68, 68)
          fillMode: Image.PreserveAspectFit
          mipmap: true
          source: Quickshell.iconPath(result.modelData.icon || "", true)
        }
        Text {
          anchors.centerIn: icon
          visible: icon.status === Image.Error || icon.status === Image.Null
          font.family: Theme.symbols
          font.pixelSize: 23
          color: Theme.accent
          text: {
            const key = result.modelData.icon || ""
            if (key.includes("network")) return ""
            if (key.includes("theme")) return ""
            if (key.includes("preferences")) return ""
            return ""
          }
        }
        Text {
          x: 64
          width: parent.width - 116
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.text
          font.family: Theme.font
          font.pixelSize: 16
          font.weight: Font.Medium
          textFormat: Text.PlainText
          text: result.modelData.name
          elide: Text.ElideRight
        }
        Text {
          anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
          text: "↵"
          font.family: Theme.font
          visible: result.current
          color: Theme.text
          font.pixelSize: 19
        }
        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: launcher.launch(result.modelData)
        }
      }
    }
  }
}
