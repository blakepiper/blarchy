import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

FloatingWindow {
  id: win
  required property DesktopStatus desktop
  title: "Desktop Settings"
  visible: false
  onClosed: visible = false
  implicitWidth: 880
  implicitHeight: 650
  color: Theme.surface
  readonly property var pages: ({
    display: "Display", wallpaper: "Wallpaper", audio: "Audio", network: "Network",
    bluetooth: "Bluetooth", power: "Power", timezone: "Time Zone", input: "Input",
    shortcuts: "Shortcuts", about: "About"
  })
  property string page: "display"
  property var dataValue: null
  property string message: ""
  property string requested: ""
  readonly property string helper: Quickshell.env("HOME") + "/.local/bin/desktop-settings"
  function openPage(name) {
    dataValue = null
    page = Object.keys(pages).includes(name) ? name : "display"
    visible = true
    contentItem.Window.window.requestActivate()
    message = ""
    if (page === "display") desktop.refreshNightlight()
    if (page === "power") desktop.refreshPowerMode()
    refresh()
  }
  function refresh(args = []) {
    if (backend.running || page === "about") return
    requested = page
    message = ""
    backend.exec(["python3", "-B", Quickshell.shellPath("../hypr/desktop-settings/shell.py"),
                  page, ...args])
  }
  Process {
    id: backend
    stdout: StdioCollector {
      onStreamFinished: {
        if (!text.trim() || win.page !== win.requested) return
        try {
          win.dataValue = JSON.parse(text)
        } catch (error) { win.message = error.toString() }
      }
    }
    stderr: StdioCollector {
      onStreamFinished: if (win.requested === win.page && text.trim()) win.message = text.trim()
    }
    onExited: if (win.page !== win.requested) Qt.callLater(win.refresh)
  }
  component Caption: Text {
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: 14
    wrapMode: Text.Wrap
    width: parent.width
  }
  Rectangle {
    width: 178
    height: parent.height
    color: Theme.raised
    Column {
      anchors.fill: parent
      anchors.margins: 14
      spacing: Theme.gap
      Caption { text: "SETTINGS"; color: Theme.accent; height: 36; verticalAlignment: Text.AlignVCenter }
      Repeater {
        model: Object.keys(win.pages)
        ShellButton {
          required property string modelData
          width: parent.width
          text: win.pages[modelData]
          selected: win.page === modelData
          onClicked: win.openPage(modelData)
        }
      }
    }
  }
  Column {
    anchors.fill: parent
    anchors.leftMargin: 202
    anchors.rightMargin: 24
    anchors.topMargin: 24
    spacing: Theme.gap * 2
    Caption { text: win.pages[win.page]; font.pixelSize: 24; font.bold: true }
    Caption {
      id: feedback
      visible: text !== ""
      text: backend.running ? "Working…" : win.message
      maximumLineCount: 3
      elide: Text.ElideRight
      color: Theme.accent
    }
    ScrollView {
      width: parent.width
      height: Math.max(120, parent.height - 72 - (feedback.visible ? feedback.height + 12 : 0))
      contentWidth: availableWidth
      clip: true
      Column {
        width: parent.width
        spacing: Theme.gap * 3
        Loader {
          width: parent.width
          active: win.visible
          sourceComponent: ({
            display: displays, wallpaper: wallpapers, audio: sound, power: powerPage,
            about: systemPage, shortcuts: lists, timezone: lists, input: keyboard,
            network: radios, bluetooth: radios
          })[win.page]
        }
        ShellButton {
          visible: !["wallpaper", "shortcuts", "timezone"].includes(win.page)
          text: "Advanced " + win.pages[win.page].toLowerCase() + " settings"
          onClicked: Quickshell.execDetached([win.helper, "--advanced", "--page", win.page])
        }
      }
    }
  }
  Component {
    id: displays
    Column {
      spacing: 16
      BrightnessMenu {
        desktop: win.desktop
        visible: desktop.brightness !== "" || desktop.canSetNightlight
      }
      DisplayPicker { outputs: win.dataValue || []; onRefresh: win.refresh() }
    }
  }
  Component {
    id: wallpapers
    WallpaperPicker {
      current: win.dataValue || ""
      enabled: !backend.running
      onApplyImage: uri => win.refresh([uri])
    }
  }
  Component {
    id: sound
    Column {
      spacing: Theme.gap * 2
      VolumeMenu { audio: Pipewire.defaultAudioSink?.audio ?? null }
      Repeater {
        model: ["sink", "source"]
        Column {
          id: devices
          required property string modelData
          width: parent.width
          spacing: Theme.gap
          Caption { text: devices.modelData === "sink" ? "Output" : "Microphone" }
          Repeater {
            model: win.dataValue?.[devices.modelData + "s"] || []
            ShellButton {
              required property var modelData
              width: parent.width
              enabled: !backend.running
              text: modelData.description
              selected: win.dataValue?.[devices.modelData] === modelData.name
              onClicked: win.refresh([devices.modelData, modelData.name])
            }
          }
        }
      }
    }
  }
  Component {
    id: powerPage
    Column {
      spacing: 15
      BatteryMenu { desktop: win.desktop; visible: desktop.battery !== "" }
      Caption { text: "CMatrix screensaver" }
      Caption { text: win.dataValue?.autolock_error || "Lock automatically after inactivity. Never disables automatic locking." }
      Flow {
        width: parent.width
        spacing: Theme.gap
        Repeater {
          model: win.dataValue?.delays || []
          ShellButton {
            required property var modelData
            text: modelData[1]
            enabled: !backend.running && !win.dataValue?.autolock_error
            selected: win.dataValue?.autolock_seconds === modelData[0]
            onClicked: win.refresh([String(modelData[0])])
          }
        }
      }
    }
  }
  Component {
    id: systemPage
    SystemMenu { subscribed: win.visible && win.page === "about"; availableHeight: 400 }
  }
  Component {
    id: radios
    Column {
      spacing: Theme.gap
      Caption { text: win.dataValue?.status || "" }
      ShellButton {
        visible: !!win.dataValue
        enabled: !backend.running
        text: (win.dataValue?.enabled ? "Disable " : "Enable ") + (win.page === "network" ? "Wi-Fi" : "Bluetooth")
        onClicked: win.refresh([win.dataValue.enabled ? "off" : "on"])
      }
    }
  }
  Component {
    id: keyboard
    Column {
      spacing: Theme.gap
      Caption { text: "Repeat delay (ms)" }
      SpinBox { id: delay; from: 0; to: 65535; editable: true; value: win.dataValue?.delay ?? 0 }
      Caption { text: "Repeat rate (keys per second)" }
      SpinBox { id: rate; from: 0; to: 1000; editable: true; value: win.dataValue?.rate ?? 0 }
      ShellButton {
        enabled: !!win.dataValue && !backend.running
        text: "Apply keyboard settings"
        onClicked: win.refresh([String(delay.value), String(rate.value)])
      }
    }
  }
  Component {
    id: lists
    Column {
      spacing: Theme.gap
      property string selection: ""
      readonly property bool zones: win.page === "timezone"
      Caption { visible: parent.zones; text: "Current zone  " + (win.dataValue?.current || "") }
      SearchBox {
        id: filter
        width: parent.width
        placeholderText: parent.zones ? "Search cities and regions" : "Search shortcuts"
      }
      ShellButton {
        visible: parent.zones
        enabled: !!parent.selection && !backend.running
        text: parent.selection ? "Apply  " + parent.selection : "Select a time zone"
        onClicked: win.refresh([parent.selection])
      }
      ListView {
        width: parent.width
        height: Math.max(150, win.height - 300)
        clip: true
        model: (parent.zones ? win.dataValue?.zones || [] : Array.isArray(win.dataValue) ? win.dataValue : [])
          .filter(item => String(item).replace(/_/g, " ").toLowerCase().includes(filter.text.toLowerCase()))
        delegate: ShellButton {
          required property var modelData
          width: ListView.view.width
          text: typeof modelData === "string" ? modelData : modelData.join("    ")
          enabled: !backend.running
          selected: modelData === ListView.view.parent.selection
          onClicked: if (win.page === "timezone") ListView.view.parent.selection = modelData
        }
      }
    }
  }
}
