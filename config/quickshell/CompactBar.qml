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
  property Component menuStrip
  property Component menuContent
  readonly property bool hasMenus: menuStrip !== null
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
      color: bar.hasMenus && !bar.barOpaque ? Theme.glass : Theme.raised
      WlrLayershell.namespace: bar.barNamespace
      readonly property int activeId: Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? 1
      readonly property bool compact: width < 760

      property string control: ""
      property int menuOffset: 0
      onControlChanged: scroll.contentY = 0
      function toggle(name) {
        control = control === name ? "" : name
        if (control === "battery" && bar.status.hasSettings) bar.status.refreshPowerMode()
        if (["brightness", "controls"].includes(control) && bar.status.canSetNightlight) bar.status.refreshNightlight()
      }

      Loader {
        id: strip
        readonly property var owner: panel
        anchors.left: parent.left
        anchors.leftMargin: 10
        height: panel.height
        sourceComponent: bar.menuStrip
      }
      Row {
        anchors.left: bar.hasMenus ? undefined : parent.left
        anchors.horizontalCenter: bar.hasMenus ? parent.horizontalCenter : undefined
        anchors.leftMargin: bar.hasMenus ? 0 : 8
        visible: !bar.hasMenus || panel.width >= 660
        PaperLabel {
          visible: !bar.hasMenus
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
            font.bold: occupied
            required property int index
            readonly property int number: index + 1
            readonly property bool current: panel.activeId === number
            readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === number)
            readonly property bool occupied: (workspace?.toplevels.values.length ?? 0) > 0
            visible: current || (!panel.compact && (number <= 5 || !!workspace))
            width: 28
            text: current ? "" : String(number)
            Rectangle {
              anchors.centerIn: parent
              visible: parent.current
              width: 11
              height: 11
              radius: 3
              color: parent.occupied ? bar.ink : "transparent"
              border.color: bar.ink
              border.width: 2
            }
            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + number + " })")
          }
        }
      }

      PaperLabel {
        id: clockLabel
        height: 34
        color: panel.control === "calendar" ? Theme.accent : bar.ink
        font.pixelSize: 14
        font.letterSpacing: 0
        font.bold: !bar.hasMenus
        anchors.horizontalCenter: bar.hasMenus ? undefined : parent.horizontalCenter
        anchors.right: bar.hasMenus ? parent.right : undefined
        anchors.rightMargin: bar.hasMenus ? 12 : 0
        width: panel.compact ? 64 : bar.hasMenus ? 145 : 184
        text: Qt.formatDateTime(bar.status.currentDate, panel.compact ? "HH:mm" : bar.hasMenus ? "ddd MMM d  HH:mm" : "dddd HH:mm")
        onClicked: panel.toggle("calendar")
      }

      Row {
        anchors.right: parent.right
        anchors.rightMargin: bar.hasMenus ? clockLabel.width + 14 : 10
        Repeater {
          model: bar.hasMenus ? ["battery", "brightness", "audio", "wifi", "search", "controls"]
                              : ["battery", "brightness", "audio", "wifi"]
          PaperLabel {
            required property string modelData
            visible: (modelData !== "battery" || bar.status.battery !== "")
              && (!bar.hasMenus || panel.width >= 500 || ["wifi", "controls"].includes(modelData))
            width: 32
            height: panel.height
            font.family: Theme.symbols
            font.pixelSize: 15
            font.letterSpacing: 0
            color: panel.control === modelData ? Theme.accent : bar.ink
            text: {
              if (modelData === "search") return ""
              if (modelData === "controls") return "󰒓"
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
            onClicked: {
              if (modelData === "search") {
                panel.control = ""
                Quickshell.execDetached(["qs", "ipc", "call", "desktop", "launcher"])
              } else panel.toggle(modelData)
            }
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
        readonly property bool calendarOpen: !bar.hasMenus && panel.control === "calendar"
        readonly property bool menuOpen: panel.control.startsWith("menu-")
        anchors { top: true; left: popup.menuOpen; right: !popup.calendarOpen && !popup.menuOpen }
        exclusionMode: ExclusionMode.Ignore
        margins { top: panel.height + 6; left: popup.menuOpen ? Math.min(panel.width - popup.implicitWidth, 10 + panel.menuOffset) : 0; right: popup.calendarOpen || popup.menuOpen ? 0 : 10 }
        WlrLayershell.namespace: bar.controlsNamespace
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        color: "transparent"
        implicitWidth: Math.min(panel.width - 20, panel.control === "wifi" ? 416 : 280)
        implicitHeight: Math.min(460, panel.screen.height - 60, content.implicitHeight + 32)
        Rectangle {
          anchors.fill: parent
          radius: Theme.radius
          color: Theme.raised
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
                visible: panel.control === "calendar"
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
              Loader {
                readonly property var owner: panel
                width: parent.width
                active: popup.menuOpen
                visible: active
                sourceComponent: bar.menuContent
              }
              BatteryMenu {
                visible: panel.control === "battery"
                desktop: bar.status
              }
              VolumeMenu {
                visible: panel.control === "audio" || panel.control === "controls"
                audio: bar.audio
              }
              BrightnessMenu {
                visible: ["brightness", "controls"].includes(panel.control) && (desktop.brightness !== "" || desktop.canSetNightlight)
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
                visible: active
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
