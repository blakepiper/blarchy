import QtQuick
import QtCore
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Wayland

CompactBar {
  id: desktop
  ink: "#ffffff"
  barNamespace: "desktop-coastal-bar"
  controlsNamespace: "desktop-coastal-controls"
  readonly property string localBin: Quickshell.env("HOME") + "/.local/bin/"
  readonly property var pins: [
    ["Files", "file-manager", "org.gnome.Nautilus", "files"],
    ["Applications", "view-app-grid", "", "launcher"],
    ["Firefox", "firefox", "firefox", "firefox"],
    ["Ghostty", "com.mitchellh.ghostty", "com.mitchellh.ghostty", "terminal"],
    ["Calculator", "calc", "org.gnome.Calculator", "calculator"],
    ["ChatGPT", "openai", "", "https://chatgpt.com/"],
    ["X", "x-com", "", "https://x.com/"],
    ["YouTube", "youtube", "", "https://www.youtube.com/"],
    ["Settings", "preferences-system", "", "display"],
    ["Trash", "user-trash", "", "trash"]
  ]
  function matches(pin, id) {
    if (!id) return false
    if (pin[2]) return id === pin[2]
    return pin[3].startsWith("https://") && id.startsWith("chrome-" + pin[3].split("/")[2] + "__-")
  }
  readonly property string appName: {
    const id = Hyprland.activeToplevel?.wayland?.appId ?? ""
    return pins.find(pin => matches(pin, id))?.[0] || DesktopEntries.byId(id)?.name || id.split(".").pop() || "Desktop"
  }
  readonly property var active: Hyprland.activeToplevel
  readonly property var firefoxActions: [
    ["New Window", "firefoxWindow"], ["New Private Window", "privateWindow"],
    ["New Tab", "firefoxTab"]
  ]
  readonly property var terminalActions: [
    ["New Window", "terminal"], ["New Tab", "Ctrl+Shift+T"],
    ["Split Right", "Ctrl+Shift+O"], ["Split Down", "Ctrl+Shift+E"]
  ]
  function dockActions(pin, running) {
    if (pin[3] === "firefox") return [...firefoxActions, ["Profile Manager…", "profiles"],
      ...(running ? [[], ["Quit Firefox", "Ctrl+Q"]] : [])]
    if (pin[3] === "terminal") return running
      ? [...terminalActions, [], ["Command Palette…", "Ctrl+Shift+P"], ["Settings…", "terminalSettings"],
         ["Reload Configuration", "Ctrl+Shift+comma"], [], ["Quit Ghostty", "Ctrl+Shift+Q"]]
      : [terminalActions[0]]
    return [["Open " + pin[0], pin[3]]]
  }
  readonly property var menus: {
    const id = active?.wayland?.appId ?? ""
    const files = id === "org.gnome.Nautilus"
    const terminal = id === "com.mitchellh.ghostty"
    const firefox = id === "firefox"
    const browser = /^(firefox|chromium|google-chrome|chrome-)/i.test(id)
    const windows = Hyprland.toplevels.values.filter(w => w.wayland && w.workspace?.id > 0)
    const zoom = [["Zoom In", "Ctrl+="], ["Zoom Out", "Ctrl+-"], ["Actual Size", "Ctrl+0"]]
    const file = files ? [
      ["New Window", "Ctrl+N"], ["New Tab", "Ctrl+T"], ["New Folder", "Ctrl+Shift+N"], [],
      ["Open", "Return"], ["Rename…", "F2"], ["Get Info", "Alt+Return"], [], ["Close Tab", "Ctrl+W"]
    ] : terminal ? [
      ...terminalActions, [], ["Close Tab", "Ctrl+Shift+W"]
    ] : browser ? [
      ["New Window", "Ctrl+N"], firefox ? ["New Private Window", "Ctrl+Shift+P"] : ["New Incognito Window", "Ctrl+Shift+N"],
      ["New Tab", "Ctrl+T"],
      ["Reopen Closed Tab", "Ctrl+Shift+T"], [],
      ["Open File…", "Ctrl+O"], ["Save Page As…", "Ctrl+S"], ["Print…", "Ctrl+P"], [], ["Close Tab", "Ctrl+W"]
    ] : [["New Files Window", "files"], ["New Terminal", "terminal"]]
    const edit = terminal ? [
      ["Copy", "Ctrl+Shift+C"], ["Paste", "Ctrl+Shift+V"], ["Select All", "Ctrl+Shift+A"], [], ["Find…", "Ctrl+Shift+F"]
    ] : [
      ["Undo", "Ctrl+Z"], ["Redo", "Ctrl+Shift+Z"], [], ["Cut", "Ctrl+X"], ["Copy", "Ctrl+C"],
      ["Paste", "Ctrl+V"], ["Select All", "Ctrl+A"], [], ["Find…", "Ctrl+F"]
    ]
    const view = files ? [
      ["As List", "Ctrl+1"], ["As Icons", "Ctrl+2"], [], ...zoom, [],
      ["Show Hidden Files", "Ctrl+H"], ["Reload", "Ctrl+R"]
    ] : terminal || browser ? [...zoom] : [["Display Settings…", "display"], ["Change Wallpaper…", "wallpaper"]]
    if (terminal) view.push([], ["Zoom Split", "Ctrl+Shift+Return"], ["Command Palette…", "Ctrl+Shift+P"])
    if (browser) view.push([], ["Reload Page", "Ctrl+R"], ["View Page Source", "Ctrl+U"])
    if (active?.wayland) {
      file.push([], ["Close Window", "close"])
      view.push([], [active.wayland.fullscreen ? "Exit Full Screen" : "Enter Full Screen", "fullscreen"])
    }
    const go = []
    if (files || browser) go.push(["Back", "Alt+Left"], ["Forward", "Alt+Right"])
    if (files) go.push(["Enclosing Folder", "Alt+Up"], ["Go to Folder…", "Ctrl+L"])
    if (browser) go.push(["Open Location…", "Ctrl+L"], ["History", "Ctrl+H"])
    if (firefox) go.push(["Downloads", "Ctrl+Shift+Y"], ["Bookmarks", "Ctrl+B"], ["Bookmark This Page…", "Ctrl+D"])
    if (terminal) go.push(["Previous Tab", "Ctrl+Page_Up"], ["Next Tab", "Ctrl+Page_Down"],
      [], ["Split to Left", "Ctrl+Alt+Left"], ["Split to Right", "Ctrl+Alt+Right"],
      ["Split Above", "Ctrl+Alt+Up"], ["Split Below", "Ctrl+Alt+Down"])
    if (!terminal && !firefox && go.length) go.push([])
    if (!terminal && !firefox) go.push(["Home", "home"], ["Desktop", "Desktop"], ["Documents", "Documents"],
      ["Downloads", "Downloads"], ["Pictures", "Pictures"], ["Applications", "launcher"], [], ["Trash", "trash"])
    const app = []
    if (terminal) app.push(["Settings…", "terminalSettings"], ["Reload Configuration", "Ctrl+Shift+comma"],
      ["Command Palette…", "Ctrl+Shift+P"], [], ["Quit Ghostty", "Ctrl+Shift+Q"])
    if (firefox) app.push(["Settings…", "firefoxSettings"], ["Add-ons and Themes", "Ctrl+Shift+A"],
      ["Profile Manager…", "profiles"], [], ["Quit Firefox", "Ctrl+Q"])
    if (files) app.push(["Preferences…", "Ctrl+comma"], [])
    if (!terminal && !firefox) app.push(["Applications…", "launcher"], ["Keyboard Shortcuts…", "shortcuts"])
    return [
      [["About This Computer", "about"], [], ["System Settings…", "display"], ["Appearance…", "themes"], [], ["Session…", "session"]],
      app, file, edit, view, go,
      windows.length ? windows.map(w => [(w.activated ? "✓  " : "") + (w.title || w.wayland.appId), "focus", w])
        : [["New Files Window", "files"], ["New Terminal", "terminal"]],
      [["Keyboard Shortcuts", "shortcuts"], ["System Information", "about"]]
    ]
  }
  function perform(item, target) {
    const action = item[1]
    if (action === "focus") return item[2]?.wayland?.activate()
    if (action === "close") return target?.wayland?.close()
    if (action === "fullscreen") {
      if (target?.wayland) target.wayland.fullscreen = !target.wayland.fullscreen
      return
    }
    if (!action.includes("+") && action !== "F2" && action !== "Return") return run(action)
    // Direct the shortcut to the app that supplied the menu, even if focus moves.
    const address = target?.address?.replace(/^0x/, "")
    if (!address || !/^[a-f0-9]+$/i.test(address)) return
    const parts = action.split("+")
    const key = parts.pop().replace("=", "equal").replace("-", "minus")
    const mods = parts.join(" ").toUpperCase()
    // Let the popup release its grab before delivering keys to the chosen window.
    const selector = "address:0x" + address
    Qt.callLater(() => Quickshell.execDetached(["hyprctl", "eval",
      'local w = hl.get_window("' + selector + '") ' +
      'if w and w.mapped then hl.dispatch(hl.dsp.focus({window=w})) ' +
      'hl.dispatch(hl.dsp.send_shortcut({mods="' + mods + '", key="' + key + '", window=w})) end']))
  }
  function run(action) {
    if (action.startsWith("https://")) {
      Quickshell.execDetached(["chromium", "--app=" + action])
      return
    }
    const folders = {
      Desktop: StandardPaths.DesktopLocation, Documents: StandardPaths.DocumentsLocation,
      Downloads: StandardPaths.DownloadLocation, Pictures: StandardPaths.PicturesLocation
    }
    if (action in folders) {
      Quickshell.execDetached(["nautilus", StandardPaths.writableLocation(folders[action])])
      return
    }
    const commands = {
      launcher: ["qs", "ipc", "call", "desktop", "launcher"],
      session: [localBin + "control-menu"],
      files: ["nautilus", "--new-window"],
      terminal: ["ghostty", "--gtk-single-instance=true"],
      terminalSettings: ["ghostty", "-e", "nvim", (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/ghostty/config"],
      firefoxWindow: ["firefox", "--new-window", "about:newtab"],
      privateWindow: ["firefox", "--private-window"],
      firefoxTab: ["firefox", "--new-tab", "about:newtab"],
      firefoxSettings: ["firefox", "--new-tab", "about:preferences"],
      profiles: ["firefox", "--ProfileManager"],
      calculator: ["gnome-calculator"],
      firefox: ["firefox"],
      home: ["nautilus", Quickshell.env("HOME")],
      trash: ["nautilus", "trash:///"]
    }
    Quickshell.execDetached(commands[action] ?? [localBin + "desktop-settings", "--page", action])
  }
  statusContent: Component {
    ControlsBar {
      panel: parent.owner
      shell: desktop
    }
  }
  statusStrip: Component {
    Row {
      id: indicators
      readonly property var panel: parent.owner
      readonly property bool small: panel.width < 920
      spacing: small ? 2 : 7
      Repeater {
        model: ["audio", "battery", "bluetooth", "wifi", "search", "controls", "calendar"]
        MouseArea {
          id: button
          required property string modelData
          readonly property bool clock: modelData === "calendar"
          readonly property bool battery: modelData === "battery"
          readonly property bool volume: modelData === "audio"
          readonly property bool selected: indicators.panel.control === modelData
          visible: (!battery || desktop.status.battery !== "")
            && (indicators.panel.width >= 520 || !["bluetooth", "search", "audio"].includes(modelData))
          width: content.width + (clock ? 8 : 12)
          height: indicators.height
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (modelData === "search") {
              indicators.panel.control = ""
              desktop.run("launcher")
            } else {
              indicators.panel.controlCenter = mapToItem(indicators.panel.contentItem, width / 2, 0).x
              indicators.panel.toggle(modelData)
            }
          }
          WheelHandler {
            enabled: button.volume || button.modelData === "controls"
            onWheel: event => {
              const up = event.angleDelta.y > 0
              if (button.volume && desktop.audio)
                desktop.audio.volume = Math.max(0, Math.min(1, desktop.audio.volume + (up ? 0.05 : -0.05)))
              else if (!button.volume && desktop.status.canSetBrightness)
                desktop.status.stepBrightness(up ? "5%+" : "5%-")
            }
          }
          Rectangle {
            anchors.fill: parent
            anchors.topMargin: 3
            anchors.bottomMargin: 3
            radius: 7
            color: button.selected ? Theme.selected : button.containsMouse ? Theme.hover : "transparent"
          }
          Row {
            id: content
            anchors.centerIn: parent
            spacing: 5
            StatusButton {
              visible: !button.clock
              anchors.verticalCenter: parent.verticalCenter
              kind: button.modelData
              level: button.battery ? Number(desktop.status.battery) / 100 : button.volume ? (desktop.audio?.volume ?? 0) : 1
              charging: desktop.status.batteryStatus === "Charging"
              inactive: button.volume ? !desktop.audio || desktop.audio.muted
                : kind === "bluetooth" ? !Bluetooth.defaultAdapter?.enabled
                : kind === "wifi" && !Networking.wifiEnabled
              connected: kind !== "wifi" || Networking.devices.values.some(d => d.type === DeviceType.Wifi && d.connected)
            }
            Text {
              visible: button.clock || (!indicators.small && (button.volume || button.battery))
              anchors.verticalCenter: parent.verticalCenter
              color: desktop.ink
              font.family: Theme.font
              font.pixelSize: 15
              font.weight: button.clock ? Font.DemiBold : Font.Medium
              font.letterSpacing: 0.1
              text: {
                if (button.clock)
                  return Qt.formatDateTime(desktop.status.currentDate, indicators.small ? "HH:mm" : "ddd d MMM HH:mm")
                if (button.battery) return desktop.status.battery + "%"
                return Math.round((desktop.audio?.volume ?? 0) * 100) + "%"
              }
            }
          }
        }
      }
    }
  }

  menuStrip: Component {
    Row {
      id: strip
      readonly property var panel: parent.owner
      Repeater {
        model: ["", desktop.appName, "File", "Edit", "View", "Go", "Window", "Help"]
        Rectangle {
          required property int index
          required property string modelData
          visible: index === 0 || (index === 1 && strip.panel.width >= 500)
              || (strip.panel.width >= 1080 && (index < 6 || strip.panel.width >= 1280)
                  && (index !== 3 || /^(firefox|chromium|google-chrome|chrome-|com[.]mitchellh[.]ghostty|org[.]gnome[.]Nautilus)/i.test(desktop.active?.wayland?.appId ?? "")))
          width: Math.min(136, label.implicitWidth + 20)
          readonly property bool opened: strip.panel.control === "menu-" + index
          height: strip.panel.height
          radius: 7
          bottomLeftRadius: opened ? 0 : radius
          bottomRightRadius: opened ? 0 : radius
          color: opened ? Theme.raised : hit.containsMouse ? Theme.selected : "transparent"
          Text {
            id: label
            anchors.centerIn: parent
            width: Math.min(implicitWidth, 116)
            elide: Text.ElideRight
            text: parent.modelData
            textFormat: Text.PlainText
            color: desktop.ink
            font.family: parent.index === 0 ? Theme.symbols : Theme.font
            font.pixelSize: parent.index === 0 ? 18 : 15
            font.bold: parent.index === 1
          }
          MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            onEntered: {
              if (strip.panel.control.startsWith("menu-")) {
                strip.panel.menuOffset = parent.x
                strip.panel.control = "menu-" + parent.index
              }
            }
            onClicked: {
              strip.panel.menuOffset = parent.x
              strip.panel.toggle("menu-" + parent.index)
            }
          }
        }
      }
    }
  }
  menuContent: Component {
    Column {
      id: menu
      readonly property var panel: parent.owner
      readonly property int section: Number(panel.control.slice(5))
      spacing: 1
      Repeater {
        model: desktop.menus[menu.section] ?? []
        Rectangle {
          id: entry
          required property var modelData
          readonly property bool separator: !modelData.length
          width: menu.width
          height: separator ? 9 : 28
          radius: 6
          color: pointer.containsMouse ? "#087df1" : "transparent"
          Rectangle {
            visible: entry.separator
            anchors.centerIn: parent
            width: parent.width - 16
            height: 1
            color: Theme.border
          }
          Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: shortcut.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: entry.modelData[0] ?? ""
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: 14
            color: desktop.ink
            elide: Text.ElideRight
          }
          Text {
            id: shortcut
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: {
              const action = entry.modelData[1] ?? ""
              return action.includes("+") || ["F2", "Return"].includes(action) ? action.replace("comma", ",") : ""
            }
            font.family: Theme.font
            font.pixelSize: 13
            color: pointer.containsMouse ? desktop.ink : Theme.secondary
            opacity: pointer.containsMouse ? 1 : 0.76
          }
          MouseArea {
            id: pointer
            anchors.fill: parent
            enabled: !entry.separator
            hoverEnabled: true
            onClicked: {
              const item = entry.modelData
              const target = desktop.active
              menu.panel.control = ""
              desktop.perform(item, target)
            }
          }
        }
      }
    }
  }

  // The dock belongs to the same shell and follows the bar's visibility.
  Variants {
    model: desktop.barHidden ? [] : Quickshell.screens
    PanelWindow {
      id: dock
      required property var modelData
      screen: modelData
      anchors.bottom: true
      margins.bottom: 9
      WlrLayershell.namespace: "desktop-coastal-dock"
      color: "transparent"
      readonly property int cell: Math.min(62, Math.floor((screen.width - 40) / desktop.pins.length))
      property int openMenuIndex: -1
      implicitWidth: icons.width + 20
      implicitHeight: cell + 42
      exclusiveZone: cell + 12
      mask: Region { item: shelf }
      Rectangle {
        id: shelf
        anchors.bottom: parent.bottom
        width: parent.width
        height: dock.cell + 12
        radius: height * 0.32
        color: desktop.barOpaque ? Theme.raised : "#706d7886"
        border.color: "#82ffffff"
        Row {
          id: icons
          anchors.centerIn: parent
          Repeater {
            model: desktop.pins
            MouseArea {
              id: tile
              ToolTip.visible: containsMouse
              ToolTip.delay: 400
              ToolTip.text: modelData[0]
              required property var modelData
              required property int index
              width: dock.cell
              height: dock.cell
              hoverEnabled: true
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              cursorShape: Qt.PointingHandCursor
              readonly property bool menuOpen: dock.openMenuIndex === tile.index
              readonly property var windows: Hyprland.toplevels.values.filter(w =>
                w.workspace?.id > 0 && desktop.matches(modelData, w.wayland?.appId))
              readonly property var running: windows[0]
              onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                  dock.openMenuIndex = menuOpen ? -1 : tile.index
                } else {
                  dock.openMenuIndex = -1
                  if (running?.wayland) running.wayland.activate()
                  else desktop.run(modelData[3])
                }
              }
              HyprlandFocusGrab {
                active: tile.menuOpen
                windows: [dock, contextMenu]
                onCleared: if (tile.menuOpen) dock.openMenuIndex = -1
              }
              PanelWindow {
                id: contextMenu
                screen: dock.screen
                visible: tile.menuOpen
                anchors { left: true; bottom: true }
                margins {
                  left: Math.max(8, Math.min(contextMenu.screen.width - contextMenu.width - 8,
                    contextMenu.screen.width / 2 - dock.width / 2 + tile.x + tile.width / 2 - contextMenu.width / 2))
                  bottom: shelf.height + 16
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "desktop-coastal-dock-menu-" + tile.index
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: "transparent"
                implicitWidth: 244
                implicitHeight: menuRows.implicitHeight + 12
                Rectangle {
                  anchors.fill: parent
                  radius: 11
                  color: Theme.raised
                  border.color: Theme.border
                  Column {
                    id: menuRows
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 2
                    Repeater {
                      model: desktop.dockActions(tile.modelData, tile.running)
                      Rectangle {
                        id: option
                        required property var modelData
                        width: menuRows.width
                        height: modelData.length ? 30 : 1
                        radius: 6
                        color: !modelData.length ? Theme.border : openArea.containsMouse ? "#087df1" : "transparent"
                        Text {
                          anchors.left: parent.left
                          anchors.leftMargin: 10
                          anchors.verticalCenter: parent.verticalCenter
                          textFormat: Text.PlainText
                          color: Theme.text
                          font.family: Theme.font
                          font.pixelSize: 14
                          text: option.modelData[0] ?? ""
                        }
                        MouseArea {
                          id: openArea
                          anchors.fill: parent
                          enabled: option.modelData.length > 0
                          hoverEnabled: true
                          cursorShape: Qt.PointingHandCursor
                          onClicked: {
                            const target = tile.windows.find(w => w.activated) ?? tile.running
                            const action = option.modelData
                            dock.openMenuIndex = -1
                            desktop.perform(action, target)
                          }
                        }
                      }
                    }
                    Rectangle {
                      visible: tile.windows.length > 0
                      width: parent.width
                      height: visible ? 1 : 0
                      color: Theme.border
                    }
                    Repeater {
                      model: tile.windows
                      Rectangle {
                        required property var modelData
                        width: menuRows.width
                        height: 32
                        radius: 7
                        color: focusArea.containsMouse ? Theme.hover : "transparent"
                        Text {
                          anchors.fill: parent
                          anchors.leftMargin: 10
                          anchors.rightMargin: 10
                          verticalAlignment: Text.AlignVCenter
                          textFormat: Text.PlainText
                          color: Theme.text
                          font.family: Theme.font
                          font.pixelSize: 13
                          text: "Focus “" + (parent.modelData.title || tile.modelData[0]) + "”"
                          elide: Text.ElideRight
                        }
                        MouseArea {
                          id: focusArea
                          anchors.fill: parent
                          hoverEnabled: true
                          cursorShape: Qt.PointingHandCursor
                          onClicked: {
                            parent.modelData.wayland?.activate()
                            dock.openMenuIndex = -1
                          }
                        }
                      }
                    }
                  }
                }
              }
              Rectangle {
                visible: tile.modelData[3] === "trash"
                width: 1
                height: parent.height * 0.76
                anchors.verticalCenter: parent.verticalCenter
                color: "#68ffffff"
              }
              Image {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: tile.containsMouse ? -10 : -2
                width: dock.cell * 0.94
                height: width
                source: "file://" + Quickshell.env("HOME") + "/.local/share/desktop-themes/macos/icons/" + tile.modelData[1] + ".svg"
                sourceSize: Qt.size(128, 128)
                mipmap: true
                scale: tile.containsMouse ? 1.22 : 1
                Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 130 } }
              }
              Rectangle {
                visible: tile.windows.length > 0
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: 4
                height: 4
                radius: 2
                color: "white"
              }
            }
          }
        }
      }
    }
  }
}
