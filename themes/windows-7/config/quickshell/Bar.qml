import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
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
          GradientStop { position: 0.0; color: "#e8d7eaff" }
          GradientStop { position: 0.12; color: "#d9607ea2" }
          GradientStop { position: 0.52; color: "#d02a4265" }
          GradientStop { position: 1.0; color: "#ed182d4f" }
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
        spacing: 8
        Item {
          width: 52
          height: 44
          Rectangle {
            anchors.centerIn: parent
            width: 42
            height: 42
            radius: 21
            gradient: Gradient {
              GradientStop { position: 0.0; color: "#ee8bd4ff" }
              GradientStop { position: 0.38; color: "#ec2878c5" }
              GradientStop { position: 0.68; color: "#f50d4b9b" }
              GradientStop { position: 1.0; color: "#f006326e" }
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
            width: 39
            height: 39
            source: "file://" + Quickshell.env("HOME") + "/.local/share/desktop-themes/windows-7/flag.svg"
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
            readonly property var windows: Hyprland.toplevels.values.filter(w => w.wayland && w.workspace?.id > 0 && w.wayland.appId === modelData[1])
            readonly property var running: windows.find(w => w.activated) ?? windows[0]
            width: 48
            height: 38
            radius: 5
            color: hit.containsMouse ? "#604c83b7" : running ? "#53426b9e" : "transparent"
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
              visible: pin.windows.length > 0
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 2
              width: 5
              height: 3
              radius: 2
              color: "#d8f7ff"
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
                if (pin.running?.wayland) pin.running.wayland.activate()
                else Quickshell.execDetached([pin.modelData[2]])
              }
            }
          }
        }
        Repeater {
          id: tasks
          model: Hyprland.toplevels.values.filter(w => w.wayland && w.workspace?.id > 0
            && !shell.pins.some(pin => pin[1] === w.wayland.appId))
            .slice(0, Math.max(0, Math.floor((taskbar.width - 580) / 60)))
          Rectangle {
            required property var modelData
            width: Math.min(160, (taskbar.width - 580) / Math.max(1, tasks.count) - 8)
            height: 36
            radius: 5
            color: modelData.activated ? "#69527db4" : taskMouse.containsMouse ? "#504c83b7" : "#28406086"
            border.width: modelData.activated ? 1 : 0
            border.color: "#addcf5ff"
            Text {
              id: title
              anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 8; verticalCenter: parent.verticalCenter }
              text: modelData.title || modelData.wayland.appId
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
              onClicked: modelData.wayland?.activate()
            }
          }
        }
      }

      Row {
        visible: taskbar.width >= 640
        anchors { right: indicators.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
        Repeater {
          model: 5
          Rectangle {
            required property int index
            readonly property var space: Hyprland.workspaces.values.find(w => w.id === index + 1)
            width: 23
            height: 26
            radius: 3
            color: Hyprland.monitorFor(taskbar.screen)?.activeWorkspace?.id === index + 1 ? "#66bfeaff" : "transparent"
            Text {
              anchors.centerIn: parent
              text: parent.index + 1
              color: "white"
              font.bold: (parent.space?.toplevels.values.length ?? 0) > 0
              font.pixelSize: 13
            }
            MouseArea {
              anchors.fill: parent
              onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + (parent.index + 1) + " })")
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
