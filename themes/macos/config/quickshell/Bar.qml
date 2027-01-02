import QtQuick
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
    ["Terminal", "com.mitchellh.ghostty", "com.mitchellh.ghostty", "terminal"],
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
  readonly property var menus: [
    [["About This Computer", "about"], ["System Settings…", "display"], ["Session…", "session"]],
    [["Applications", "launcher"], ["Appearance", "themes"], ["Keyboard Shortcuts", "shortcuts"]],
    [["New Files Window", "files"], ["New Terminal", "terminal"], ["Calculator", "calculator"]],
    [["Home", "files"], ["Documents", "Documents"], ["Downloads", "Downloads"], ["Trash", "trash"]],
    [["Displays", "display"], ["Themes", "themes"], ["Wallpaper", "wallpaper"]]
  ]
  function run(action) {
    if (action.startsWith("https://")) {
      Quickshell.execDetached(["chromium", "--app=" + action])
      return
    }
    const commands = {
      launcher: ["qs", "ipc", "call", "desktop", "launcher"],
      session: [localBin + "control-menu"],
      files: ["nautilus", "--new-window"],
      terminal: ["ghostty"],
      calculator: ["gnome-calculator"],
      firefox: ["firefox"],
      Documents: ["nautilus", Quickshell.env("HOME") + "/Documents"],
      Downloads: ["nautilus", Quickshell.env("HOME") + "/Downloads"],
      trash: ["nautilus", "trash:///"]
    }
    Quickshell.execDetached(commands[action] ?? [localBin + "desktop-settings", "--page", action])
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
            } else indicators.panel.toggle(modelData)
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
            Text {
              visible: !button.clock && !button.battery && button.modelData !== "controls"
              anchors.verticalCenter: parent.verticalCenter
              color: desktop.ink
              font.family: Theme.symbols
              font.pixelSize: 16
              text: {
                if (button.modelData === "bluetooth") return Bluetooth.defaultAdapter?.enabled ? "" : "󰂲"
                if (button.modelData === "wifi")
                  return Networking.devices.values.some(d => d.type === DeviceType.Wifi && d.connected) ? "" : "󰤮"
                if (button.modelData === "search") return ""
                if (!desktop.audio || desktop.audio.muted || !desktop.audio.volume) return "󰝟"
                return desktop.audio.volume < 0.5 ? "" : ""
              }
            }
            Item {
              visible: button.battery
              anchors.verticalCenter: parent.verticalCenter
              width: 21
              height: 12
              Rectangle {
                width: 19
                height: 12
                radius: 3
                border.color: "#ceffffff"
                color: "transparent"
                Rectangle {
                  x: 2
                  y: 2
                  height: 8
                  width: 15 * Number(desktop.status.battery) / 100
                  radius: 1.5
                  color: desktop.status.batteryStatus === "Charging" ? "#59df79"
                    : Number(desktop.status.battery) < 15 ? "#ff6961" : desktop.ink
                }
                Text {
                  visible: desktop.status.batteryStatus === "Charging"
                  anchors.centerIn: parent
                  font.family: Theme.symbols
                  font.pixelSize: 12
                  text: ""
                  color: "white"
                  style: Text.Outline
                  styleColor: "#66333333"
                }
              }
              Rectangle { x: 20; y: 4; width: 1; height: 4; color: desktop.ink }
            }
            Column {
              visible: button.modelData === "controls"
              anchors.verticalCenter: parent.verticalCenter
              spacing: 2
              Repeater {
                model: 2
                Rectangle {
                  required property int index
                  width: 16
                  height: 6
                  radius: 3
                  color: index ? desktop.ink : "transparent"
                  border.color: desktop.ink
                  Rectangle {
                    x: parent.index ? 10 : 2
                    y: 1
                    width: 4
                    height: 4
                    radius: 2
                    color: parent.index ? Theme.surface : desktop.ink
                  }
                }
              }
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
        model: ["", desktop.appName, "File", "Go", "View"]
        Rectangle {
          required property int index
          required property string modelData
          visible: index === 0 || (index === 1 && strip.panel.width >= 500) || strip.panel.width >= 1080
          width: Math.min(136, label.implicitWidth + 20)
          height: 30
          y: 2
          radius: 7
          color: strip.panel.control === "menu-" + index || hit.containsMouse ? Theme.selected : "transparent"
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
      spacing: 4
      Repeater {
        model: desktop.menus[Number(menu.panel.control.slice(5))] ?? []
        ShellButton {
          required property var modelData
          width: menu.width
          text: modelData[0]
          onClicked: {
            const action = modelData[1]
            desktop.run(action)
            menu.panel.control = ""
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
              width: dock.cell
              height: dock.cell
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              readonly property var running: Hyprland.toplevels.values.find(w =>
                w.workspace?.id > 0 && desktop.matches(modelData, w.wayland?.appId))
              onClicked: {
                if (running?.wayland) running.wayland.activate()
                else desktop.run(modelData[3])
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
                visible: !!tile.running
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
