import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland

PanelWindow {
  id: controlsGlass
  required property var ownerPanel
  required property DesktopStatus desktop
  required property var controlPopup
  screen: ownerPanel.screen
  WlrLayershell.namespace: "desktop-controls-glass"
  anchors { top: true; right: true }
  margins.right: 10
  exclusionMode: ExclusionMode.Ignore
  focusable: false
  color: "transparent"
  property real expansion: controlPopup.visible ? 1 : 0
  property real expandedWidth: ownerPanel.activeControl === "system" ? 264 : 190
  Behavior on expandedWidth {
    NumberAnimation { duration: Theme.motion; easing.type: Easing.OutCubic }
  }
  property real menuHeight: cardColumn.implicitHeight + 24
  Behavior on expansion {
    NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic }
  }
  Behavior on menuHeight {
    NumberAnimation { duration: Theme.motion; easing.type: Easing.OutCubic }
  }
  // The input mask follows the card, including when the menu is closed.
  implicitWidth: Math.max(264, controlsRow.implicitWidth + 24)
  implicitHeight: Math.min(340, ownerPanel.screen.height)
  mask: Region { item: controlsCard }
  Item {
    id: controlsCard
    anchors.right: parent.right
    y: 3
    width: controlsRow.implicitWidth + 24
      + Math.max(0, controlsGlass.expandedWidth - controlsRow.implicitWidth - 24) * controlsGlass.expansion
    height: 30 + controlsGlass.menuHeight * controlsGlass.expansion
    clip: true
    readonly property var selectedButton: ownerPanel.activeControl === "system" ? systemControl
      : ownerPanel.activeControl === "power" ? powerControl
      : ownerPanel.activeControl === "battery" ? batteryControl
      : ownerPanel.activeControl === "brightness" ? brightnessControl : volumeControl
    readonly property real tabCenter: controlsRow.x + tabOffset
    property real tabOffset: selectedButton.x + selectedButton.width / 2
    Behavior on tabOffset {
      NumberAnimation { duration: Theme.motion; easing.type: Easing.OutCubic }
    }
    // Keep the menu edge flat while joining the selected tab without a seam.
    readonly property string outline: {
      const p = controlsGlass.expansion;
      const inset = 0.5;
      const w = width - 2 * inset, h = height - 2 * inset;
      const center = tabCenter - inset;
      const left = Math.max(0, center - 22) * p;
      const right = w + (Math.min(w, center + 22) - w) * p;
      const r = 12;
      const headerBottom = 30 - 2 * inset;
      const bodyHeight = Math.max(0, h - headerBottom);
      const bottomRadius = Math.min(r, bodyHeight / 2);
      const sr = Math.min(8, (w - right) / 2);
      const sl = Math.min(8, left / 2);
      const bodyRightRadius = Math.min(r, bodyHeight / 2, w - right - sr);
      const bodyLeftRadius = Math.min(r, bodyHeight / 2, left - sl);
      if (p < 0.001)
        return `M ${inset+15} ${inset} H ${w-15+inset} Q ${w+inset} ${inset} ${w+inset} ${15+inset}`
          + ` Q ${w+inset} ${h+inset} ${w-15+inset} ${h+inset} H ${15+inset}`
          + ` Q ${inset} ${h+inset} ${inset} ${15+inset} Q ${inset} ${inset} ${15+inset} ${inset} Z`;
      return `M ${left+r+inset} ${inset} H ${right-r+inset} Q ${right+inset} ${inset} ${right+inset} ${r+inset}`
        + ` V ${headerBottom-sr+inset} Q ${right+inset} ${headerBottom+inset} ${right+sr+inset} ${headerBottom+inset}`
        + ` H ${w-bodyRightRadius+inset} Q ${w+inset} ${headerBottom+inset} ${w+inset} ${headerBottom+bodyRightRadius+inset}`
        + ` V ${h-bottomRadius+inset} Q ${w+inset} ${h+inset} ${w-bottomRadius+inset} ${h+inset}`
        + ` H ${bottomRadius+inset} Q ${inset} ${h+inset} ${inset} ${h-bottomRadius+inset}`
        + ` V ${headerBottom+bodyLeftRadius+inset} Q ${inset} ${headerBottom+inset} ${bodyLeftRadius+inset} ${headerBottom+inset}`
        + ` H ${left-sl+inset} Q ${left+inset} ${headerBottom+inset} ${left+inset} ${headerBottom-sl+inset}`
        + ` V ${r+inset} Q ${left+inset} ${inset} ${left+r+inset} ${inset} Z`;
    }
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        fillColor: ownerPanel.barOpaque ? Theme.surface : Theme.glass
        strokeColor: Theme.border
        strokeWidth: 1
        PathSvg { path: controlsCard.outline }
      }
    }
    Row {
      id: controlsRow
      anchors.right: parent.right
      anchors.rightMargin: 12
      // Keep the icons centered in the fixed-height header as the card expands.
      y: (30 - height) / 2
      spacing: 10

      StatusButton {
        owner: ownerPanel
        id: systemControl
        action: "system"
        hint: "System information"
        outline: "M5 3H19Q22 3 22 6V15Q22 18 19 18H14V20H17V22H7V20H10V18H5Q2 18 2 15V6Q2 3 5 3Z"
          + " M5 11H8L10 7L13 12L14 10H19V12H15L13 16L10 11L9 13H5Z"
      }

      StatusButton {
        owner: ownerPanel
        id: batteryControl
        action: "battery"
        visible: desktop.battery !== ""
        hint: desktop.battery + "% · " + desktop.batteryStatus
        readonly property real level: 4 + 13 * Math.min(1, Math.max(0, Number(desktop.battery) / 100))
        outline: "M4 5H17Q20 5 20 8V16Q20 19 17 19H4Q1 19 1 16V8Q1 5 4 5Z M21 9Q24 9 24 12Q24 15 21 15Z"
          + (desktop.batteryStatus === "Charging" ? " M12 6L6 13H10L9 18L15 10H11Z"
             : ` M${level} 8H17V16H${level}Z`)
      }

      StatusButton {
        owner: ownerPanel
        id: volumeControl
        action: "volume"
        readonly property var audio: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio
          ? Pipewire.defaultAudioSink.audio : null
        hint: !audio || audio.muted ? "Muted" : "Volume " + Math.round(audio.volume * 100) + "%"
        outline: "M2 8H6L11 4Q13 3 13 5V19Q13 21 11 20L6 16H2Q1 16 1 15V9Q1 8 2 8Z"
          + (!audio || audio.muted || audio.volume === 0
             ? " M15 9L17 7L19 10L22 7L24 9L21 12L24 15L22 17L19 14L17 17L15 15L18 12Z"
             : " M15 9L17 7Q22 12 17 17L15 15Q18 12 15 9Z"
               + (audio.volume > 0.45 ? " M18 5L20 3Q28 12 20 21L18 19Q25 12 18 5Z" : ""))
        onScrolled: delta => {
          if (audio) audio.volume = Math.max(0, Math.min(1, audio.volume + (delta > 0 ? 0.05 : -0.05)));
        }
      }

      StatusButton {
        owner: ownerPanel
        id: brightnessControl
        action: "brightness"
        visible: desktop.brightness !== "" || desktop.canSetNightlight
        hint: desktop.brightness === "" ? "Night light" : "Brightness " + desktop.brightness + "%"
        outline: "M12 0L14.4 4.6L19.7 2.3L19.3 8L24 9.8L20.4 14L22.5 19L17 19.2L15 24L12 20.6L9 24L7 19.2L1.5 19L3.6 14L0 9.8L4.7 8L4.3 2.3L9.6 4.6Z"
          + " M12 5.5A6.5 6.5 0 1 0 12 18.5A6.5 6.5 0 1 0 12 5.5Z M12 7A5 5 0 1 0 12 17A5 5 0 1 0 12 7Z"
        onScrolled: delta => {
          if (desktop.canSetBrightness && desktop.brightness !== "")
            desktop.stepBrightness(delta > 0 ? "5%+" : "5%-");
        }
      }

      StatusButton {
        owner: ownerPanel
        id: powerControl
        action: "power"
        hint: "Session and power"
        outline: "M10.5 2A1.5 1.5 0 0 1 13.5 2V11A1.5 1.5 0 0 1 10.5 11Z"
          + " M7.5 3.5A10 10 0 1 0 16.5 3.5L15 6.3A7 7 0 1 1 9 6.3Z"
      }
    }

    Column {
      id: cardColumn
      x: parent.width - width - 12
      y: 42 - 10 * (1 - controlsGlass.expansion)
      width: ownerPanel.activeControl === "system" ? 240 : 166
      opacity: Math.max(0, (controlsGlass.expansion - 0.25) / 0.75)
      visible: controlsGlass.expansion > 0
      enabled: controlPopup.visible
      spacing: 8

      SessionMenu {
        visible: ownerPanel.activeControl === "power"
        actions: desktop.sessionActions
        popup: controlPopup
      }
      SystemMenu {
        visible: ownerPanel.activeControl === "system"
        subscribed: controlPopup.visible && ownerPanel.activeControl === "system"
        availableHeight: controlsGlass.height
      }
      BatteryMenu {
        visible: ownerPanel.activeControl === "battery" && desktop.battery !== ""
        desktop: controlsGlass.desktop
      }
      VolumeMenu {
        visible: ownerPanel.activeControl === "volume"
        audio: volumeControl.audio
      }
      BrightnessMenu {
        visible: ownerPanel.activeControl === "brightness" && (desktop.brightness !== "" || desktop.canSetNightlight)
        desktop: controlsGlass.desktop
      }
    }
  }
}
