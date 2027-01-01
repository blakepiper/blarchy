import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Wayland

Scope {
  id: bar
  required property DesktopStatus status
  required property bool barHidden
  required property bool barOpaque
  readonly property color ink: "#e6d8ba"
  readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

  function settings(page) {
    Quickshell.execDetached(["qs", "ipc", "call", "desktop", "settings", page])
  }

  Variants {
    model: bar.barHidden ? [] : Quickshell.screens
    PanelWindow {
      id: panel
      required property var modelData
      screen: modelData
      anchors { top: true; left: true; right: true }
      implicitHeight: 34
      color: "#11221c"
      WlrLayershell.namespace: "desktop-jade-bar"
      readonly property int activeId: Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? 1
      readonly property bool compact: width < 760

      Row {
        anchors.left: parent.left
        anchors.leftMargin: 8
        PaperLabel {
          height: 34
          color: bar.ink
          font.pixelSize: 14
          font.letterSpacing: 0
          width: 32
          font.family: Theme.symbols
          text: ""
          onClicked: Quickshell.execDetached(["qs", "ipc", "call", "desktop", "launcher"])
        }
        Repeater {
          model: 10
          PaperLabel {
            height: 34
            color: bar.ink
            font.pixelSize: 14
            font.letterSpacing: 0
            font.bold: true
            required property int index
            readonly property int number: index + 1
            readonly property bool current: panel.activeId === number
            visible: current || (!panel.compact && (number <= 5 || Hyprland.workspaces.values.some(w => w.id === number)))
            width: 28
            text: current ? "" : String(number)
            Rectangle {
              anchors.centerIn: parent
              visible: parent.current
              width: 11
              height: 11
              radius: 3
              color: bar.ink
            }
            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + number + " })")
          }
        }
      }

      PaperLabel {
        height: 34
        color: bar.ink
        font.pixelSize: 14
        font.letterSpacing: 0
        font.bold: true
        anchors.horizontalCenter: parent.horizontalCenter
        width: panel.compact ? 64 : 184
        text: Qt.formatDateTime(bar.status.currentDate, panel.compact ? "HH:mm" : "dddd HH:mm")
        onClicked: bar.settings("timezone")
      }

      Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        PaperLabel {
          height: 34
          color: bar.ink
          font.pixelSize: 14
          font.letterSpacing: 0
          width: 32
          font.family: Theme.symbols
          text: "󰍃"
          visible: panel.width > 450
          onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/control-menu"])
        }
        Item { width: panel.compact ? 0 : 14; height: 1 }
        PaperLabel {
          height: 34
          color: bar.ink
          font.pixelSize: 14
          font.letterSpacing: 0
          width: 32
          font.family: Theme.symbols
          visible: panel.width > 420
          text: Networking.devices.values.some(d => d.connected) ? "󰤨" : "󰤮"
          onClicked: bar.settings("network")
        }
        PaperLabel {
          height: 34
          color: bar.ink
          font.pixelSize: 14
          font.letterSpacing: 0
          width: 32
          font.family: Theme.symbols
          visible: panel.width > 500
          text: Bluetooth.defaultAdapter?.enabled ? "" : "󰂲"
          onClicked: bar.settings("bluetooth")
        }
        PaperLabel {
          height: 34
          color: bar.ink
          font.pixelSize: 14
          font.letterSpacing: 0
          width: 32
          font.family: Theme.symbols
          text: !bar.audio || bar.audio.muted || !bar.audio.volume ? "󰝟" : bar.audio.volume < 0.5 ? "" : ""
          onClicked: bar.settings("audio")
          WheelHandler {
            onWheel: event => {
              if (bar.audio) bar.audio.volume = Math.max(0, Math.min(1, bar.audio.volume + Math.sign(event.angleDelta.y) * 0.05))
            }
          }
        }
        PaperLabel {
          height: 34
          color: bar.ink
          font.pixelSize: 14
          font.letterSpacing: 0
          width: 32
          font.family: Theme.symbols
          text: ""
          onClicked: bar.settings("display")
          WheelHandler {
            onWheel: event => {
              if (bar.status.canSetBrightness) bar.status.stepBrightness(event.angleDelta.y > 0 ? "5%+" : "5%-")
            }
          }
        }
      }
    }
  }
}
