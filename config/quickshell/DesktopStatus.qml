import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Scope {
  id: root
  required property bool monitoring
  readonly property int barHeight: 36
  readonly property string settingsCommand: Quickshell.env("HOME") + "/.local/bin/desktop-settings-apply"

  property var sessionActions: []
  Process {
    command: [Quickshell.env("HOME") + "/.local/bin/control-menu", "--list"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: root.sessionActions = text.trim().split("\n").map(line => line.split("\t"))
    }
  }

  property string battery: ""
  property string batteryStatus: ""
  property string batteryEta: ""
  property string brightness: ""
  property bool canSetBrightness: false
  property bool canSetNightlight: false
  property bool hasSettings: false
  property string powerMode: ""
  property var powerProfiles: []
  readonly property var profileButtons: [
    { label: "Saver", value: "power-saver" },
    { label: "Balanced", value: "balanced" },
    { label: "Performance", value: "performance" }
  ].filter(profile => powerProfiles.includes(profile.value))
  property int nightlightLevel: 0
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property date currentDate: clock.date

  // Wait for the dock to settle before selecting a wallpaper resolution.
  readonly property string geometryKey: Quickshell.screens.map(s =>
    s.name + ":" + s.width + "x" + s.height + "@" + s.devicePixelRatio).sort().join(",")
  onGeometryKeyChanged: if (wallpaperDelay) wallpaperDelay.restart()
  Timer {
    id: wallpaperDelay
    interval: 1200
    onTriggered: wallpaperRefresh.running = true
  }
  Process {
    id: wallpaperRefresh
    command: ["python3", "-B", (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
      + "/hypr/desktop-settings/background.py", "--refresh"]
  }

  PwObjectTracker {
    objects: [Pipewire.defaultAudioSink]
  }

  Process {
    id: statusProcess
    command: [Quickshell.env("HOME") + "/.local/bin/desktop-status"]
    stdout: StdioCollector {
      onStreamFinished: {
        const status = {};
        for (const line of this.text.trim().split("\n")) {
          const separator = line.indexOf("=");
          if (separator < 0) continue;
          status[line.slice(0, separator)] = line.slice(separator + 1);
        }
        root.battery = status.battery || "";
        root.batteryStatus = status.battery_status || "";
        root.batteryEta = status.battery_eta || "";
        root.brightness = status.brightness || "";
        root.canSetBrightness = status.can_set_brightness === "yes";
        root.canSetNightlight = status.can_set_nightlight === "yes";
        root.hasSettings = status.has_settings === "yes";
      }
    }
  }

  onMonitoringChanged: if (monitoring) updateStatus.restart()
  Component.onCompleted: if (monitoring) updateStatus.restart()
  Timer {
    id: updateStatus
    interval: 80
    onTriggered: if (root.monitoring) statusProcess.running = true
  }
  Connections {
    target: UPower.displayDevice
    function onPercentageChanged() { updateStatus.restart(); }
    function onStateChanged() { updateStatus.restart(); }
    function onTimeToEmptyChanged() { updateStatus.restart(); }
    function onTimeToFullChanged() { updateStatus.restart(); }
  }
  Connections {
    target: PowerProfiles
    function onProfileChanged() { if (root.hasSettings) powerModeProcess.running = true; }
  }
  Process {
    id: deviceEvents
    command: ["udevadm", "monitor", "--udev", "--subsystem-match=backlight", "--subsystem-match=power_supply"]
    running: root.monitoring
    stdout: SplitParser {
      onRead: data => { if (data.startsWith("UDEV")) updateStatus.restart(); }
    }
  }
  // Reconcile missed events, including devices without a working event source.
  Timer {
    interval: deviceEvents.running && (!root.battery || UPower.displayDevice.ready) ? 60000 : 5000
    running: root.monitoring
    repeat: true
    onTriggered: updateStatus.restart()
  }

  Process {
    id: brightnessProcess
    onExited: updateStatus.restart()
  }

  Process {
    id: powerModeProcess
    command: [root.settingsCommand, "power-profiles"]
    running: root.hasSettings && root.battery !== ""
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const result = JSON.parse(this.text);
          root.powerMode = result.available ? result.active : "";
          root.powerProfiles = result.available ? result.profiles : [];
        } catch (error) {
          root.powerMode = "";
          root.powerProfiles = [];
          console.warn("Invalid power profiles:", error);
        }
      }
    }
  }

  Process {
    id: powerModeSetProcess
    onExited: powerModeProcess.running = true
  }

  Process {
    id: nightlightRead
    command: [root.settingsCommand, "nightlight-level"]
    stdout: StdioCollector {
      onStreamFinished: {
        const level = Number(this.text.trim());
        if (this.text.trim() !== "" && isFinite(level)
          && !nightlightDebounce.running && !nightlightSet.running)
          root.nightlightLevel = Math.max(0, Math.min(100, level));
      }
    }
  }
  Process {
    id: nightlightSet
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) nightlightRead.running = true;
    }
  }
  Timer {
    id: nightlightDebounce
    interval: 250
    onTriggered: {
      if (nightlightSet.running) { restart(); return; }
      nightlightSet.exec([root.settingsCommand, "nightlight-level",
        "--intensity", root.nightlightLevel.toString()]);
    }
  }

  function refreshPowerMode() { powerModeProcess.running = true }
  function refreshNightlight() { nightlightRead.running = true }
  function setPowerMode(mode) {
    powerModeSetProcess.exec([settingsCommand, "power-mode", mode])
  }
  function stepBrightness(step) {
    brightnessProcess.exec(["brightnessctl", "--class=backlight", "set", step])
  }
  function setBrightness(value) {
    brightnessProcess.exec(["brightnessctl", "--class=backlight", "--min-value=1", "set", value])
  }
  function setNightlight(level) {
    nightlightLevel = level
    nightlightDebounce.restart()
  }
}
