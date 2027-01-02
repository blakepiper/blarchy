import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Wayland

Scope {
  id: shell
  required property DesktopStatus status
  required property bool barHidden
  required property bool barOpaque
  readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
  // Special workspaces may be absent from the Wayland task list.
  property var minimized: []
  readonly property var tasksByWindow: Hyprland.toplevels.values
    .filter(w => w.wayland && w.workspace?.id > 0).concat(minimized)
  Process {
    id: clients
    command: ["hyprctl", "-j", "clients"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        if (!text.trim()) return
        shell.minimized = JSON.parse(text)
          .filter(w => w.workspace?.name === "special:aero-minimized")
          .map(w => ({ address: w.address, title: w.title, appId: w.class, minimized: true, activated: false }))
      }
    }
  }
  Timer {
    id: refresh
    interval: 60
    onTriggered: {
      if (clients.running) restart()
      else clients.running = true
    }
  }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (["movewindowv2", "closewindow"].includes(event.name)) refresh.restart()
    }
  }
  function activateTask(w) {
    if (!w.minimized) {
      w.wayland?.activate()
      return
    }
    const workspace = Hyprland.focusedWorkspace?.id
    if (/^0x[a-f0-9]+$/i.test(w.address) && workspace > 0) {
      Hyprland.dispatch('hl.dsp.window.move({window="' + w.address + '",workspace=' + workspace + '})')
    }
  }
  readonly property var pins: [
    ["Files", "org.gnome.Nautilus", "nautilus", "▣"],
    ["Firefox", "firefox", "firefox", "◉"],
    ["Ghostty", "com.mitchellh.ghostty", "ghostty", ">_"]
  ]
  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

  Variants {
    model: shell.barHidden ? [] : Quickshell.screens

    PanelWindow {
      id: taskbar
      required property var modelData
      screen: modelData
      anchors { left: true; right: true; bottom: true }
      implicitHeight: 48
      exclusiveZone: implicitHeight
      color: shell.barOpaque ? "#162d48" : "transparent"
      WlrLayershell.namespace: "desktop-aero-taskbar"
      property string control: ""
      HyprlandFocusGrab {
        active: taskbar.control !== "" || taskbar.calendarOpen
        windows: [taskbar, tray, calendar]
        onCleared: {
          taskbar.control = ""
          taskbar.calendarOpen = false
        }
      }
      property bool calendarOpen: false
      property date displayedMonth: new Date(new Date().getFullYear(), new Date().getMonth(), 1)

      Rectangle {
        anchors.fill: parent
        opacity: shell.barOpaque ? 1 : 0.92
        gradient: Gradient {
          GradientStop { position: 0.0; color: "#e0ecfaff" }
          GradientStop { position: 0.12; color: "#aa769abe" }
          GradientStop { position: 0.48; color: "#9867829a" }
          GradientStop { position: 0.5; color: "#a32a4265" }
          GradientStop { position: 1.0; color: "#cf182d4f" }
        }
        border.width: 1
        border.color: "#d8c8edff"
        Rectangle {
          anchors { top: parent.top; left: parent.left; right: parent.right }
          height: 1
          color: "#ffffff"
          opacity: 0.8
        }
      }

      Row {
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 3
        Item {
          width: 46
          height: 44
          Rectangle {
            anchors.centerIn: parent
            width: 42
            height: 42
            radius: 21
            gradient: Gradient {
              GradientStop { position: 0.0; color: "#fff9fdff" }
              GradientStop { position: 0.38; color: "#ffe0f4ff" }
              GradientStop { position: 0.68; color: "#ffacd7f0" }
              GradientStop { position: 1.0; color: "#ffecfaff" }
            }
            border.width: 2
            border.color: "#e6d9f5ff"
            Rectangle {
              anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 2; leftMargin: 4; rightMargin: 4 }
              height: parent.height * 0.38
              radius: height / 2
              color: "#68ffffff"
            }
          }
          Image {
            anchors.centerIn: parent
            width: 30
            height: 30
            source: "file:///usr/share/pixmaps/archlinux-logo.svg"
            sourceSize: Qt.size(96, 96)
            smooth: true
          }
          Rectangle {
            anchors.fill: parent
            radius: 22
            color: startMouse.pressed ? "#704a8bc4" : startMouse.containsMouse ? "#607fafff" : "transparent"
            border.color: startMouse.containsMouse ? "#d8f5ffff" : "transparent"
            border.width: 1
          }
          MouseArea {
            id: startMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Quickshell.execDetached(["qs", "ipc", "call", "desktop", "launcher"])
          }
        }
        Repeater {
          model: shell.pins
          Rectangle {
            id: pin
            required property var modelData
            required property int index
            readonly property var windows: shell.tasksByWindow.filter(w => (w.wayland?.appId ?? w.appId) === modelData[1])
            readonly property var running: windows.find(w => w.activated) ?? windows[0]
            width: 58
            height: 44
            radius: 5
            gradient: Gradient {
              GradientStop { position: 0; color: hit.containsMouse ? "#a4e6ffff" : pin.running ? "#72ffffff" : "transparent" }
              GradientStop { position: 0.48; color: pin.running ? "#49b8e4ff" : "transparent" }
              GradientStop { position: 0.5; color: pin.running ? "#40162e4b" : "transparent" }
              GradientStop { position: 1; color: hit.containsMouse ? "#bd68d5ff" : pin.running ? "#6874b1ec" : "transparent" }
            }
            border.width: running ? 1 : 0
            border.color: "#a7d9f4ff"
            Image {
              id: pinIcon
              anchors.centerIn: parent
              width: 27
              height: 27
              source: Quickshell.iconPath(pin.modelData[1], true)
              sourceSize: Qt.size(64, 64)
              smooth: true
              visible: status === Image.Ready
            }
            Text {
              anchors.centerIn: parent
              visible: pinIcon.status !== Image.Ready
              text: pin.modelData[3]
              color: "white"
              font.family: pin.index === 2 ? "monospace" : "Sans"
              font.pixelSize: pin.index === 2 ? 17 : 24
              font.bold: true
              style: Text.Outline
              styleColor: "#aa123052"
            }
            Rectangle {
              anchors.fill: parent
              anchors.margins: 2
              radius: 4
              visible: !!pin.running
              color: "transparent"
              border.color: "#50ffffff"
            }
            MouseArea {
              id: hit
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              ToolTip.visible: containsMouse
              ToolTip.delay: 500
              ToolTip.text: pin.modelData[0]
              onClicked: {
                if (pin.running) {
                  const next = pin.running.activated ? (pin.windows.indexOf(pin.running) + 1) % pin.windows.length : 0
                  shell.activateTask(pin.windows[next])
                }
                else Quickshell.execDetached([pin.modelData[2]])
              }
            }
          }
        }
        Repeater {
          id: tasks
          model: shell.tasksByWindow.filter(w => !shell.pins.some(pin => pin[1] === (w.wayland?.appId ?? w.appId)))
            .slice(0, Math.max(0, Math.floor((taskbar.width - 485) / 60)))
          Rectangle {
            required property var modelData
            width: Math.min(160, (taskbar.width - 485) / Math.max(1, tasks.count) - 8)
            height: 44
            radius: 5
            color: modelData.activated ? "#69527db4" : taskMouse.containsMouse ? "#504c83b7" : "#28406086"
            border.width: modelData.activated ? 1 : 0
            border.color: "#addcf5ff"
            Text {
              id: title
              anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 8; verticalCenter: parent.verticalCenter }
              text: modelData.title || modelData.wayland?.appId || modelData.appId
              color: "white"
              font.family: "Sans"
              font.pixelSize: 13
              elide: Text.ElideRight
            }
            MouseArea {
              id: taskMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: shell.activateTask(modelData)
            }
          }
        }
      }

      Row {
        id: indicators
        anchors { right: clock.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 10
        Repeater {
          model: ["wifi", "bluetooth", "brightness", "audio", "battery"]
          Text {
            required property string modelData
            visible: modelData !== "battery" || shell.status.battery !== ""
            color: "white"
            font.family: "Symbols Nerd Font Mono"
            font.pixelSize: 16
            text: {
              if (modelData === "brightness") return "󰃠"
              if (modelData === "wifi") return Networking.devices.values.some(d => d.type === DeviceType.Wifi && d.connected) ? "󰤨" : "󰤮"
              if (modelData === "bluetooth") return Bluetooth.defaultAdapter?.enabled ? "󰂯" : "󰂲"
              if (modelData === "battery") return shell.status.batteryStatus === "Charging" ? "" : "󰁹"
              return !shell.audio || shell.audio.muted || shell.audio.volume <= 0 ? "󰝟" : shell.audio.volume < 0.5 ? "" : ""
            }
            MouseArea {
              anchors.fill: parent
              anchors.margins: -6
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                taskbar.control = taskbar.control === modelData ? "" : modelData
                if (taskbar.control === "battery") shell.status.refreshPowerMode()
                if (taskbar.control === "brightness") shell.status.refreshNightlight()
                taskbar.calendarOpen = false
              }
              WheelHandler {
                enabled: modelData === "audio"
                onWheel: event => {
                  if (shell.audio) shell.audio.volume = Math.max(0, Math.min(1, shell.audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05)))
                }
              }
            }
          }
        }
      }

      Rectangle {
        id: clock
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        width: 82
        height: 40
        radius: 3
        color: clockHit.containsMouse ? "#406ea0ce" : "transparent"
        Column {
          anchors.centerIn: parent
          spacing: 1
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(shell.status.currentDate, "h:mm AP")
            color: "white"
            font.family: "Sans"
            font.pixelSize: 13
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(shell.status.currentDate, "M/d/yyyy")
            color: "white"
            font.family: "Sans"
            font.pixelSize: 11
          }
        }
        MouseArea {
          id: clockHit
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            taskbar.calendarOpen = !taskbar.calendarOpen
            taskbar.control = ""
          }
        }
      }

      PanelWindow {
        screen: taskbar.screen
        id: tray
        visible: taskbar.control !== ""
        readonly property bool radio: ["wifi", "bluetooth"].includes(taskbar.control)
        anchors { right: true; bottom: true }
        margins { right: 10; bottom: taskbar.height + 8 }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "desktop-aero-tray"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        color: "transparent"
        implicitWidth: Math.min(taskbar.width - 20, radio ? 416 : 280)
        implicitHeight: Math.min(taskbar.screen.height - 78, trayContent.implicitHeight + 28)
        Rectangle {
          anchors.fill: parent
          radius: 8
          color: "#f2244165"
          border.color: "#b9e6f8ff"
          focus: true
          Keys.onEscapePressed: taskbar.control = ""
          Flickable {
            anchors.fill: parent
            anchors.margins: 14
            clip: true
            contentHeight: trayContent.implicitHeight
            Column {
              id: trayContent
              width: parent.width
              VolumeMenu { audio: shell.audio; visible: taskbar.control === "audio" }
              BatteryMenu { desktop: shell.status; visible: taskbar.control === "battery" }
              BrightnessMenu { desktop: shell.status; visible: taskbar.control === "brightness" }
              Loader {
                width: parent.width
                active: tray.radio
                visible: active
                sourceComponent: taskbar.control === "wifi" ? wifiPage : bluetoothPage
                Component { id: wifiPage; RadioPage { page: "network" } }
                Component { id: bluetoothPage; RadioPage { page: "bluetooth" } }
              }
            }
          }
        }
      }

      PanelWindow {
        screen: taskbar.screen
        id: calendar
        visible: taskbar.calendarOpen
        anchors { right: true; bottom: true }
        margins { right: 10; bottom: taskbar.height + 8 }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "desktop-aero-calendar"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        color: "transparent"
        implicitWidth: 256
        implicitHeight: calendarContent.implicitHeight + 20
        Rectangle {
          anchors.fill: parent
          radius: 8
          color: "#f2244165"
          border.color: "#b9e6f8ff"
          Column {
            id: calendarContent
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8
            Row {
              width: parent.width
              Text {
                width: parent.width - 52
                text: Qt.formatDate(taskbar.displayedMonth, "MMMM yyyy")
                color: "white"
                font.pixelSize: 14
                font.bold: true
                verticalAlignment: Text.AlignVCenter
              }
              Repeater {
                model: ["‹", "›"]
                Text {
                  required property string modelData
                  width: 26
                  text: modelData
                  color: "white"
                  font.pixelSize: 22
                  horizontalAlignment: Text.AlignHCenter
                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: taskbar.displayedMonth = new Date(taskbar.displayedMonth.getFullYear(),
                      taskbar.displayedMonth.getMonth() + (parent.modelData === "‹" ? -1 : 1), 1)
                  }
                }
              }
            }
            Grid {
              width: parent.width
              columns: 7
              Repeater {
                model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                Text {
                  required property string modelData
                  width: calendarContent.width / 7
                  height: 22
                  text: modelData
                  color: "#c8e6f8"
                  font.pixelSize: 11
                  horizontalAlignment: Text.AlignHCenter
                  verticalAlignment: Text.AlignVCenter
                }
              }
              Repeater {
                model: 42
                Rectangle {
                  required property int index
                  readonly property int day: index - new Date(taskbar.displayedMonth.getFullYear(),
                    taskbar.displayedMonth.getMonth(), 1).getDay() + 1
                  readonly property int count: new Date(taskbar.displayedMonth.getFullYear(),
                    taskbar.displayedMonth.getMonth() + 1, 0).getDate()
                  width: calendarContent.width / 7
                  height: 24
                  radius: 3
                  color: day === shell.status.currentDate.getDate()
                    && taskbar.displayedMonth.getMonth() === shell.status.currentDate.getMonth()
                    && taskbar.displayedMonth.getFullYear() === shell.status.currentDate.getFullYear()
                    ? "#a44483c2" : "transparent"
                  Text {
                    anchors.centerIn: parent
                    text: parent.day > 0 && parent.day <= parent.count ? parent.day : ""
                    color: "white"
                    font.pixelSize: 12
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
