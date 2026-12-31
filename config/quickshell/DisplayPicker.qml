import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Column {
  id: picker
  required property var outputs
  signal refresh()
  width: parent.width
  spacing: 20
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
  ButtonGroup { id: mainGroup }
  Repeater {
    id: cards
    model: picker.outputs
    SettingGroup {
      id: card
      required property var modelData
      readonly property bool multiple: picker.outputs.length > 1
      title: modelData.identity || modelData.name
      function settings() {
        return {name: modelData.name, enabled: active.checked, primary: primary.checked && active.checked,
          mode: resolution.currentText, rate: rate.currentText, rotation: rotation.model[rotation.currentIndex],
          scale: scaleBox.value / 100, x: leftPos.value, y: topPos.value}
      }
      enabled: !change.running && Object.keys(modelData.modes).length > 0
      SettingRow {
        visible: card.multiple
        label: card.modelData.name
        detail: primary.checked ? "Main display" : active.checked ? "Connected" : "Off"
        ShellButton {
          id: primary
          visible: !checked && active.checked
          checkable: true
          ButtonGroup.group: mainGroup
          checked: card.modelData.primary
          text: "Make main"
        }
        SettingToggle { id: active; enabled: !primary.checked; checked: card.modelData.enabled }
      }
      SettingRow {
        visible: card.multiple
        label: "Quick layout"
        Choice {
          model: ["Choose layout…", "Use only this display", "Extend from here", "Mirror from here"]
          onActivated: i => {
            if (i) picker.preview(card.modelData.name, ["", "only", "extend", "mirror"][i])
            currentIndex = 0
          }
        }
      }
      SettingRow {
        visible: active.checked
        label: "Resolution"
        Choice {
          id: resolution
          model: Object.keys(card.modelData.modes)
          currentIndex: Math.max(0, model.indexOf(card.modelData.mode))
        }
      }
      SettingRow {
        visible: active.checked
        label: "Refresh rate"
        ShellButton {
          visible: rate.count > 1 && rate.currentIndex !== 0
          text: "Fastest"
          quiet: true
          onClicked: rate.currentIndex = 0
        }
        Choice {
          id: rate
          model: (card.modelData.modes[resolution.currentText] || []).slice().sort((a,b) => Number(b) - Number(a))
          currentIndex: Math.max(0, model.indexOf(card.modelData.rate))
          displayText: currentText + " Hz"
        }
      }
      SettingRow {
        label: "Scale"
        visible: active.checked
        Stepper {
          id: scaleBox
          from: 50
          to: 400
          stepSize: 5
          value: Math.round(card.modelData.scale * 100)
          suffix: "%"
        }
      }
      SettingRow {
        label: "Rotation"
        visible: active.checked
        Choice {
          id: rotation
          model: ["normal", "left", "right", "inverted", "flipped", "flipped-left", "flipped-right", "flipped-inverted"]
          currentIndex: model.indexOf(card.modelData.rotation)
          displayText: currentText.charAt(0).toUpperCase() + currentText.slice(1)
        }
      }
      SettingRow {
        visible: active.checked && card.multiple && !mirror.checked
        label: "Horizontal position"
        Stepper { id: leftPos; from: -16384; to: 16384; value: card.modelData.x }
      }
      SettingRow {
        visible: active.checked && card.multiple && !mirror.checked
        label: "Vertical position"
        Stepper { id: topPos; from: -16384; to: 16384; value: card.modelData.y }
      }
    }
  }
  SettingGroup {
    visible: picker.outputs.length > 1
    SettingRow {
      label: "Mirror displays"
      SettingToggle { id: mirror; checked: picker.outputs.some(o => !!o.mirror) }
    }
  }
  Text {
    width: parent.width
    color: Theme.accent
    font.family: Theme.font
    wrapMode: Text.Wrap
    text: picker.error
    visible: !!text
  }
  Flow {
    width: parent.width
    spacing: 12
    enabled: !change.running
    ShellButton { text: "Apply layout"; selected: true; enabled: !!mainGroup.checkedButton; onClicked: picker.applyLayout() }
    ShellButton { text: "Restore defaults"; onClicked: picker.request({restore: true}) }
    ShellButton { quiet: true; text: "Refresh displays"; onClicked: picker.refresh() }
  }
  Dialog {
    font.family: Theme.font
    id: confirmation
    parent: Overlay.overlay
    anchors.centerIn: parent
    modal: true
    visible: picker.confirming
    title: "Keep this display layout?"
    standardButtons: Dialog.Yes | Dialog.No
    property int seconds: 15
    onOpened: seconds = 15
    onAccepted: change.write("keep\n")
    onRejected: change.write("revert\n")
    Timer { interval: 1000; running: confirmation.visible; repeat: true; onTriggered: confirmation.seconds-- }
    Label { text: "Reverting in " + Math.max(0, confirmation.seconds) + " seconds." }
  }
}
