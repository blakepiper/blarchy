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
  spacing: Theme.gap * 2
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
  Row {
    visible: radio.page === "network"
    spacing: Theme.gap
    ShellButton {
      text: radio.state.enabled ? "Disable Wi-Fi" : "Enable Wi-Fi"
      enabled: !!radio.state.available
      onClicked: radio.send("toggle", "", !radio.state.enabled)
    }
    ShellButton { text: "Scan"; enabled: !!radio.state.enabled; onClicked: radio.send("scan") }
    ShellButton { text: "Refresh"; onClicked: radio.send("refresh") }
  }
  Repeater {
    model: radio.state.wired || []
    LabelText {
      required property var modelData
      text: [modelData.name, modelData.status, modelData.address].join("  ")
    }
  }
  Repeater {
    model: radio.state.networks || []
    ShellButton {
      required property var modelData
      width: radio.width
      selected: modelData.active
      text: modelData.name + "   " + modelData.strength + "%   " + modelData.security +
        (selected ? "   Disconnect" : modelData.connecting ? "   Connecting…" : "")
      onClicked: {
        const n = modelData
        if (n.active) radio.send("disconnect", n.active_uuid)
        else if (!n.saved && ["wpa", "sae"].includes(n.security))
          radio.ask("join", n.path, "Password for " + n.name, true)
        else radio.send("join", n.path)
      }
    }
  }
  LabelText { visible: !!radio.state.profiles?.length; text: "Saved connections" }
  Repeater {
    model: radio.state.profiles || []
    Row {
      id: profile
      required property var modelData
      spacing: Theme.gap
      ShellButton {
        width: Math.max(100, radio.width - forget.width - Theme.gap)
        selected: profile.modelData.active
        enabled: selected || profile.modelData.available
        text: profile.modelData.name + (selected ? "   Disconnect" : "   Connect")
        onClicked: radio.send(selected ? "disconnect" : "activate", profile.modelData.uuid)
      }
      ShellButton {
        id: forget
        text: "Forget"
        onClicked: radio.ask("forget", profile.modelData.uuid, "Forget " + profile.modelData.name + "?")
      }
    }
  }
  LabelText { visible: radio.state.adapters?.length === 0; text: "No Bluetooth adapter detected" }
  Repeater {
    model: radio.state.adapters || []
    Flow {
      id: adapter
      required property var modelData
      width: radio.width
      spacing: Theme.gap
      ShellButton {
        text: (adapter.modelData.powered ? "Disable " : "Enable ") + adapter.modelData.name
        onClicked: radio.send("toggle", adapter.modelData.path, !adapter.modelData.powered)
      }
      ShellButton {
        text: adapter.modelData.scanning ? "Stop scanning" : "Scan"
        enabled: adapter.modelData.powered
        onClicked: radio.send(adapter.modelData.scanning ? "stop" : "scan", adapter.modelData.path)
      }
    }
  }
  Repeater {
    model: radio.state.devices || []
    Flow {
      id: device
      required property var modelData
      width: radio.width
      spacing: Theme.gap
      LabelText { text: device.modelData.name }
      ShellButton {
        text: !device.modelData.paired ? "Pair" : device.modelData.connected ? "Disconnect" : "Connect"
        onClicked: radio.send(text, device.modelData.path)
      }
      ShellButton {
        visible: device.modelData.paired
        text: "Forget"
        onClicked: radio.ask("RemoveDevice", device.modelData.path, "Forget " + device.modelData.name + "?")
      }
    }
  }
}
