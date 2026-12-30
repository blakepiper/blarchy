import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
  id: root
  DesktopStatus { id: status }
  property bool barHidden: false
  property bool barOpaque: false
  IpcHandler {
    target: "bar"
    function setOpaque(opaque: bool): void {
      root.barOpaque = opaque
    }
    function setHidden(hidden: bool): void {
      root.barHidden = hidden
    }
  }

  Variants {
    model: root.barHidden ? [] : Quickshell.screens

    PanelWindow {
      id: panel
      readonly property bool barOpaque: root.barOpaque
      required property var modelData
      property string activeControl: ""
      property var systemStats: ({ rows: [] })
      Process {
        command: [Quickshell.env("HOME") + "/.local/bin/system-info"]
        running: controlsState.visible && panel.activeControl === "system"
        stdout: SplitParser {
          onRead: data => {
            try { panel.systemStats = JSON.parse(data); } catch (error) { console.warn("Invalid system info:", error); }
          }
        }
      }
      readonly property bool menuOpen: controlsState.visible
      function toggleControl(name) {
        if (name === "battery" && status.hasSettings) status.refreshPowerMode();
        calendarState.visible = false;
        if (activeControl === name && controlsState.visible) {
          controlsState.visible = false;
        } else {
          activeControl = name;
          if (name === "brightness" && status.canSetNightlight) status.refreshNightlight();
          controlsState.visible = true;
        }
      }
      function toggleCalendar() {
        controlsState.visible = false;
        calendarState.visible = !calendarState.visible;
      }
      screen: modelData
      anchors { top: true; left: true; right: true }
      implicitHeight: status.barHeight
      color: "transparent"
      mask: Region {}
      HyprlandFocusGrab {
        active: controlsState.visible || calendarState.visible
        windows: [panel, workspaceGlass, clockGlass, controlsGlass]
        onCleared: {
          controlsState.visible = false;
          calendarState.visible = false;
        }
      }

      function closeMenus() {
        controlsState.visible = false
        calendarState.visible = false
      }

      WorkspaceBar {
        id: workspaceGlass
        ownerPanel: panel
        implicitHeight: status.barHeight
      }
      ClockBar {
        id: clockGlass
        ownerPanel: panel
        desktop: status
        calendarPopup: calendarState
      }
      ControlsBar {
        id: controlsGlass
        ownerPanel: panel
        desktop: status
        controlPopup: controlsState
      }

      Scope {
        id: controlsState
        property bool visible: false
      }

      Scope {
        id: calendarState
        property bool visible: false
        property var displayedMonth: {
          const now = new Date();
          return new Date(now.getFullYear(), now.getMonth(), 1);
        }
        readonly property int daysInMonth: new Date(
          displayedMonth.getFullYear(), displayedMonth.getMonth() + 1, 0).getDate()
        readonly property int firstWeekday: displayedMonth.getDay()

        function changeMonth(offset) {
          displayedMonth = new Date(
            displayedMonth.getFullYear(), displayedMonth.getMonth() + offset, 1);
        }

      }
    }
  }
}
