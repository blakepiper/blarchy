import QtQuick

RadioSession {
  id: radio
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
          onClicked: radio.joinNetwork(network.modelData)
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
  Text { visible: radio.state.adapters?.length === 0; text: "No Bluetooth adapter detected"; color: Theme.text; font.family: Theme.font }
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
