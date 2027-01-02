import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Wayland

Scope {
  id: bar
  required property DesktopStatus status
  required property bool barHidden
  required property bool barOpaque
  property var counters: ({})
  readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
  Process {
    running: !bar.barHidden
    command: [Quickshell.env("HOME") + "/.local/bin/system-info", "--brief"]
    stdout: SplitParser { onRead: data => bar.counters = JSON.parse(data) }
  }
  Process { id: action }
  function settings(page) {
    action.exec([Quickshell.env("HOME") + "/.local/bin/desktop-settings", "--page", page])
  }

  Variants {
    model: Quickshell.screens
    PaperMotion {
      required property var modelData
      screen: modelData
      topInset: bar.barHidden ? 0 : 30
    }
  }

  Variants {
    model: bar.barHidden ? [] : Quickshell.screens
    PanelWindow {
      id: panel
      required property var modelData
      screen: modelData
      anchors { top: true; left: true; right: true }
      margins.left: 12
      margins.right: 12
      implicitHeight: 30
      color: "transparent"
      WlrLayershell.namespace: "desktop-paper-bar"
      readonly property int activeId: Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? 1
      readonly property bool narrow: width < 740

      property string control: ""
      function toggle(name) {
        control = control === name ? "" : name
        if (control === "battery" && bar.status.hasSettings) bar.status.refreshPowerMode()
        if (control === "brightness" && bar.status.canSetNightlight) bar.status.refreshNightlight()
      }

      // Keep the torn lip and tape still between telemetry updates.
      Canvas {
        anchors.fill: parent
        opacity: bar.barOpaque ? 1 : 0.95
        onWidthChanged: requestPaint()
        onPaint: {
          const c = getContext("2d")
          c.clearRect(0, 0, width, height)
          let seed = 47
          function grain() { seed = (seed * 16807) % 2147483647; return seed / 2147483647 }
          c.fillStyle = "#595c44"
          c.fillRect(0, 0, width, height)
          c.fillStyle = "#edece0"
          for (let x = 0; x < width; ++x) {
            c.fillRect(x, 0, 1, 0.5 + grain() * 1.6)
            c.fillRect(x, height - 0.6 - grain() * 1.8, 1, 3)
            if (grain() < 0.09) c.fillRect(x, grain() * height, 0.8, 0.8)
          }
          for (let y = 4; y < height - 4; ++y) {
            c.fillStyle = "#aaa98a"
            const tear = Math.abs(y % 7 - 3) + grain()
            c.fillRect(5 + tear, y, 20, 1)
            c.fillRect(width - 25 - tear, y, 20, 1)
          }
          c.fillStyle = "#ddd7b3"
          for (let i = 0; i < 11; ++i) {
            const x = 10 + grain() * 13
            c.fillRect(x, grain() * 16 + 4, 0.7, grain() * 7)
          }
        }
      }
      MouseArea {
        x: 4; width: 26; height: parent.height
        onClicked: action.exec(["qs", "ipc", "call", "desktop", "launcher"])
      }
      Row {
        anchors.left: parent.left
        anchors.leftMargin: 34
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
          model: 10
          PaperLabel {
            required property int index
            readonly property int number: index + 1
            width: panel.narrow ? 22 : 31
            text: panel.activeId === number ? "[" + number + "]" : String(number)
            readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === number)
            font.bold: (workspace?.toplevels.values.length ?? 0) > 0
            visible: number === panel.activeId || (readouts.x > 54 + 10 * width && (number <= 5 || !!workspace))
            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + number + " })")
          }
        }
      }
      Row {
        id: readouts
        anchors.right: parent.right
        anchors.rightMargin: 38
        anchors.verticalCenter: parent.verticalCenter
        spacing: panel.narrow ? 7 : 15
        PaperLabel {
          visible: panel.width > 1020
          text: "c " + (bar.counters.cpu ?? "–") + "%  m " + (bar.counters.memory ?? "–") + "M"
          onClicked: bar.settings("about")
        }
        PaperLabel {
          id: battery
          visible: bar.status.battery !== ""
          text: "b " + bar.status.battery + "%"
          font.bold: panel.control === "battery"
          onClicked: panel.toggle("battery")
        }
        PaperLabel {
          id: brightness
          visible: bar.status.brightness !== "" || bar.status.canSetNightlight
          text: bar.status.brightness !== "" ? "br " + bar.status.brightness + "%" : "night"
          font.bold: panel.control === "brightness"
          onClicked: panel.toggle("brightness")
          WheelHandler {
            onWheel: event => {
              if (bar.status.canSetBrightness) bar.status.stepBrightness(event.angleDelta.y > 0 ? "5%+" : "5%-")
            }
          }
        }
        PaperLabel {
          id: volume
          visible: !!bar.audio
          text: "v " + (bar.audio?.muted ? "off" : Math.round((bar.audio?.volume ?? 0) * 100) + "%")
          font.bold: panel.control === "volume"
          onClicked: panel.toggle("volume")
          WheelHandler {
            onWheel: event => {
              if (bar.audio) bar.audio.volume = Math.max(0, Math.min(1, bar.audio.volume + Math.sign(event.angleDelta.y) * 0.05))
            }
          }
        }
        PaperLabel {
          visible: panel.width >= 400
          text: Qt.formatDateTime(bar.status.currentDate, panel.narrow ? "HHmm" : "yyyy-MM-dd  HHmm")
          onClicked: bar.settings("timezone")
        }
      }
      MouseArea {
        anchors.right: parent.right
        width: 30; height: parent.height
        onClicked: action.exec([Quickshell.env("HOME") + "/.local/bin/control-menu"])
      }

      HyprlandFocusGrab {
        active: popup.visible
        windows: [panel, popup]
        onCleared: panel.control = ""
      }
      PanelWindow {
        id: popup
        readonly property var trigger: panel.control === "battery" ? battery
          : panel.control === "brightness" ? brightness : volume
        screen: panel.screen
        visible: panel.control !== "" && trigger.visible
        anchors { top: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        margins.top: panel.height + 6
        margins.right: panel.margins.right + Math.max(0, Math.min(panel.width - implicitWidth,
          panel.width - readouts.x - trigger.x - trigger.width / 2 - implicitWidth / 2))
        WlrLayershell.namespace: "desktop-paper-controls"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        color: "transparent"
        implicitWidth: Math.min(288, panel.width)
        implicitHeight: menus.implicitHeight + 40
        Rectangle {
          anchors.fill: parent
          color: Theme.surface
          border.width: 4
          border.color: Theme.glass
          focus: true
          Keys.onEscapePressed: panel.control = ""
          Column {
            id: menus
            x: 20
            y: 20
            width: parent.width - 40
            BatteryMenu {
              visible: panel.control === "battery"
              desktop: bar.status
            }
            BrightnessMenu {
              visible: panel.control === "brightness"
              desktop: bar.status
            }
            VolumeMenu {
              visible: panel.control === "volume"
              audio: bar.audio
            }
          }
        }
      }
    }
  }
}
