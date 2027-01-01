import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// One transient, input-transparent drawing surface per output.
PanelWindow {
  id: paper
  required property int topInset
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "desktop-paper-motion"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region {}
  color: "transparent"
  visible: turn.running || unfold.running

  readonly property var monitor: Hyprland.monitorFor(screen)
  readonly property int workspaceId: monitor?.activeWorkspace?.id ?? 0
  property int previous: 0
  property bool reverse: false
  property real progress: 0
  property rect tile: Qt.rect(0, 0, 0, 0)

  onWorkspaceIdChanged: {
    if (previous > 0 && workspaceId > 0 && previous !== workspaceId) {
      reverse = workspaceId < previous
      settle.stop()
      unfold.stop()
      turn.restart()
    }
    previous = workspaceId
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      // Preloaded terminals arrive by workspace move, not openwindow.
      if (turn.running || !paper.monitor?.focused) return
      if (event.name !== "openwindow" && event.name !== "movewindowv2") return
      const fields = event.data.split(",")
      if (fields[1].startsWith("special:") || Number(fields[1]) < 0) return
      settle.address = fields[0]
      Hyprland.refreshToplevels()
      settle.restart()
    }
  }
  Timer {
    id: settle
    property string address
    interval: 32
    onTriggered: {
      const client = Hyprland.toplevels.values.find(t => t.address === address)?.lastIpcObject
      if (!client?.mapped || client.hidden || client.fullscreen || !client.size || !client.at
          || client.monitor !== paper.monitor?.id || client.workspace?.id !== paper.workspaceId) return
      if (client.size[0] < 180 || client.size[1] < 120) return
      paper.tile = Qt.rect(client.at[0] - paper.monitor.x, client.at[1] - paper.monitor.y,
                           client.size[0], client.size[1])
      unfold.restart()
    }
  }

  // Match the compositor's horizontal travel. Mirror the entire curl when
  // turning back, including its shadow and the ink showing through the paper.
  NumberAnimation {
    id: turn
    target: paper
    property: "progress"
    from: 0; to: 1; duration: 380
    easing.type: Easing.BezierSpline
    easing.bezierCurve: [0.32, 0.04, 0.22, 1, 1, 1]
  }
  Item {
    id: page
    visible: turn.running
    anchors.fill: parent
    anchors.topMargin: paper.topInset
    clip: true
    transform: Scale { origin.x: page.width / 2; xScale: paper.reverse ? -1 : 1 }
    Canvas {
      id: curl
      width: 320
      height: 960
      transformOrigin: Item.TopLeft
      readonly property real lift: Math.sin(Math.PI * paper.progress)
      readonly property real breadth: Math.min(page.width * 0.23, 330) * lift
      x: page.width * (1 - paper.progress) - breadth * 0.46
      transform: Scale { xScale: curl.breadth / curl.width; yScale: page.height / curl.height }
      opacity: Math.min(1, lift * 4)
      onPaint: {
        const c = getContext("2d")
        c.clearRect(0, 0, width, height)
        const shade = c.createLinearGradient(0, 0, 320, 0)
        shade.addColorStop(0, "rgba(30,25,11,0)")
        shade.addColorStop(0.44, "rgba(30,25,11,0.48)")
        shade.addColorStop(0.9, "rgba(30,25,11,0.32)")
        shade.addColorStop(1, "rgba(30,25,11,0)")
        c.fillStyle = shade
        c.fillRect(0, 0, width, height)
        c.save()
        c.beginPath()
        c.moveTo(138, 0)
        c.bezierCurveTo(85, 255, 100, 680, 18, 960)
        c.lineTo(301, 960)
        c.bezierCurveTo(248, 680, 236, 250, 218, 0)
        c.closePath()
        c.clip()
        const stock = c.createLinearGradient(53, 0, 258, -4)
        stock.addColorStop(0, "#cbc39b")
        stock.addColorStop(0.28, "#ded6ad")
        stock.addColorStop(0.57, "#fff9de")
        stock.addColorStop(0.79, "#e3dbb8")
        stock.addColorStop(1, "#928c69")
        c.fillStyle = stock
        c.fillRect(0, 0, width, height)
        paper.fibers(c)
        c.fillStyle = "rgba(99,88,51,0.16)"
        for (let y = 34; y < height; y += 19) {
          c.fillRect(0, y, 169 + y * 0.063, 1)
        }
        c.restore()
      }
    }
  }

  // A triangular dog-ear opens out along its diagonal crease. Paint at a
  // fixed resolution and let Qt transform the texture between frames.
  NumberAnimation {
    id: unfold
    target: fold
    property: "scale"
    from: 1; to: 0; duration: 365
    easing.type: Easing.BezierSpline
    easing.bezierCurve: [0.26, 0.02, 0.25, 1, 1, 1]
  }
  Item {
    visible: unfold.running
    x: paper.tile.x
    y: paper.tile.y
    width: paper.tile.width
    height: paper.tile.height
    clip: true
    Canvas {
      id: fold
      width: 420; height: 420
      anchors.right: parent.right
      transformOrigin: Item.TopRight
      transform: Scale {
        origin.x: fold.width
        xScale: Math.min(1, fold.parent.width / 600, fold.parent.height / 600)
        yScale: xScale
      }
      onPaint: {
        const c = getContext("2d")
        c.clearRect(0, 0, width, height)
        c.save()
        c.translate(width, 0)
        c.scale(-1, 1)
        const shadow = c.createLinearGradient(140, 140, 210, 210)
        shadow.addColorStop(0, "rgba(34,27,11,0.48)")
        shadow.addColorStop(1, "rgba(34,27,11,0)")
        c.fillStyle = shadow
        c.fillRect(0, 0, width, height)
        c.beginPath()
        c.moveTo(0, 0)
        c.lineTo(360, 0)
        c.quadraticCurveTo(144, 144, 0, 360)
        c.closePath()
        c.clip()
        const stock = c.createLinearGradient(0, 0, 180, 180)
        stock.addColorStop(0, "#a19a77")
        stock.addColorStop(0.55, "#d8d1af")
        stock.addColorStop(0.83, "#fffae2")
        stock.addColorStop(1, "#b5ae87")
        c.fillStyle = stock
        c.fillRect(0, 0, width, height)
        paper.fibers(c)
        c.strokeStyle = "#fff9df"
        c.lineWidth = 4
        c.stroke()
        c.restore()
      }
    }
  }

  function fibers(c) {
    let seed = 61
    function grain() { seed = (seed * 16807) % 2147483647; return seed / 2147483647 }
    c.fillStyle = "rgba(77,68,38,0.16)"
    for (let i = 0; i < 3600; ++i)
      c.fillRect(grain() * 420, grain() * 960, 1 + grain() * 2, 1)
  }
}
