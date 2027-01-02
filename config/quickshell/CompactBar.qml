import QtQuick
import Quickshell
import QtQuick.Controls
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Wayland

Scope {
  id: bar
  required property DesktopStatus status
  required property bool barHidden
  required property bool barOpaque
  required property color ink
  required property string barNamespace
  required property string controlsNamespace
  readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

  Variants {
    model: bar.barHidden ? [] : Quickshell.screens
    PanelWindow {
      id: panel
      required property var modelData
      screen: modelData
      anchors { top: true; left: true; right: true }
      implicitHeight: 34
      color: Theme.raised
      WlrLayershell.namespace: bar.barNamespace
      readonly property int activeId: Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? 1
      readonly property bool compact: width < 760

      Row {
        anchors.left: parent.left
        anchors.leftMargin: 8
        PaperLabel {
          width: 32
          height: panel.height
          font.family: Theme.symbols
          font.pixelSize: 18
          font.letterSpacing: 0
          color: Theme.accent
          text: ""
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
            readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === number)
            visible: current || (!panel.compact && (number <= 5 || !!workspace))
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
            Rectangle {
              visible: (parent.workspace?.toplevels.values.length ?? 0) > 0
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 3
              width: 4
              height: 4
              radius: 2
              color: Theme.accent
            }
            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + number + " })")
          }
        }
      }

      PaperLabel {
        height: 34
        color: panel.control === "calendar" ? Theme.accent : bar.ink
        font.pixelSize: 14
        font.letterSpacing: 0
        font.bold: true
        anchors.horizontalCenter: parent.horizontalCenter
        width: panel.compact ? 64 : 184
        text: Qt.formatDateTime(bar.status.currentDate, panel.compact ? "HH:mm" : "dddd HH:mm")
        onClicked: panel.toggle("calendar")
      }

      property string control: ""
      onControlChanged: scroll.contentY = 0
      function toggle(name) {
        control = control === name ? "" : name
        if (control === "battery" && bar.status.hasSettings) bar.status.refreshPowerMode()
        if (control === "brightness" && bar.status.canSetNightlight) bar.status.refreshNightlight()
      }

      Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        Repeater {
          model: ["battery", "brightness", "audio", "wifi"]
          PaperLabel {
            required property string modelData
            visible: modelData !== "battery" || bar.status.battery !== ""
            width: 32
            height: panel.height
            font.family: Theme.symbols
            font.pixelSize: 15
            font.letterSpacing: 0
            color: panel.control === modelData ? Theme.accent : bar.ink
            text: {
              if (modelData === "battery") {
                if (bar.status.batteryStatus === "Charging") return ""
                const level = Math.max(0, Math.min(4, Math.round(Number(bar.status.battery) / 25)))
                return ["", "", "", "", ""][level]
              }
              if (modelData === "brightness") return ""
              if (modelData === "wifi")
                return Networking.devices.values.some(d => d.type === DeviceType.Wifi && d.connected) ? "󰤨" : "󰤮"
              if (!bar.audio || bar.audio.muted || !bar.audio.volume) return "󰝟"
              return bar.audio.volume < 0.5 ? "" : ""
            }
            Item {
              id: sun
              visible: modelData === "brightness"
              anchors.centerIn: parent
              width: 16
              height: 16
              readonly property color ink: parent.color
              Rectangle {
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: 4
                color: sun.ink
              }
              Repeater {
                model: sun.visible ? 8 : 0
                Item {
                  required property int index
                  anchors.fill: parent
                  rotation: index * 45
                  Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 2
                    height: 3
                    radius: 1
                    color: sun.ink
                  }
                }
              }
            }
            onClicked: panel.toggle(modelData)
            WheelHandler {
              onWheel: event => {
                const delta = Math.sign(event.angleDelta.y)
                if (modelData === "brightness" && bar.status.canSetBrightness)
                  bar.status.stepBrightness(delta > 0 ? "5%+" : "5%-")
                if (modelData === "audio" && bar.audio)
                  bar.audio.volume = Math.max(0, Math.min(1, bar.audio.volume + delta * 0.05))
              }
            }
          }
        }
      }

      HyprlandFocusGrab {
        active: popup.visible
        windows: [panel, popup]
        onCleared: panel.control = ""
      }
      PanelWindow {
        id: popup
        screen: panel.screen
        visible: panel.control !== ""
        readonly property bool calendarOpen: panel.control === "calendar"
        anchors { top: true; right: !popup.calendarOpen }
        exclusionMode: ExclusionMode.Ignore
        margins { top: panel.height + 6; right: popup.calendarOpen ? 0 : 10 }
        WlrLayershell.namespace: bar.controlsNamespace
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        color: "transparent"
        implicitWidth: Math.min(panel.width - 20, panel.control === "wifi" ? 416 : 280)
        implicitHeight: Math.min(460, panel.screen.height - 60, content.implicitHeight + 32)
        Rectangle {
          anchors.fill: parent
          radius: Theme.radius
          color: panel.color
          border.color: Theme.border
          focus: true
          Keys.onEscapePressed: panel.control = ""
          Flickable {
            id: scroll
            anchors.fill: parent
            anchors.margins: 16
            clip: true
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            Column {
              id: content
              width: parent.width
              Column {
                id: calendar
                visible: popup.calendarOpen
                width: parent.width
                spacing: 8
                property date month: new Date()
                readonly property date today: bar.status.currentDate
                onVisibleChanged: if (visible) changeMonth(0)
                function changeMonth(offset) {
                  const base = offset === 0 ? today : month
                  month = new Date(base.getFullYear(), base.getMonth() + offset, 1)
                }
                Row {
                  width: parent.width
                  Repeater {
                    model: [-1, 0, 1]
                    PaperLabel {
                      required property int modelData
                      width: modelData === 0 ? calendar.width - 56 : 28
                      text: modelData === 0 ? Qt.formatDate(calendar.month, "MMMM yyyy") : modelData < 0 ? "‹" : "›"
                      color: modelData === 0 ? bar.ink : Theme.accent
                      font.pixelSize: modelData === 0 ? 14 : 22
                      font.bold: true
                      font.letterSpacing: 0
                      onClicked: calendar.changeMonth(modelData)
                    }
                  }
                }
                Grid {
                  columns: 7
                  Repeater {
                    model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                    Text {
                      required property string modelData
                      width: calendar.width / 7
                      height: 22
                      horizontalAlignment: Text.AlignHCenter
                      text: modelData
                      color: Theme.secondary
                      font.family: Theme.font
                      font.pixelSize: 12
                    }
                  }
                  Repeater {
                    model: 42
                    Rectangle {
                      required property int index
                      readonly property date dateValue: new Date(calendar.month.getFullYear(),
                        calendar.month.getMonth(), index + 1 - calendar.month.getDay())
                      readonly property bool current: dateValue.getMonth() === calendar.month.getMonth() && dateValue.toDateString() === calendar.today.toDateString()
                      width: calendar.width / 7
                      height: 30
                      radius: Theme.radius
                      color: current ? Theme.accent : "transparent"
                      Text {
                        anchors.centerIn: parent
                        text: parent.dateValue.getMonth() === calendar.month.getMonth() ? parent.dateValue.getDate() : ""
                        color: parent.current ? Theme.surface : bar.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                      }
                    }
                  }
                }
              }
              BatteryMenu {
                visible: panel.control === "battery"
                desktop: bar.status
              }
              VolumeMenu {
                visible: panel.control === "audio"
                audio: bar.audio
              }
              BrightnessMenu {
                visible: panel.control === "brightness" && (desktop.brightness !== "" || desktop.canSetNightlight)
                desktop: bar.status
              }
              Text {
                visible: panel.control === "brightness" && bar.status.brightness === "" && !bar.status.canSetNightlight
                text: "Brightness unavailable"
                font.family: Theme.font
                color: bar.ink
              }
              Loader {
                width: parent.width
                active: panel.control === "wifi"
                sourceComponent: Component {
                  RadioPage { page: "network" }
                }
              }
            }
          }
        }
      }
    }
  }
}
