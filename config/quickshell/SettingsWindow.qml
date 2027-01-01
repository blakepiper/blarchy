import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

FloatingWindow {
  id: win
  required property DesktopStatus desktop
  signal showThemes()
  title: "Desktop Settings"
  visible: false
  onClosed: visible = false
  implicitWidth: 960
  implicitHeight: 740
  minimumSize: Qt.size(420, 300)
  property bool opaque: false
  color: opaque ? Theme.surface : Theme.windowGlass
  readonly property var pages: ({
    display: "Display", themes: "Themes", wallpaper: "Wallpaper", audio: "Audio", network: "Network",
    bluetooth: "Bluetooth", power: "Power", timezone: "Time Zone", input: "Input",
    shortcuts: "Shortcuts", about: "About"
  })
  property string page: "display"
  property var dataValue: null
  property string message: ""
  property string requested: ""
  function openPage(name) {
    if (visible && page === name) { contentItem.Window.window.requestActivate(); return }
    dataValue = null
    page = Object.keys(pages).includes(name) ? name : "display"
    visible = true
    scroll.contentItem.contentY = 0
    contentItem.Window.window.requestActivate()
    message = ""
    if (page === "display") desktop.refreshNightlight()
    if (page === "power") desktop.refreshPowerMode()
    refresh()
  }
  function refresh(args = []) {
    if (backend.running || ["network", "bluetooth"].includes(page)) return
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
  readonly property var icons: ({
    display: "", themes: "󰏘", wallpaper: "", audio: "", network: "", bluetooth: "",
    power: "", timezone: "", input: "", shortcuts: "", about: ""
  })
  readonly property bool narrow: width < 740
  component Caption: Text {
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: 14
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    width: parent.width
  }
  Rectangle {
    id: sidebar
    width: win.narrow ? 68 : 200
    height: parent.height
    color: win.opaque ? Theme.raised : "transparent"
    Rectangle { anchors.right: parent.right; height: parent.height; width: 1; color: Theme.line }
    ListView {
      id: navigation
      anchors.fill: parent
      anchors.margins: 12
      clip: true
      spacing: 4
      currentIndex: Object.keys(win.pages).indexOf(win.page)
      model: Object.keys(win.pages)
      header: Item {
        width: navigation.width
        height: 66
        Text {
          anchors.verticalCenter: parent.verticalCenter
          x: 13
          text: win.narrow ? "" : "Settings"
          color: Theme.text
          font.family: win.narrow ? Theme.symbols : Theme.font
          font.pixelSize: 20
          font.weight: Font.DemiBold
        }
      }
      delegate: ItemDelegate {
        id: nav
        required property string modelData
        required property int index
        width: navigation.width
        height: 44
        highlighted: win.page === modelData
        Accessible.name: win.pages[modelData]
        ToolTip.visible: win.narrow && hovered
        ToolTip.text: win.pages[modelData]
        onClicked: win.openPage(modelData)
        background: Rectangle {
          radius: Math.min(10, Theme.panelRadius)
          color: nav.highlighted ? Theme.navigation : nav.hovered ? Theme.hover : "transparent"
          border.color: nav.visualFocus ? Theme.accent : "transparent"
        }
        contentItem: Item {
          Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: win.narrow ? 0 : -65
            text: win.icons[nav.modelData]
            font.family: Theme.symbols
            font.pixelSize: 17
            color: nav.highlighted ? Theme.accent : Theme.secondary
          }
          Text {
            anchors.verticalCenter: parent.verticalCenter
            x: 38
            visible: !win.narrow
            text: win.pages[nav.modelData]
            font.family: Theme.font
            font.pixelSize: 15
            font.weight: nav.highlighted ? Font.DemiBold : Font.Normal
            color: nav.highlighted ? Theme.accent : Theme.text
          }
        }
      }
    }
  }
  Item {
    anchors { left: sidebar.right; top: parent.top; bottom: parent.bottom; right: parent.right }
    Column {
      width: Math.min(680, parent.width - (win.narrow ? 32 : 64))
      anchors.horizontalCenter: parent.horizontalCenter
      height: parent.height
      spacing: 16
      Item {
        width: parent.width
        height: 68
        Caption {
          anchors.bottom: parent.bottom
          text: win.pages[win.page]
          font.pixelSize: 26
          font.weight: Font.DemiBold
        }
        BusyIndicator {
          running: backend.running
          visible: running
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          width: 28
          height: 28
        }
      }
      Caption {
        id: feedback
        visible: text !== ""
        text: win.message
        maximumLineCount: 3
        elide: Text.ElideRight
        color: Theme.warning
      }
      ScrollView {
        id: scroll
        width: parent.width
        height: Math.max(1, parent.height - 84 - (feedback.visible ? feedback.height + 16 : 0))
        contentWidth: availableWidth
        contentHeight: pageLoader.height + 32
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        Loader {
          id: pageLoader
          width: scroll.availableWidth - 10
          active: win.visible
          sourceComponent: ({
            display: displays, themes: themesPage, wallpaper: wallpapers, audio: sound, power: powerPage,
            about: systemPage, shortcuts: lists, timezone: lists, input: keyboard,
            network: wifi, bluetooth: bluetoothPage
          })[win.page]
        }
      }
    }
  }
  Component {
    id: displays
    Column {
      spacing: 24
      SettingGroup {
        title: "Lighting"
        visible: win.desktop.brightness !== "" || win.desktop.canSetNightlight
        SettingRow {
          visible: win.desktop.brightness !== ""
          label: "Brightness"
          detail: win.desktop.brightness + "%"
          Level {
            enabled: win.desktop.canSetBrightness
            from: 1
            value: Number(win.desktop.brightness)
            onMoved: win.desktop.setBrightness(Math.round(value) + "%")
          }
        }
        SettingRow {
          visible: win.desktop.canSetNightlight
          label: "Night light"
          detail: win.desktop.nightlightLevel ? win.desktop.nightlightLevel + "% warmth" : "Off"
          Level {
            value: win.desktop.nightlightLevel
            onMoved: win.desktop.setNightlight(Math.round(value))
          }
        }
      }
      DisplayPicker { outputs: win.dataValue || []; onRefresh: win.refresh() }
    }
  }
  Component {
    id: themesPage
    Column {
      spacing: 18
      readonly property var current: Array.isArray(win.dataValue) ? win.dataValue.find(t => t.active) : null
      Image {
        width: parent.width
        height: Math.min(width * 0.625, 360)
        fillMode: Image.PreserveAspectFit
        source: parent.current?.preview ?? ""
      }
      Caption { text: parent.current?.name ?? "" }
      Flow {
        width: parent.width
        spacing: 12
        ShellButton { text: "Choose theme"; selected: true; onClicked: win.showThemes() }
        ShellButton { text: "Reset to theme wallpaper"; enabled: !backend.running; onClicked: win.refresh(["--reset"]) }
      }
      Caption { text: "Reopen applications that keep their previous appearance. Firefox reads toolbar styles at startup." }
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
      spacing: 24
      PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
      Repeater {
        model: ["sink", "source"]
        SettingGroup {
          id: devices
          required property string modelData
          readonly property bool output: modelData === "sink"
          readonly property var options: win.dataValue?.[modelData + "s"] || []
          readonly property var audio: (output ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource)?.audio ?? null
          title: output ? "Output" : "Microphone"
          SettingRow {
            label: "Device"
            Choice {
              width: Math.max(150, Math.min(335, pageLoader.width - 48))
              enabled: count > 1 && !backend.running
              model: devices.options
              textRole: "description"
              currentIndex: devices.options.findIndex(d => d.name === win.dataValue?.[devices.modelData])
              displayText: count ? currentText : "No device"
              ToolTip.visible: hovered && !!currentText
              ToolTip.text: currentText
              onActivated: i => win.refresh([devices.modelData, model[i].name])
            }
          }
          SettingRow {
            label: "Volume"
            detail: devices.audio ? Math.round(devices.audio.volume * 100) + "%" : "Unavailable"
            Level {
              enabled: !!devices.audio
              value: devices.audio ? devices.audio.volume * 100 : 0
              onMoved: if (devices.audio) devices.audio.volume = value / 100
            }
          }
          SettingRow {
            label: "Mute"
            SettingToggle {
              enabled: !!devices.audio
              checked: !!devices.audio?.muted
              onToggled: if (devices.audio) devices.audio.muted = checked
            }
          }
          SettingRow {
            label: devices.output ? "Speaker test" : "Input level"
            ShellButton {
              id: test
              enabled: !!devices.audio && !backend.running
              checkable: !devices.output
              text: devices.output ? "Play sound" : checked ? "Stop test" : "Test microphone"
              onClicked: if (devices.output) win.refresh(["sink", win.dataValue.sink, "test"])
            }
          }
          PwNodePeakMonitor {
            id: meter
            enabled: test.checked
            node: test.checked ? Pipewire.defaultAudioSource : null
          }
          ProgressBar { width: parent.width; visible: test.checked; value: meter.peak }
        }
      }
      ShellButton { text: "Refresh devices"; onClicked: win.refresh() }
    }
  }
  Component {
    id: powerPage
    Column {
      spacing: 24
      SettingGroup {
        title: "Battery and performance"
        Repeater {
          model: win.dataValue?.batteries || []
          SettingRow {
            required property var modelData
            label: "Battery  ·  " + modelData.capacity + "%"
            detail: modelData.status + (modelData.charge_limit ? "   ·   Charge limit " + modelData.charge_limit + "%" : "")
          }
        }
        SettingRow {
          label: "Power mode"
          detail: win.desktop.profileButtons.length ? "" : "Profiles unavailable"
          Choice {
            visible: count > 0
            model: win.desktop.profileButtons
            textRole: "label"
            currentIndex: model.findIndex(p => p.value === win.desktop.powerMode)
            onActivated: i => win.desktop.setPowerMode(model[i].value)
          }
        }
      }
      SettingGroup {
        title: "Security"
        SettingRow {
          label: "CMatrix screensaver"
          detail: win.dataValue?.autolock_error || "Lock after inactivity"
          Choice {
            model: (win.dataValue?.delays || []).map(d => d[1])
            currentIndex: (win.dataValue?.delays || []).findIndex(d => d[0] === win.dataValue.autolock_seconds)
            enabled: !!count && !backend.running && !win.dataValue?.autolock_error
            onActivated: i => win.refresh([String(win.dataValue.delays[i][0])])
          }
        }
        SettingRow {
          label: "Session"
          ShellButton { text: "Lock"; onClicked: Quickshell.execDetached([win.desktop.settingsCommand, "lock"]) }
          ShellButton { text: "Suspend"; onClicked: confirmSleep.open() }
        }
      }
      Dialog {
        font.family: Theme.font
        id: confirmSleep
        title: "Lock and suspend?"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        onAccepted: Quickshell.execDetached([win.desktop.settingsCommand, "suspend"])
      }
    }
  }
  Component {
    id: systemPage
    Column {
      spacing: 24
      SettingGroup {
        title: "Device"
        Repeater {
          model: win.dataValue || []
          SettingRow {
            required property var modelData
            label: modelData[0]
            Caption { width: Math.min(260, implicitWidth); text: modelData[1]; color: Theme.secondary }
          }
        }
      }
      SettingGroup {
        title: "Live readings"
        Repeater {
          model: Stats.snapshot.rows
          SettingRow {
            required property var modelData
            label: modelData.label
            Caption { width: Math.min(225, implicitWidth); text: modelData.value; color: Theme.accent }
          }
        }
      }
      Component.onCompleted: Stats.subscribers++
      Component.onDestruction: Stats.subscribers--
    }
  }
  Component { id: wifi; RadioPage { page: "network" } }
  Component { id: bluetoothPage; RadioPage { page: "bluetooth" } }
  Component {
    id: keyboard
    InputPage {
      state: win.dataValue
      enabled: !!win.dataValue && !backend.running
      onApplySettings: args => win.refresh(args)
    }
  }
  Component {
    id: lists
    Column {
      id: browser
      spacing: 16
      property string selection: ""
      readonly property bool zones: win.page === "timezone"
      SettingGroup {
        visible: browser.zones
        SettingRow {
          label: browser.selection || win.dataValue?.current || "Time zone"
          detail: browser.selection ? "Current zone  ·  " + win.dataValue?.current : "Current time zone"
          ShellButton {
            enabled: !!browser.selection && !backend.running && browser.selection !== win.dataValue?.current
            selected: true
            text: "Apply"
            onClicked: win.refresh([browser.selection])
          }
        }
      }
      SearchBox {
        id: filter
        width: parent.width
        placeholderText: browser.zones ? "Search cities and regions" : "Search shortcuts"
      }
      ListView {
        id: entries
        width: parent.width
        height: Math.max(140, scroll.height - y - 12)
        clip: true
        ScrollBar.vertical: ScrollBar {}
        model: (browser.zones ? win.dataValue?.zones || [] : Array.isArray(win.dataValue) ? win.dataValue : [])
          .filter(item => String(item).replace(/_/g, " ").toLowerCase().includes(filter.text.toLowerCase()))
        delegate: SettingRow {
          id: parentRow
          required property var modelData
          width: entries.width - 12
          label: browser.zones ? modelData.replace(/_/g, " ") : modelData[1]
          Caption {
            visible: !browser.zones
            width: Math.min(230, implicitWidth)
            text: browser.zones ? "" : modelData[0]
            color: Theme.accent
          }
          RadioButton {
            visible: browser.zones
            checked: modelData === (browser.selection || win.dataValue?.current)
            Accessible.name: modelData.toString()
            onClicked: browser.selection = modelData
          }
          TapHandler {
            parent: parentRow
            enabled: browser.zones
            onTapped: browser.selection = parentRow.modelData
          }
        }
        Caption { visible: !entries.count && !backend.running; text: "No matches"; color: Theme.secondary }
      }
    }
  }
}
