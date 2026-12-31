import QtQuick
import QtQuick.Controls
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
    request({source, layout, connected: outputs.map(o => o.name)})
  }
  function request(payload) {
    if (change.running) return
    error = ""
    change.running = true
    change.write(JSON.stringify(payload) + "\n")
  }
  function applyLayout() {
    const plan = []
    for (let i = 0; i < cards.count; i++) {
      const item = cards.itemAt(i)
      if (Object.keys(item.modelData.modes).length) plan.push(item.settings())
    }
    request({plan: {layout: mirror.checked ? "mirror" : "extend", outputs: plan}})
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
    id: cards
    model: picker.outputs
    Column {
      id: card
      required property var modelData
      function settings() {
        return {name: modelData.name, enabled: active.checked, primary: primary.checked && active.checked,
          mode: resolution.currentText, rate: rate.currentText, rotation: rotation.currentText,
          scale: scaleBox.value / 100, x: leftPos.value, y: topPos.value}
      }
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
        enabled: !change.running && Object.keys(card.modelData.modes).length > 0
        ShellButton {
          id: active
          text: "Enabled"
          checkable: true
          checked: card.modelData.enabled
          selected: checked
        }
        ShellButton {
          id: primary
          text: "Main"
          enabled: active.checked
          checkable: true
          ButtonGroup.group: mainGroup
          checked: card.modelData.primary
          selected: checked
        }
        ComboBox {
          id: resolution
          width: 156
          model: Object.keys(card.modelData.modes)
          currentIndex: Math.max(0, model.indexOf(card.modelData.mode))
        }
        ComboBox {
          id: rate
          model: (card.modelData.modes[resolution.currentText] || []).slice().sort((a,b) => Number(b) - Number(a))
          currentIndex: Math.max(0, model.indexOf(card.modelData.rate))
          displayText: currentText + " Hz"
        }
        ShellButton { text: "Fastest"; onClicked: rate.currentIndex = 0 }
        ComboBox {
          id: rotation
          model: ["normal", "left", "right", "inverted", "flipped", "flipped-left", "flipped-right", "flipped-inverted"]
          currentIndex: model.indexOf(card.modelData.rotation)
        }
        SpinBox {
          id: scaleBox
          from: 50; to: 400; stepSize: 5; value: Math.round(card.modelData.scale * 100)
          textFromValue: v => v + "%"
        }
        SpinBox {
          id: leftPos
          visible: !mirror.checked
          from: -16384; to: 16384; editable: true; value: card.modelData.x
          textFromValue: v => "X " + v
          valueFromText: t => parseInt(t.replace("X ", ""))
        }
        SpinBox {
          id: topPos
          visible: !mirror.checked
          from: -16384; to: 16384; editable: true; value: card.modelData.y
          textFromValue: v => "Y " + v
          valueFromText: t => parseInt(t.replace("Y ", ""))
        }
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
  ButtonGroup { id: mainGroup }
  Flow {
    width: parent.width
    spacing: Theme.gap
    enabled: !change.running
    ShellButton {
      id: mirror
      text: "Mirror"
      checkable: true
      checked: picker.outputs.some(o => !!o.mirror)
      selected: checked
    }
    ShellButton { text: "Apply layout"; enabled: !!mainGroup.checkedButton; onClicked: picker.applyLayout() }
    ShellButton { text: "Restore defaults"; onClicked: picker.request({restore: true}) }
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
