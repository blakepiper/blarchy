import QtQuick
import Quickshell
import Quickshell.Io

Column {
  id: picker
  required property var outputs
  signal refresh()
  width: parent.width
  spacing: Theme.gap
  readonly property string connected: Quickshell.screens.map(s => s.name).sort().join(",")
  onConnectedChanged: if (settle) settle.restart()
  Timer {
    id: settle
    interval: 1000
    onTriggered: if (!change.running) picker.refresh()
  }
  property bool confirming: false
  property string error: ""
  function preview(source, layout) {
    error = ""
    change.running = true
    change.write(JSON.stringify({source, layout, connected: outputs.map(o => o.name)}) + "\n")
  }
  Process {
    id: change
    command: [Quickshell.env("HOME") + "/.local/bin/desktop-settings-apply", "display-preview"]
    stdinEnabled: true
    stdout: SplitParser {
      onRead: line => picker.confirming = !!JSON.parse(line).ready
    }
    stderr: StdioCollector { onStreamFinished: picker.error = text.trim() }
    onExited: {
      picker.confirming = false
      picker.refresh()
    }
  }
  Repeater {
    model: picker.outputs
    Column {
      required property var modelData
      width: picker.width
      spacing: Theme.gap
      Text {
        width: parent.width
        text: (parent.modelData.identity || parent.modelData.name) + "   " +
          (parent.modelData.enabled ? parent.modelData.mode + "  ·  " + parent.modelData.rate + " Hz" : "Off")
        color: Theme.text
        font.family: Theme.font
        wrapMode: Text.Wrap
      }
      Flow {
        width: parent.width
        spacing: Theme.gap
        enabled: !change.running && Object.keys(parent.modelData.modes).length > 0
        visible: picker.outputs.length > 1
        ShellButton { text: "Use only this display"; onClicked: picker.preview(parent.parent.modelData.name, "only") }
        ShellButton { text: "Extend from here"; onClicked: picker.preview(parent.parent.modelData.name, "extend") }
        ShellButton { text: "Mirror from here"; onClicked: picker.preview(parent.parent.modelData.name, "mirror") }
      }
    }
  }
  Text {
    width: parent.width
    color: Theme.accent
    font.family: Theme.font
    wrapMode: Text.Wrap
    text: picker.confirming ? "Keep this layout? It will revert automatically after 15 seconds." : picker.error
    visible: text !== ""
  }
  Row {
    spacing: Theme.gap
    ShellButton { visible: !change.running; text: "Refresh displays"; onClicked: picker.refresh() }
    ShellButton { visible: picker.confirming; text: "Keep"; selected: true; onClicked: change.write("keep\n") }
    ShellButton { visible: picker.confirming; text: "Revert"; onClicked: change.write("revert\n") }
  }
}
