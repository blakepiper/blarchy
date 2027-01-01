import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
  id: root
  readonly property string generation: Date.now().toString()
  DesktopStatus {
    id: status
    monitoring: !root.barHidden || (preferences.visible && ["display", "power"].includes(preferences.page))
  }
  Launcher { id: apps; opaque: root.barOpaque }
  DesktopCarousel { id: picker }
  SettingsWindow { id: preferences; onShowThemes: picker.toggle(true); desktop: status; opaque: root.barOpaque }
  IpcHandler {
    target: "desktop"
    function generationId(): string { return root.generation }
    function refreshTheme(): void { Qt.callLater(() => Quickshell.reload(false)) }
    function launcher(): void { apps.visible = !apps.visible }
    function wallpaper(): void { picker.toggle(false) }
    function themes(): void { picker.toggle(true) }
    function settings(page: string): void { preferences.openPage(page) }
  }
  property bool barHidden: false
  property bool barOpaque: false
  IpcHandler {
    target: "bar"
    function isOpaque(): bool { return root.barOpaque }
    function setOpaque(opaque: bool): void {
      root.barOpaque = opaque
    }
    function setHidden(hidden: bool): void {
      root.barHidden = hidden
    }
  }

  Bar { status: status; barHidden: root.barHidden; barOpaque: root.barOpaque }
}
