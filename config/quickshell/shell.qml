import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

Scope {
  id: root
  readonly property string generation: Date.now().toString()
  property bool themeNoticeVisible: false
  property bool themeNoticeMounted: false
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
    function themeSwitched(): void {
      root.themeNoticeMounted = true
      root.themeNoticeVisible = true
      themeNoticeTimer.restart()
    }
    function launcher(): void { apps.visible = !apps.visible }
    function wallpaper(): void { picker.toggle(false) }
    function themes(): void { picker.toggle(true) }
    function settings(page: string): void { preferences.openPage(page) }
  }

  PanelWindow {
    id: themeNotice
    visible: root.themeNoticeMounted
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region { item: noticeCard }
    WlrLayershell.namespace: "theme-notice"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
      id: noticeLayer
      anchors.fill: parent
      opacity: root.themeNoticeVisible ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
      onOpacityChanged: if (opacity === 0 && !root.themeNoticeVisible) root.themeNoticeMounted = false

      Rectangle {
        id: noticeCard
        anchors.centerIn: parent
        width: 236
        height: 88
        radius: Theme.panelRadius
        color: "#000000"
        border.color: Theme.border
        border.width: 1

        Column {
          anchors.centerIn: parent
          spacing: 7
          Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: Quickshell.shellPath("theme-mark.svg")
            sourceSize.width: 88
            sourceSize.height: 23
            width: 88
            height: 23
            fillMode: Image.PreserveAspectFit
            smooth: true
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Theme switched"
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 13
          }
        }
      }
    }
  }

  Timer {
    id: themeNoticeTimer
    interval: 1800
    onTriggered: root.themeNoticeVisible = false
  }
  Connections {
    target: Quickshell
    function onReloadCompleted(): void { Quickshell.inhibitReloadPopup() }
    function onReloadFailed(): void { Quickshell.inhibitReloadPopup() }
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
