import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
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
  menuStrip: Component {
    Row {
      id: strip
      readonly property var panel: parent.owner
      Repeater {
        model: ["", desktop.appName, "File", "Go", "View"]
        Rectangle {
          required property int index
          required property string modelData
          visible: index === 0 || (index === 1 && strip.panel.width >= 500) || strip.panel.width >= 920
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
            font.pixelSize: parent.index === 0 ? 18 : 14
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
