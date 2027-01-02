import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
  id: workspaceGlass
  required property var ownerPanel
  screen: ownerPanel.screen
  WlrLayershell.namespace: "desktop-workspace-glass"
  anchors { top: true; left: true }
  margins.left: 10
  exclusionMode: ExclusionMode.Ignore
  focusable: false
  color: "transparent"
  implicitWidth: Math.ceil(capsule.width)
  // Quickshell updates these bindings directly from Hyprland's event socket.
  readonly property int currentWorkspaceId: Hyprland.focusedWorkspace?.id ?? 0
  readonly property var numberedWorkspaces: Hyprland.workspaces.values
    .filter(workspace => workspace.id > 0)
    .sort((a, b) => a.id - b.id)

  mask: Region { item: capsule }

  Rectangle {
    id: capsule
    anchors.verticalCenter: parent.verticalCenter
    width: 44 + workspaceList.width + 8
    height: 30
    radius: Theme.panelRadius
    color: ownerPanel.barOpaque ? Theme.surface : Theme.glass
    border.color: "#40c0caf5"
    border.width: 1

    Image {
      x: 6.5
      width: 26
      height: 26
      anchors.verticalCenter: parent.verticalCenter
      anchors.verticalCenterOffset: -0.8
      source: "arch-white.png"
      sourceSize: Qt.size(64, 64)
      fillMode: Image.PreserveAspectFit
      mipmap: true
    }
    Rectangle {
      x: 39
      anchors.verticalCenter: parent.verticalCenter
      width: 1
      height: 14
      color: "#33c0caf5"
    }
    ListView {
      id: workspaceList
      x: 44
      anchors.verticalCenter: parent.verticalCenter
      width: Math.min(contentWidth, Math.max(32, ownerPanel.width / 2 - 60))
      height: 26
      orientation: ListView.Horizontal
      spacing: 3
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      model: workspaceGlass.numberedWorkspaces
      delegate: Rectangle {
        id: workspaceButton
        required property var modelData
        readonly property int workspaceId: modelData.id
        readonly property string workspaceName: modelData.name || String(workspaceId)
        required property int index
        function revealFocused() {
          if (workspaceGlass && workspaceId === workspaceGlass.currentWorkspaceId)
            workspaceList.positionViewAtIndex(index, ListView.Contain);
        }
        Component.onCompleted: Qt.callLater(revealFocused)
        Connections {
          target: workspaceGlass
          function onCurrentWorkspaceIdChanged() { workspaceButton.revealFocused(); }
        }
        width: Math.max(28, workspaceLabel.implicitWidth + 16)
        height: 26
        color: "transparent"
        Text {
          id: workspaceLabel
          anchors.centerIn: parent
          text: workspaceButton.workspaceName
          color: workspaceButton.workspaceId === workspaceGlass.currentWorkspaceId ? Theme.text : workspaceMouse.containsMouse ? Theme.accent : Theme.muted
          font.family: Theme.font
          font.bold: true
          font.pixelSize: 16
        }
        Rectangle {
          visible: workspaceButton.modelData.toplevels.values.length > 0
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: parent.bottom
          width: 8
          height: 3
          radius: 1.5
          color: Theme.accent
        }
        MouseArea {
          id: workspaceMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            ownerPanel.closeMenus();
            workspaceButton.modelData.activate();
          }
        }
      }
    }
  }
}
