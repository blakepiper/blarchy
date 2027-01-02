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
  property var tasksByWindow: []
  property var details: ({})
  property string activeAddress: ""
  Process {
    id: clients
    command: ["hyprctl", "-j", "clients"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        if (!text.trim()) return
        const tasks = JSON.parse(text)
          .filter(w => w.mapped && (w.workspace?.id > 0 || w.workspace?.name === "special:aero-minimized"))
        shell.activeAddress = tasks.find(w => w.workspace.id > 0 && w.focusHistoryID === 0)?.address ?? ""
        // Title changes must not recreate the buttons or interrupt a click.
        const details = {}
        for (const w of tasks)
          details[w.address] = { title: w.title, minimized: w.workspace.name === "special:aero-minimized" }
        shell.details = details
        // Hyprland reorders clients when focus changes. Keep buttons in place.
        const previous = shell.tasksByWindow
        const order = new Map(previous.map((w, i) => [w.address, i]))
        tasks.sort((a, b) => (order.get(a.address) ?? previous.length) - (order.get(b.address) ?? previous.length))
        if (tasks.length !== previous.length || tasks.some((w, i) =>
            w.address !== previous[i].address || w.class !== previous[i].appId))
          shell.tasksByWindow = tasks.map(w => ({ address: w.address, appId: w.class }))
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
      if (["movewindow", "movewindowv2", "openwindow", "closewindow", "activewindowv2"].includes(event.name)) refresh.start()
    }
  }
  readonly property var pins: [
    { appId: "org.gnome.Nautilus", fallback: "▣" },
    { appId: "firefox", fallback: "◉" },
    { appId: "com.mitchellh.ghostty", fallback: ">_" }
  ]
  function clickApp(button, cycle) {
    // Only pass fixed pin IDs or validated addresses to the Lua evaluator.
    const key = button.pinned ? button.appId.toLowerCase() : "address:" + button.tasks[0].address
    if (!button.pinned && !/^address:0x[a-f0-9]+$/i.test(key)) return
    Quickshell.execDetached(["hyprctl", "eval", 'aero_app("' + key + '",' + cycle + ')'])
  }
  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

  Variants {
    model: shell.barHidden ? [] : Quickshell.screens

    PanelWindow {
      id: taskbar
      required property var modelData
      screen: modelData
      anchors { left: true; right: true; bottom: true }
      implicitHeight: 40
      exclusiveZone: implicitHeight
      color: shell.barOpaque ? "#162d48" : "transparent"
      WlrLayershell.namespace: "desktop-aero-taskbar"
      property string control: ""
      HyprlandFocusGrab {
        active: taskbar.control !== "" || taskbar.calendarOpen || picker.pinned
        windows: [taskbar, tray, calendar, picker]
        onCleared: {
          picker.dismiss()
          taskbar.control = ""
          taskbar.calendarOpen = false
        }
      }
      property bool calendarOpen: false
      onCalendarOpenChanged: if (calendarOpen) picker.dismiss()
      onControlChanged: if (control) picker.dismiss()
      property date displayedMonth: new Date(new Date().getFullYear(), new Date().getMonth(), 1)

      Rectangle {
        anchors.fill: parent
        opacity: shell.barOpaque ? 1 : 0.92
        gradient: Gradient {
          GradientStop { position: 0; color: "#e2b6d3ea" }
          GradientStop { position: 0.06; color: "#c4517593" }
          GradientStop { position: 0.46; color: "#b53c5770" }
          GradientStop { position: 0.49; color: "#c2122b43" }
          GradientStop { position: 1; color: "#bc274a63" }
        }
        clip: true
        Repeater {
          model: [0.16, 0.19, 0.65, 0.72]
          Rectangle {
            required property real modelData
            required property int index
            x: parent.width * modelData
            y: -80
            width: [14, 46, 72, 12][index]
            height: 210
            rotation: 32
            color: "#0affffff"
          }
        }
        Rectangle { width: parent.width; height: 1; color: "#cdffffff" }
        Rectangle { y: 1; width: parent.width; height: 1; color: "#76203950" }
      }

      Row {
        anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
        spacing: 2
        Item {
          width: 46
          height: 38
          Rectangle {
            anchors.centerIn: parent
            width: 37
            height: 37
            radius: 19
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
            width: 27
            height: 27
            source: "file:///usr/share/pixmaps/archlinux-logo.svg"
            sourceSize: Qt.size(96, 96)
            smooth: true
          }
          Rectangle {
            anchors.centerIn: parent
            width: 37
            height: 37
            radius: 19
            color: startMouse.pressed ? "#704a8bc4" : startMouse.containsMouse ? "#607fafff" : "transparent"
            border.color: startMouse.containsMouse ? "#d8f5ffff" : "transparent"
            border.width: 1
          }
          MouseArea {
            id: startMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              picker.dismiss()
              Quickshell.execDetached(["qs", "ipc", "call", "desktop", "launcher"])
            }
          }
        }
        ListView {
          id: taskList
          onContentXChanged: if (picker) picker.dismiss()
          onModelChanged: if (picker) picker.dismiss()
          width: Math.max(0, indicators.x - 72)
          height: 38
          orientation: ListView.Horizontal
          spacing: 2
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          model: {
            const groups = new Map()
            for (const pin of shell.pins)
              groups.set(pin.appId.toLowerCase(), { appId: pin.appId, fallback: pin.fallback, pinned: true, tasks: [] })
            for (const task of shell.tasksByWindow) {
              const key = task.appId.toLowerCase() || task.address
              if (!groups.has(key))
                groups.set(key, { appId: task.appId, fallback: "▣", pinned: false, tasks: [] })
              groups.get(key).tasks.push(task)
            }
            return Array.from(groups.values())
          }
          delegate: Rectangle {
            id: pin
            required property var modelData
            readonly property bool running: modelData.tasks.length > 0
            readonly property bool grouped: modelData.tasks.length > 1
            width: 59
            height: 38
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
              width: 30
              height: 30
              source: Quickshell.iconPath(DesktopEntries.byId(pin.modelData.appId)?.icon || pin.modelData.appId, true)
              sourceSize: Qt.size(64, 64)
              smooth: true
              visible: status === Image.Ready
            }
            Text {
              anchors.centerIn: parent
              visible: pinIcon.status !== Image.Ready
              text: pin.modelData.fallback
              color: "white"
              font.family: pin.modelData.fallback === ">_" ? "monospace" : "Sans"
              font.pixelSize: pin.modelData.fallback === ">_" ? 17 : 24
              font.bold: true
              style: Text.Outline
              styleColor: "#aa123052"
            }
            Rectangle {
              anchors.fill: parent
              anchors.margins: 2
              radius: 4
              visible: pin.running
              color: "transparent"
              border.color: "#50ffffff"
            }
            Rectangle {
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 2
              width: parent.width - 9
              height: 3
              radius: 2
              visible: pin.modelData.tasks.some(w => w.address === shell.activeAddress) || hit.containsMouse
              color: hit.containsMouse ? "#b9f7ff" : "#8ac9f7"
            }
            Rectangle {
              visible: pin.grouped
              anchors { right: parent.right; top: parent.top; margins: 2 }
              width: Math.max(16, countLabel.implicitWidth + 6)
              height: 16
              radius: 8
              color: "#184068"
              border.color: "#bde8ff"
              Text {
                id: countLabel
                anchors.centerIn: parent
                text: pin.modelData.tasks.length
                color: "white"
                font.pixelSize: 11
                font.bold: true
              }
            }
            Timer {
              id: hoverDelay
              interval: 350
              onTriggered: if (!picker.pinned && !taskbar.control && !taskbar.calendarOpen) picker.showGroup(pin, false)
            }
            MouseArea {
              id: hit
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              onEntered: {
                if (picker.owner === pin) hidePicker.stop()
                else if (pin.grouped) hoverDelay.restart()
              }
              onExited: {
                hoverDelay.stop()
                if (picker.owner === pin) hidePicker.restart()
              }
              onClicked: mouse => {
                hoverDelay.stop()
                if (pin.grouped && mouse.button === Qt.LeftButton) {
                  if (picker.owner === pin && picker.pinned) picker.dismiss()
                  else picker.showGroup(pin, true)
                } else {
                  picker.dismiss()
                  shell.clickApp(pin.modelData, mouse.button === Qt.RightButton)
                }
              }
              onWheel: wheel => {
                const list = pin.ListView.view
                const limit = Math.max(0, list.contentWidth - list.width)
                list.contentX = Math.max(0, Math.min(limit, list.contentX - Math.sign(wheel.angleDelta.y) * 61))
              }
            }
          }
        }
      }

      Rectangle {
        anchors.right: indicators.left
        anchors.rightMargin: 12
        width: 1
        height: parent.height
        color: "#59203346"
        Rectangle { x: 1; width: 1; height: parent.height; color: "#42ffffff" }
      }
      Rectangle {
        anchors.right: parent.right
        width: 15
        height: parent.height
        border.color: "#a5cfe3f4"
        gradient: Gradient {
          GradientStop { position: 0; color: peek.containsMouse ? "#c1e4ffff" : "#69cdeaff" }
          GradientStop { position: 0.5; color: "#387693a8" }
          GradientStop { position: 1; color: "#6883b9e0" }
        }
        MouseArea {
          id: peek
          anchors.fill: parent
          hoverEnabled: true
          ToolTip.visible: containsMouse
          ToolTip.delay: 550
          ToolTip.text: "Show desktop"
          onClicked: Quickshell.execDetached(["hyprctl", "eval", "aero_desktop()"])
        }
      }

      Row {
        id: indicators
        anchors { right: clock.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 9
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
        anchors { right: parent.right; rightMargin: 17; verticalCenter: parent.verticalCenter }
        width: 78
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

      Timer {
        id: hidePicker
        interval: 260
        onTriggered: if (!picker.pinned && !overPicker.hovered) picker.dismiss()
      }
      PanelWindow {
        id: picker
        screen: taskbar.screen
        property Item owner: null
        property bool pinned: false
        property real center: 0
        readonly property var tasks: owner?.modelData.tasks ?? []
        visible: tasks.length > 1
        onVisibleChanged: if (visible) refresh.start()
        Connections {
          target: Hyprland
          enabled: picker.visible
          function onRawEvent(event) {
            if (event.name === "windowtitlev2") refresh.start()
          }
        }
        function dismiss() {
          pinned = false
          owner = null
        }
        function showGroup(button, clicked) {
          taskbar.control = ""
          taskbar.calendarOpen = false
          hidePicker.stop()
          center = button.mapToItem(taskbar.contentItem, button.width / 2, 0).x
          if (owner !== button) cards.contentX = 0
          owner = button
          pinned = clicked
        }
        function choose(address, action) {
          dismiss()
          if (/^0x[a-f0-9]+$/i.test(address))
            Quickshell.execDetached(["hyprctl", "eval", 'aero_task("address:' + address + '","' + action + '")'])
        }
        anchors { left: true; bottom: true }
        margins {
          left: Math.max(6, Math.min(taskbar.width - picker.implicitWidth - 6, picker.center - picker.implicitWidth / 2))
          bottom: taskbar.height + 4
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "desktop-aero-previews"
        WlrLayershell.keyboardFocus: pinned ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"
        implicitWidth: Math.min(taskbar.width - 12, tasks.length * 218 + 10)
        implicitHeight: 174
        Rectangle {
          anchors.fill: parent
          radius: 8
          color: "#f21b3955"
          border.color: "#b9e6f8ff"
          focus: true
          Keys.onEscapePressed: picker.dismiss()
          Keys.onLeftPressed: cards.decrementCurrentIndex()
          Keys.onRightPressed: cards.incrementCurrentIndex()
          Keys.onReturnPressed: if (cards.currentItem) picker.choose(cards.currentItem.modelData.address, "focus")
          HoverHandler {
            id: overPicker
            onHoveredChanged: {
              if (hovered) hidePicker.stop()
              else hidePicker.restart()
            }
          }
          ListView {
            id: cards
            anchors.fill: parent
            anchors.margins: 8
            orientation: ListView.Horizontal
            spacing: 6
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationWraps: true
            model: picker.tasks
            delegate: Rectangle {
              id: card
              required property var modelData
              required property int index
              readonly property var info: shell.details[modelData.address]
              readonly property bool current: shell.activeAddress === modelData.address
              width: 212
              height: cards.height
              radius: 5
              color: selectWindow.containsMouse ? "#476f97" : current ? "#355e80" : "#142e46"
              border.color: selectWindow.containsMouse || (picker.pinned && ListView.isCurrentItem) ? "#9bdfff" : "#587c99"
              Text {
                x: 8
                width: parent.width - 42
                height: 30
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideMiddle
                textFormat: Text.PlainText
                color: "white"
                font.pixelSize: 13
                text: (card.index + 1) + ". " + (card.info?.title || card.modelData.appId)
              }
              Item {
                anchors { fill: parent; margins: 7; topMargin: 31; bottomMargin: 23 }
                Image {
                  visible: !preview.hasContent
                  anchors.centerIn: parent
                  width: 48
                  height: 48
                  source: Quickshell.iconPath(DesktopEntries.byId(card.modelData.appId)?.icon || card.modelData.appId, true)
                }
                ScreencopyView {
                  id: preview
                  anchors.fill: parent
                  paintCursor: false
                  live: true
                  captureSource: picker.visible ? Hyprland.toplevels.values.find(w =>
                    w.address.replace(/^0x/, "") === card.modelData.address.slice(2))?.wayland ?? null : null
                }
              }
              Text {
                anchors { bottom: parent.bottom; bottomMargin: 4; horizontalCenter: parent.horizontalCenter }
                text: card.info?.minimized ? "Minimized" : card.current ? "Active" : "Open"
                color: "#c9e9ff"
                font.pixelSize: 12
              }
              MouseArea {
                id: selectWindow
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: picker.choose(card.modelData.address, "focus")
                onWheel: wheel => {
                  const limit = Math.max(0, cards.contentWidth - cards.width)
                  cards.contentX = Math.max(0, Math.min(limit, cards.contentX - Math.sign(wheel.angleDelta.y) * 218))
                }
              }
              Rectangle {
                visible: !card.info?.minimized
                anchors { right: parent.right; top: parent.top; margins: 3 }
                width: 27
                height: 23
                radius: 3
                color: minimize.containsMouse ? "#5c9ed1" : "#30577b"
                Rectangle { anchors.centerIn: parent; width: 11; height: 2; color: "white" }
                MouseArea {
                  id: minimize
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: picker.choose(card.modelData.address, "minimize")
                }
              }
            }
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
