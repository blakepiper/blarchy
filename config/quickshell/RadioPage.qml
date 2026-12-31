import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Column {
  id: radio
  required property string page
  property var state: ({})
  property string message: ""
  property var question: null
  spacing: 24
  function send(action, key = "", value = null) {
    message = ""
    worker.write(JSON.stringify([action, key, value]) + "\n")
  }
  function ask(action, key, text, entry = false) {
    question = {action, key, message: text, entry}
  }
  Process {
    id: worker
    command: ["python3", "-B", Quickshell.shellPath("../hypr/desktop-settings/radio_session.py"), radio.page]
    stdinEnabled: true
    running: true
    stdout: SplitParser {
      onRead: line => {
        const event = JSON.parse(line)
        if (event.state) radio.state = event.state
        if ("message" in event) radio.message = event.message
        if ("prompt" in event) radio.question = event.prompt
      }
    }
    stderr: StdioCollector { onStreamFinished: if (text.trim()) radio.message = text.trim() }
  }
  component LabelText: Text {
    width: parent.width
    wrapMode: Text.Wrap
    textFormat: Text.PlainText
    font.family: Theme.font
    color: Theme.text
  }
  LabelText { visible: !!text; text: radio.message }
  Dialog {
    font.family: Theme.font
    id: prompt
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(450, parent.width - 24)
    modal: true
    visible: radio.question !== null
    title: radio.question?.title || "Confirm"
    standardButtons: Dialog.Ok | Dialog.Cancel
    onOpened: if (secret.visible) secret.forceActiveFocus()
    onAccepted: {
      const q = radio.question
      radio.send(q.action || "answer", q.key || "", q.entry ? secret.text : true)
      radio.question = null
    }
    onRejected: {
      if (!radio.question?.action) radio.send("answer")
      radio.question = null
    }
    onClosed: secret.clear()
    contentItem: Column {
      spacing: Theme.gap
      Text {
        font.family: Theme.font
        width: parent.width
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        text: radio.question?.message || ""
        color: prompt.palette.text
      }
      TextField {
        id: secret
        visible: !!radio.question?.entry
        width: parent.width
        echoMode: TextInput.Password
        onAccepted: prompt.accept()
      }
    }
  }
  SettingGroup {
    visible: radio.page === "network"
    SettingRow {
      label: "Wi-Fi"
      detail: radio.state.available ? "" : "Adapter unavailable"
      ShellButton { text: "Scan"; quiet: true; enabled: !!radio.state.enabled; onClicked: radio.send("scan") }
      SettingToggle {
        enabled: !!radio.state.available
        checked: !!radio.state.enabled
        onToggled: radio.send("toggle", "", checked)
      }
    }
    Repeater {
      model: radio.state.wired || []
      SettingRow {
        required property var modelData
        label: modelData.name
        detail: [modelData.status, modelData.address].filter(Boolean).join("   ·   ")
      }
    }
  }
  SettingGroup {
    title: "Nearby networks"
    visible: !!radio.state.networks?.length
    Repeater {
      model: radio.state.networks || []
      SettingRow {
        id: network
        required property var modelData
        label: modelData.name
        detail: modelData.strength + "%   ·   " + modelData.security.toUpperCase() + (modelData.active ? "   ·   Connected" : "")
        ShellButton {
          text: network.modelData.active ? "Disconnect" : network.modelData.connecting ? "Connecting…" : "Connect"
          enabled: !network.modelData.connecting && !network.modelData.disconnecting
          onClicked: {
            const n = network.modelData
            if (n.active) radio.send("disconnect", n.active_uuid)
            else if (!n.saved && ["wpa", "sae"].includes(n.security))
              radio.ask("join", n.path, "Password for " + n.name, true)
            else radio.send("join", n.path)
          }
        }
      }
    }
  }
  SettingGroup {
    title: "Saved connections"
    visible: !!radio.state.profiles?.length
    Repeater {
      model: radio.state.profiles || []
      SettingRow {
        id: profile
        required property var modelData
        label: modelData.name
        ShellButton {
          visible: profile.modelData.active || profile.modelData.available
          text: profile.modelData.active ? "Disconnect" : "Connect"
          onClicked: radio.send(profile.modelData.active ? "disconnect" : "activate", profile.modelData.uuid)
        }
        ShellButton {
          quiet: true
          text: "Forget"
          onClicked: radio.ask("forget", profile.modelData.uuid, "Forget " + profile.modelData.name + "?")
        }
      }
    }
  }
  LabelText { visible: radio.state.adapters?.length === 0; text: "No Bluetooth adapter detected" }
  SettingGroup {
    visible: !!radio.state.adapters?.length
    Repeater {
      model: radio.state.adapters || []
      SettingRow {
        id: adapter
        required property var modelData
        label: modelData.name
        ShellButton {
          text: adapter.modelData.scanning ? "Stop scanning" : "Scan"
          enabled: adapter.modelData.powered
          onClicked: radio.send(adapter.modelData.scanning ? "stop" : "scan", adapter.modelData.path)
        }
        SettingToggle {
          checked: adapter.modelData.powered
          onToggled: radio.send("toggle", adapter.modelData.path, checked)
        }
      }
    }
  }
  SettingGroup {
    visible: !!radio.state.devices?.length
    title: "Devices"
    Repeater {
      model: radio.state.devices || []
      SettingRow {
        id: device
        required property var modelData
        label: modelData.name
        detail: modelData.connected ? "Connected" : modelData.paired ? "Paired" : "Nearby"
        ShellButton {
          text: !device.modelData.paired ? "Pair" : device.modelData.connected ? "Disconnect" : "Connect"
          onClicked: radio.send(text, device.modelData.path)
        }
        ShellButton {
          visible: device.modelData.paired
          quiet: true
          text: "Forget"
          onClicked: radio.ask("RemoveDevice", device.modelData.path, "Forget " + device.modelData.name + "?")
        }
      }
    }
  }
  ShellButton { text: "Refresh"; quiet: true; onClicked: radio.send("refresh") }
}
