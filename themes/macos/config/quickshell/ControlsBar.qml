import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire

Column {
  id: root
  required property var panel
  required property var shell
  readonly property var status: shell.status
  readonly property var audio: shell.audio
  readonly property string page: panel.control
  readonly property bool center: page === "controls"
  readonly property bool wifi: page === "wifi"
  readonly property bool radio: wifi || page === "bluetooth"
  readonly property color blue: "#167aff"
  readonly property var titles: ({audio: "Sound", battery: "Battery", controls: "Control Center",
    wifi: "Wi-Fi", bluetooth: "Bluetooth", calendar: "Calendar"})
  readonly property var pages: ({audio: "audio", battery: "power", controls: "display",
    wifi: "network", bluetooth: "bluetooth", calendar: "timezone"})
  readonly property var wireless: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
  readonly property var network: wireless?.networks.values.find(n => n.connected)
  readonly property var paired: Bluetooth.devices.values.find(d => d.connected)
  spacing: 9
  function outputName(node) {
    if (!node) return "Output volume"
    const name = node.nickname || node.description || node.name
    return name.replace(/^.* Audio Controller /, "")
  }

  component Caption: Text {
    font.family: Theme.font
    font.pixelSize: 13
    font.weight: Font.Medium
    color: "#d2d3dc"
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
  }
  component Choice: Rectangle {
    id: choice
    property string title
    property string detail
    property string symbol
    property bool checked: false
    property real strength: 1
    signal clicked()
    height: 38
    width: parent.width
    radius: 10
    color: hit.containsMouse ? Theme.selected : "transparent"
    opacity: enabled ? 1 : 0.5
    Rectangle {
      id: badge
      x: 6
      anchors.verticalCenter: parent.verticalCenter
      width: 28
      height: 28
      radius: 14
      visible: choice.symbol !== ""
      color: choice.checked ? root.blue : Theme.hover
      StatusButton {
        anchors.centerIn: parent
        kind: choice.symbol
        level: choice.strength
        scale: 0.8
      }
    }
    Caption {
      x: badge.visible ? 43 : 10
      anchors.verticalCenter: parent.verticalCenter
      width: Math.max(0, end.x - x - 6)
      text: choice.title
      font.pixelSize: 14
      color: "white"
    }
    Caption {
      id: end
      anchors.right: parent.right
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
      text: choice.detail || (choice.checked ? "✓" : "")
      color: choice.checked ? "#86caff" : "#c7c8d1"
    }
    MouseArea {
      id: hit
      anchors.fill: parent
      hoverEnabled: true
      onClicked: choice.clicked()
    }
  }
  component Level: Rectangle {
    id: level
    property string title
    property string kind
    property int percent
    signal adjusted(int value)
    width: parent.width
    height: 78
    radius: 15
    color: Theme.hover
    Caption {
      x: 13
      y: 9
      width: parent.width - 92
      text: level.title
      font.pixelSize: 14
      font.weight: Font.DemiBold
      color: "white"
    }
    Caption {
      anchors.right: parent.right
      anchors.rightMargin: 13
      y: 10
      text: level.kind === "audio" && root.audio?.muted ? "Muted" : level.percent + "%"
    }
    Slider {
      id: slider
      x: 12
      y: 37
      width: parent.width - 24
      height: 28
      padding: 0
      from: level.kind === "brightness" ? 1 : 0
      to: 100
      stepSize: 1
      value: level.percent
      onMoved: level.adjusted(Math.round(value))
      background: Rectangle {
        radius: 14
        color: "#55000000"
        border.color: Theme.line
        Rectangle {
          height: parent.height
          radius: 14
          width: 28 + (parent.width - 28) * slider.visualPosition
          color: "#f0f1f6"
        }
        StatusButton {
          x: 5
          anchors.verticalCenter: parent.verticalCenter
          kind: level.kind
          ink: "#515360"
          scale: 0.85
          level: slider.visualPosition
          inactive: kind === "audio" && !!root.audio?.muted
        }
      }
      handle: Rectangle {
        opacity: slider.visualPosition < 0.09 ? 0 : 1
        x: (slider.width - width) * slider.visualPosition
        height: 28
        width: 28
        radius: 14
        color: "white"
        border.color: "#28000000"
      }
    }
  }
  Item {
    width: parent.width
    height: 28
    Caption {
      x: 6
      anchors.verticalCenter: parent.verticalCenter
      text: root.titles[root.page] ?? ""
      color: "white"
      font.pixelSize: 17
      font.weight: Font.Bold
    }
    Caption {
      visible: root.page === "battery"
      anchors.right: parent.right
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      text: root.status.battery + "%"
      font.pixelSize: 16
    }
    SettingToggle {
      visible: root.radio
      anchors.right: parent.right
      anchors.rightMargin: 4
      anchors.verticalCenter: parent.verticalCenter
      enabled: root.wifi ? !!session.item?.state.available : !!Bluetooth.defaultAdapter
      checked: root.wifi ? Networking.wifiEnabled : !!Bluetooth.defaultAdapter?.enabled
      onToggled: {
        if (root.wifi) session.item.send("toggle", "", checked)
        else if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = checked
      }
    }
    Choice {
      visible: root.page === "audio" && !!root.audio
      width: 80
      height: 28
      anchors.right: parent.right
      title: root.audio?.muted ? "Unmute" : "Mute"
      onClicked: root.audio.muted = !root.audio.muted
    }
    Choice {
      visible: root.page === "calendar"
      anchors.right: parent.right
      width: 84
      height: 28
      title: "Today"
      onClicked: calendar.offset = 0
    }
  }

  Grid {
    visible: root.center
    width: parent.width
    columns: 2
    spacing: 8
    Repeater {
      model: ["wifi", "bluetooth", "audio", "battery"]
      Rectangle {
        id: tile
        required property string modelData
        width: (parent.width - 8) / 2
        height: 61
        radius: 15
        visible: modelData !== "battery" || root.status.battery !== ""
        color: tileMouse.containsMouse ? Theme.selected : Theme.hover
        readonly property bool on: modelData === "wifi" ? Networking.wifiEnabled
          : modelData === "bluetooth" ? !!Bluetooth.defaultAdapter?.enabled
          : modelData === "audio" ? !!root.audio && !root.audio.muted : true
        Rectangle {
          x: 9
          anchors.verticalCenter: parent.verticalCenter
          width: 34
          height: 34
          radius: 17
          color: tile.on ? root.blue : Theme.selected
          StatusButton {
            anchors.centerIn: parent
            kind: tile.modelData
            inactive: !tile.on
            level: kind === "battery" ? Number(root.status.battery) / 100 : kind === "audio" ? root.audio?.volume ?? 0 : 1
          }
        }
        Column {
          x: 50
          width: parent.width - 54
          anchors.verticalCenter: parent.verticalCenter
          Caption {
            width: parent.width
            color: "white"
            font.weight: Font.DemiBold
            text: root.titles[tile.modelData]
          }
          Caption {
            width: parent.width
            text: tile.modelData === "battery" ? root.status.battery + "%"
              : tile.modelData === "audio" ? (tile.on ? Math.round(root.audio.volume * 100) + "%" : "Muted")
              : !tile.on ? "Off" : tile.modelData === "wifi" ? (root.network?.name || "Not connected")
              : (root.paired?.name || "On")
          }
        }
        MouseArea {
          id: tileMouse
          anchors.fill: parent
          hoverEnabled: true
          onClicked: mouse => {
            if (mouse.x < 46 && tile.modelData === "wifi") Networking.wifiEnabled = !Networking.wifiEnabled
            else if (mouse.x < 46 && tile.modelData === "bluetooth" && Bluetooth.defaultAdapter)
              Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
            else if (mouse.x < 46 && tile.modelData === "audio" && root.audio) root.audio.muted = !root.audio.muted
            else root.panel.toggle(tile.modelData)
          }
        }
      }
    }
  }
  Level {
    visible: root.center && root.status.brightness !== ""
    enabled: root.status.canSetBrightness
    title: "Display"
    kind: "brightness"
    percent: Number(root.status.brightness)
    onAdjusted: value => {
      root.status.brightness = String(value)
      root.status.setBrightness(value + "%")
    }
  }
  Level {
    visible: root.center || root.page === "audio"
    enabled: !!root.audio
    title: root.center ? "Sound" : root.outputName(Pipewire.defaultAudioSink)
    kind: "audio"
    percent: Math.round((root.audio?.volume ?? 0) * 100)
    onAdjusted: value => {
      root.audio.muted = false
      root.audio.volume = value / 100
    }
  }
  Level {
    visible: root.center && root.status.canSetNightlight
    title: "Night Light"
    kind: "brightness"
    percent: root.status.nightlightLevel
    onAdjusted: value => root.status.setNightlight(value)
  }
  Column {
    width: parent.width
    visible: root.page === "audio"
    Caption { x: 8; text: "Output"; height: 24 }
    Repeater {
      model: Pipewire.nodes.values.filter(node => node.isSink && !node.isStream && node.audio)
      Choice {
        required property var modelData
        symbol: "audio"
        title: root.outputName(modelData)
        checked: Pipewire.defaultAudioSink === modelData
        onClicked: Pipewire.preferredDefaultAudioSink = modelData
      }
    }
  }
  Column {
    visible: root.page === "battery"
    width: parent.width
    spacing: 6
    Rectangle {
      width: parent.width
      height: 82
      color: Theme.hover
      radius: 15
      StatusButton {
        kind: "battery"
        x: 22
        anchors.verticalCenter: parent.verticalCenter
        scale: 1.65
        charging: root.status.batteryStatus === "Charging"
        level: Number(root.status.battery) / 100
      }
      Column {
        x: 70
        width: parent.width - 76
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Caption {
          text: root.status.batteryStatus
          color: "white"
          font.pixelSize: 15
          font.weight: Font.DemiBold
        }
        Caption { width: parent.width; text: root.status.batteryEta }
      }
    }
    Caption { visible: root.status.profileButtons.length > 0; x: 8; text: "Energy Mode"; height: 22 }
    Repeater {
      model: root.status.profileButtons
      Choice {
        required property var modelData
        title: modelData.label
        checked: modelData.value === root.status.powerMode
        onClicked: root.status.setPowerMode(modelData.value)
      }
    }
  }
  Loader {
    id: session
    width: parent.width
    active: root.radio
    visible: active
    sourceComponent: root.wifi ? networks : devices
  }
  Component {
    id: networks
    RadioSession {
      id: wifiSession
      page: "network"
      spacing: 3
      Choice {
        title: !wifiSession.state.available ? "Adapter unavailable" : wifiSession.state.enabled ? "Networks" : "Wi-Fi is off"
        detail: "Scan"
        enabled: !!wifiSession.state.enabled
        onClicked: wifiSession.send("scan")
      }
      Repeater {
        model: wifiSession.state.enabled ? (wifiSession.state.networks ?? []).slice().sort((a,b) =>
          Number(b.active) - Number(a.active) || b.strength - a.strength) : []
        Choice {
          required property var modelData
          symbol: "wifi"
          title: modelData.name
          strength: modelData.strength / 100
          checked: modelData.active
          enabled: !modelData.connecting && !modelData.disconnecting
          detail: !enabled ? "Working…" : checked ? "Disconnect" : modelData.saved ? "Saved" : modelData.security.toUpperCase()
          onClicked: wifiSession.joinNetwork(modelData)
        }
      }
    }
  }
  Component {
    id: devices
    RadioSession {
      id: bluetoothSession
      page: "bluetooth"
      spacing: 3
      Caption { visible: bluetoothSession.state.adapters?.length === 0; text: "No Bluetooth adapter detected" }
      Repeater {
        model: bluetoothSession.state.adapters ?? []
        Choice {
          required property var modelData
          title: modelData.powered ? "Devices" : "Bluetooth is off"
          detail: modelData.scanning ? "Stop scanning" : "Scan"
          enabled: modelData.powered
          onClicked: bluetoothSession.send(modelData.scanning ? "stop" : "scan", modelData.path)
        }
      }
      Repeater {
        model: bluetoothSession.state.devices ?? []
        Choice {
          required property var modelData
          symbol: "bluetooth"
          title: modelData.name
          checked: modelData.connected
          detail: checked ? "Disconnect" : modelData.paired ? "Connect" : "Pair"
          onClicked: bluetoothSession.send(detail, modelData.path)
        }
      }
    }
  }

  Column {
    id: calendar
    visible: root.page === "calendar"
    width: parent.width
    property int offset: 0
    readonly property date today: root.status.currentDate
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    Caption {
      x: 6
      text: Qt.formatDate(calendar.today, "dddd, MMMM d")
      color: "#87c9ff"
      font.pixelSize: 15
    }
    Row {
      width: parent.width
      Caption {
        leftPadding: 6
        width: parent.width - 68
        height: 42
        font.pixelSize: 17
        font.weight: Font.DemiBold
        color: "white"
        text: Qt.formatDate(calendar.month, "MMMM yyyy")
      }
      Repeater {
        model: [-1, 1]
        PaperLabel {
          required property int modelData
          height: 42
          width: 34
          font.pixelSize: 24
          text: modelData < 0 ? "‹" : "›"
          onClicked: calendar.offset += modelData
        }
      }
    }
    Grid {
      columns: 7
      width: parent.width
      Repeater {
        model: 7
        Caption {
          required property int index
          width: calendar.width / 7
          height: 24
          horizontalAlignment: Text.AlignHCenter
          text: Qt.formatDate(new Date(2023, 0, index + 1), "ddd")
          font.pixelSize: 12
        }
      }
      Repeater {
        model: 42
        Item {
          required property int index
          readonly property date day: new Date(calendar.month.getFullYear(), calendar.month.getMonth(),
            index - calendar.month.getDay() + 1)
          readonly property bool current: day.toDateString() === calendar.today.toDateString()
          width: calendar.width / 7
          height: 34
          Rectangle {
            anchors.centerIn: parent
            width: 30
            height: 30
            radius: 15
            color: parent.current ? "#ff514b" : "transparent"
          }
          Caption {
            anchors.centerIn: parent
            text: parent.day.getDate()
            font.pixelSize: 14
            color: parent.current || parent.day.getMonth() === calendar.month.getMonth() ? "white" : Theme.muted
          }
        }
      }
    }
  }
  Rectangle { width: parent.width - 12; x: 6; height: 1; color: Theme.line }
  Choice {
    height: 31
    title: (root.page === "calendar" ? "Time Zone" : root.center ? "Display" : root.titles[root.page]) + " Settings…"
    detail: "›"
    onClicked: {
      root.shell.run(root.pages[root.page])
      root.panel.control = ""
    }
  }
}
