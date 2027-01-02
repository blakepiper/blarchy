import QtQuick
import QtCore
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: launcher
  property bool allPrograms: false
  readonly property var webApps: [
    ["ChatGPT", "openai", "https://chatgpt.com/"],
    ["X", "x-com", "https://x.com/"],
    ["YouTube", "youtube", "https://www.youtube.com/"]
  ].map(([name, icon, url]) => ({
    name, id: url, actions: [], command: ["chromium", "--app=" + url],
    webIcon: "file://" + Quickshell.env("HOME") + "/.local/share/desktop-themes/macos/icons/" + icon + ".svg"
  }))
  property bool opaque: false
  property var contextEntry: null
  property real contextTargetX: 0
  property real contextTargetY: 0
  visible: false
  screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
  anchors { bottom: true; left: true }
  margins.bottom: 40
  implicitWidth: Math.min(450, screen.width - 12)
  implicitHeight: Math.min(520, screen.height - 62)
  readonly property int rail: width < 380 ? 0 : 164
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
    contextEntry = null
    allPrograms = false
    search.clear()
    results.currentIndex = 0
    if (visible) search.forceActiveFocus()
  }
  function launch(entry, desktopAction = false) {
    if (!entry) return
    contextEntry = null
    visible = false
    // Release the launcher's exclusive keyboard grab before starting a client.
    Qt.callLater(() => {
      if (desktopAction) {
        entry.execute()
      } else if (entry.webIcon) {
        Quickshell.execDetached(entry.command)
      } else if (entry.runInTerminal && entry.command.length) {
        Quickshell.execDetached({
          command: ["ghostty", "-e", ...entry.command],
          workingDirectory: entry.workingDirectory || Quickshell.env("HOME")
        })
      } else {
        Quickshell.execDetached(["gtk-launch", "--", entry.id])
      }
    })
  }
  function showContext(entry, x, y) {
    contextEntry = entry
    contextTargetX = x
    contextTargetY = y
  }
  function copyCommand(entry) {
    if (!entry || !entry.command || !entry.command.length) return
    Quickshell.clipboardText = entry.command.map(argument =>
      "'" + String(argument).replace(/'/g, "'\"'\"'") + "'"
    ).join(" ")
    contextEntry = null
  }
  function copyEntryId(entry) {
    if (!entry) return
    Quickshell.clipboardText = entry.id
    contextEntry = null
  }
  Rectangle {
    id: glass
    anchors.fill: parent
    radius: 7
    bottomLeftRadius: 0
    bottomRightRadius: 0
    gradient: Gradient {
      GradientStop { position: 0; color: launcher.opaque ? "#436e94" : "#eb436e94" }
      GradientStop { position: 0.45; color: "#f1224668" }
      GradientStop { position: 1; color: "#fa0c263f" }
    }
    border.color: "#091e31"
    Rectangle {
      anchors.fill: parent
      anchors.margins: 1
      radius: 6
      color: "transparent"
      border.color: "#77ffffff"
    }
    Rectangle {
      x: 8
      y: 8
      width: parent.width - launcher.rail - 16
      height: parent.height - 16
      color: "#f5fbff"
      border.color: "#142f48"
      radius: 4
      Rectangle {
        x: 1
        y: parent.height - 47
        width: parent.width - 2
        height: 46
        color: "#eff4f9"
        border.color: "#d4e0ec"
      }
    }
    Column {
      visible: launcher.rail > 0
      x: parent.width - launcher.rail - 2
      y: 16
      width: launcher.rail - 6
      spacing: 3
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 58
        height: 58
        radius: 7
        border.color: "#c5edff"
        gradient: Gradient {
          GradientStop { position: 0; color: "#99cde8" }
          GradientStop { position: 1; color: "#295684" }
        }
        Image {
          anchors.fill: parent
          anchors.margins: 4
          source: "file://" + Quickshell.env("HOME") + "/.config/desktop-settings/start-avatar.jpg"
          readonly property url fallback: "file:///usr/share/icons/Adwaita/scalable/status/avatar-default.svg"
          onStatusChanged: if (status === Image.Error && source !== fallback) source = fallback
          fillMode: Image.PreserveAspectCrop
          clip: true
          mipmap: true
        }
      }
      Repeater {
        model: [
          [Quickshell.env("USER"), "HomeLocation"], ["Documents", "DocumentsLocation"],
          ["Pictures", "PicturesLocation"], ["Music", "MusicLocation"], ["Downloads", "DownloadLocation"],
          ["Computer", "computer:///"], ["Network", "network:///"],
          ["Control Panel", "display"], ["Devices and Sound", "audio"], ["Personalization", "themes"]
        ]
        Rectangle {
          required property var modelData
          width: parent.width
          height: Math.min(35, (glass.height - 150) / 10)
          radius: 4
          color: link.containsMouse ? "#396daee3" : "transparent"
          border.color: link.containsMouse ? "#83d4edff" : "transparent"
          Text {
            x: 10
            width: parent.width - 16
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.font
            font.pixelSize: 13
            color: "white"
            text: parent.modelData[0]
            elide: Text.ElideRight
          }
          MouseArea {
            id: link
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
              const dest = parent.modelData[1]
              launcher.visible = false
              if (dest.endsWith("Location")) Quickshell.execDetached(["nautilus", StandardPaths.writableLocation(StandardPaths[dest])])
              else if (dest.includes("://")) Quickshell.execDetached(["nautilus", dest])
              else Quickshell.execDetached(["qs", "ipc", "call", "desktop", "settings", dest])
            }
          }
        }
      }
    }
    Rectangle {
      visible: launcher.rail > 0
      x: parent.width - launcher.rail + 5
      y: parent.height - 45
      width: launcher.rail - 20
      height: 29
      radius: 4
      color: power.containsMouse ? "#527eaa" : "#334e6a"
      border.color: "#85ffffff"
      Text { anchors.centerIn: parent; text: "Shut down    ▸"; color: "white"; font.family: Theme.font; font.pixelSize: 13 }
      MouseArea {
        id: power
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
          launcher.visible = false
          Qt.callLater(() => Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/control-menu"]))
        }
      }
    }
    SearchBox {
      id: search
      x: 18
      y: parent.height - 45
      width: parent.width - launcher.rail - 36
      height: 27
      padding: 5
      color: "#142437"
      font.pixelSize: 13
      placeholderText: "Search programs"
      font.italic: !text.length
      placeholderTextColor: "#607084"
      background: Rectangle { color: "white"; border.color: "#7498b6" }
      onTextChanged: {
        launcher.contextEntry = null
        results.currentIndex = 0
      }
      Keys.onEscapePressed: {
        if (launcher.contextEntry) launcher.contextEntry = null
        else launcher.visible = false
      }
      Keys.onDownPressed: results.incrementCurrentIndex()
      Keys.onUpPressed: results.decrementCurrentIndex()
      onAccepted: launcher.launch(results.model[results.currentIndex])
    }
    Rectangle {
      id: programs
      visible: !search.text.length
      x: 11
      y: search.y - 43
      width: results.width
      height: 32
      radius: 3
      color: programsHit.containsMouse ? "#d8edff" : "#ffffff"
      border.color: programsHit.containsMouse ? "#80bce7" : "#ebeff2"
      Text {
        anchors.verticalCenter: parent.verticalCenter
        x: 10
        text: launcher.allPrograms ? "◀   Back" : "▶   All Programs"
        font.family: Theme.font
        font.pixelSize: 13
        color: "#152438"
      }
      MouseArea {
        id: programsHit
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
          launcher.allPrograms = !launcher.allPrograms
          search.forceActiveFocus()
        }
      }
    }
    ListView {
      id: results
      x: 11
      y: 12
      width: parent.width - launcher.rail - 22
      height: programs.visible ? programs.y - y - 3 : search.y - y - 12
      clip: true
      keyNavigationWraps: true
      highlightMoveDuration: Theme.quick
      model: {
        if (!launcher.visible) return []
        const q = search.text.trim().toLowerCase()
        const entries = DesktopEntries.applications.values
        if (!q && !launcher.allPrograms) {
          const favorites = ["firefox", "chromium", "org.gnome.Nautilus", "com.mitchellh.ghostty",
            "org.gnome.Calculator", "org.gnome.TextEditor", "org.gnome.Loupe", "org.neovim.nvim", "btop"]
          const apps = favorites.map(id => entries.find(app => app.id === id)).filter(Boolean)
          apps.splice(4, 0, ...launcher.webApps)
          return apps
        }
        return launcher.webApps.concat(Array.from(entries)).filter(app =>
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
        color: "#152438"
        font.family: Theme.font
        font.pixelSize: 13
      }
      delegate: Rectangle {
        id: result
        required property var modelData
        required property int index
        readonly property bool current: ListView.isCurrentItem
        width: results.width
        height: Math.max(34, results.height / Math.max(1, Math.floor(results.height / 39)))
        radius: 3
        clip: true
        color: current ? "#d8edff" : mouse.containsMouse ? "#ecf6ff" : "transparent"
        border.color: current ? "#80bce7" : "transparent"
        Image {
          id: icon
          x: 7
          width: 28
          height: 28
          anchors.verticalCenter: parent.verticalCenter
          sourceSize: Qt.size(68, 68)
          fillMode: Image.PreserveAspectFit
          mipmap: true
          source: result.modelData.webIcon || Quickshell.iconPath(result.modelData.icon || "", true)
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
          x: 43
          width: parent.width - 80
          anchors.verticalCenter: parent.verticalCenter
          color: "#152438"
          font.family: Theme.font
          font.pixelSize: 13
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
          color: "#152438"
          font.pixelSize: 19
        }
        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
              results.currentIndex = index
              const position = result.mapToItem(glass, mouse.x, mouse.y)
              launcher.showContext(result.modelData, position.x, position.y)
            } else {
              launcher.launch(result.modelData)
            }
          }
        }
      }
    }
    MouseArea {
      anchors.fill: parent
      z: 10
      visible: launcher.contextEntry !== null
      onClicked: launcher.contextEntry = null
    }
    Rectangle {
      id: contextMenu
      z: 11
      x: Math.max(12, Math.min(launcher.contextTargetX, glass.width - width - 12))
      y: Math.max(12, Math.min(launcher.contextTargetY, glass.height - height - 12))
      width: Math.min(256, glass.width - 24)
      height: Math.min(glass.height - 24, menuContents.implicitHeight + 14)
      radius: 14
      color: Theme.surface
      border.color: Theme.launcherBorder
      visible: launcher.contextEntry !== null
      Flickable {
        anchors.fill: parent
        anchors.margins: 7
        clip: true
        contentHeight: menuContents.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        onVisibleChanged: contentY = 0
        Column {
          id: menuContents
          width: parent.width
          spacing: 2
          Repeater {
            model: {
              const entry = launcher.contextEntry
              if (!entry) return []
              const items = [{ label: "Open", run: () => launcher.launch(entry) }]
              for (const action of entry.actions) {
                items.push({ label: action.name, run: () => launcher.launch(action, true) })
              }
              items.push({})
              if (entry.command.length)
                items.push({ label: "Copy Command", run: () => launcher.copyCommand(entry) })
              items.push({ label: entry.webIcon ? "Copy URL" : "Copy Application ID", run: () => launcher.copyEntryId(entry) })
              return items
            }
            Rectangle {
              required property var modelData
              width: menuContents.width
              height: modelData.run ? 32 : 1
              radius: Theme.radius
              color: !modelData.run ? Theme.line : itemMouse.containsMouse ? Theme.selected : "transparent"
              Text {
                anchors.verticalCenter: parent.verticalCenter
                x: 10
                width: parent.width - 20
                text: modelData.label ?? ""
                textFormat: Text.PlainText
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 14
                elide: Text.ElideRight
              }
              MouseArea {
                id: itemMouse
                anchors.fill: parent
                enabled: !!modelData.run
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: modelData.run()
              }
            }
          }
        }
      }
    }
  }
}
