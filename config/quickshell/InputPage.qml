import QtQuick
import QtQuick.Controls

Column {
  id: input
  required property var state
  signal applySettings(var args)
  spacing: Theme.gap * 2
  component Caption: Text {
    color: Theme.text
    font.family: Theme.font
    width: parent.width
    wrapMode: Text.Wrap
  }
  Caption { text: "Keyboard repeat delay (ms) and rate (keys per second)" }
  Flow {
    width: parent.width
    spacing: Theme.gap
    SpinBox { id: delay; from: 0; to: 65535; editable: true; value: input.state?.keyboard.delay ?? 0 }
    SpinBox { id: rate; from: 0; to: 1000; editable: true; value: input.state?.keyboard.rate ?? 0 }
    ShellButton { text: "Apply"; onClicked: input.applySettings([String(delay.value), String(rate.value)]) }
    ShellButton { text: "Restore defaults"; onClicked: input.applySettings(["restore"]) }
  }
  Repeater {
    model: input.state?.devices || []
    Column {
      id: pointer
      required property var modelData
      width: input.width
      spacing: Theme.gap
      Caption { text: pointer.modelData.name; color: Theme.accent }
      Caption { text: "Pointer speed   " + speed.value.toFixed(2) }
      Slider { id: speed; from: -1; to: 1; stepSize: 0.05; width: parent.width; value: pointer.modelData.speed }
      Flow {
        width: parent.width
        spacing: Theme.gap
        ShellButton {
          id: natural
          text: "Natural scrolling"
          visible: pointer.modelData.natural !== null
          checkable: true
          checked: !!pointer.modelData.natural
          selected: checked
        }
        ShellButton {
          id: tap
          text: "Tap to click"
          visible: pointer.modelData.tapping !== null
          checkable: true
          checked: !!pointer.modelData.tapping
          selected: checked
        }
        ShellButton {
          text: "Apply"
          onClicked: input.applySettings(["pointer", pointer.modelData.key,
            JSON.stringify({speed: speed.value, natural: natural.checked, tapping: tap.checked})])
        }
        ShellButton {
          text: "Restore defaults"
          onClicked: input.applySettings(["pointer", pointer.modelData.key, "{}", "restore"])
        }
      }
    }
  }
}
