import QtQuick

Column {
  id: input
  required property var state
  signal applySettings(var args)
  spacing: 24
  SettingGroup {
    title: "Keyboard"
    SettingRow {
      label: "Repeat delay"
      detail: "Milliseconds before a held key repeats"
      Stepper { id: delay; from: 0; to: 65535; stepSize: 10; value: input.state?.keyboard.delay ?? 0 }
    }
    SettingRow {
      label: "Repeat rate"
      detail: "Characters per second"
      Stepper { id: rate; from: 0; to: 1000; value: input.state?.keyboard.rate ?? 0 }
    }
    SettingRow {
      ShellButton { quiet: true; text: "Restore defaults"; onClicked: input.applySettings(["restore"]) }
      ShellButton {
        text: "Apply"
        selected: true
        enabled: delay.value !== input.state?.keyboard.delay || rate.value !== input.state?.keyboard.rate
        onClicked: input.applySettings([String(delay.value), String(rate.value)])
      }
    }
  }
  Repeater {
    model: input.state?.devices || []
    SettingGroup {
      id: pointer
      required property var modelData
      title: modelData.name.replace(/[-_]/g, " ")
      SettingRow {
        label: "Pointer speed"
        detail: speed.value.toFixed(2)
        Level { id: speed; from: -1; to: 1; stepSize: 0.05; value: pointer.modelData.speed }
      }
      SettingRow {
        visible: pointer.modelData.natural !== null
        label: "Natural scrolling"
        SettingToggle { id: natural; checked: !!pointer.modelData.natural }
      }
      SettingRow {
        visible: pointer.modelData.tapping !== null
        label: "Tap to click"
        SettingToggle { id: tap; checked: !!pointer.modelData.tapping }
      }
      SettingRow {
        ShellButton {
          quiet: true
          text: "Restore defaults"
          onClicked: input.applySettings(["pointer", pointer.modelData.key, "{}", "restore"])
        }
        ShellButton {
          text: "Apply"
          selected: true
          enabled: speed.value !== pointer.modelData.speed || natural.checked !== !!pointer.modelData.natural ||
            tap.checked !== !!pointer.modelData.tapping
          onClicked: input.applySettings(["pointer", pointer.modelData.key,
            JSON.stringify({speed: speed.value, natural: natural.checked, tapping: tap.checked})])
        }
      }
    }
  }
}
