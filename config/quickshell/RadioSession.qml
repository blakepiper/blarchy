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
  function joinNetwork(n) {
    if (n.active) send("disconnect", n.active_uuid)
    else if (!n.saved && ["wpa", "sae"].includes(n.security))
      ask("join", n.path, "Password for " + n.name, true)
    else send("join", n.path)
  }
}
