import QtQuick

// Draw the same symbols in the menu bar, device rows and Control Center.
Canvas {
  id: glyph
  required property string kind
  property real level: 1
  property bool charging: false
  property bool inactive: false
  property bool connected: true
  property color ink: "white"
  width: kind === "battery" ? 25 : 20
  height: 20
  onLevelChanged: requestPaint()
  onChargingChanged: requestPaint()
  onInactiveChanged: requestPaint()
  onConnectedChanged: requestPaint()
  onKindChanged: requestPaint()
  onInkChanged: requestPaint()
  onPaint: {
    const c = getContext("2d")
    c.reset()
    c.lineCap = "round"
    c.lineJoin = "round"
    c.lineWidth = 1.65
    c.strokeStyle = ink
    c.fillStyle = ink
    function path(points, fill = false) {
      c.beginPath()
      c.moveTo(points[0], points[1])
      for (let i = 2; i < points.length; i += 2) c.lineTo(points[i], points[i + 1])
      if (fill) c.fill()
      else c.stroke()
    }
    function arc(x, y, r, start, end, fill = false) {
      c.beginPath()
      c.arc(x, y, r, start, end)
      if (fill) c.fill()
      else c.stroke()
    }
    function dot(x, y, radius) { arc(x, y, radius, 0, 2 * Math.PI, true) }
    if (kind === "audio") {
      path([1, 7.5, 4, 7.5, 9, 3.5, 9, 16.5, 4, 12.5, 1, 12.5], true)
      if (inactive || level === 0) {
        path([13, 8, 17, 12])
        path([13, 12, 17, 8])
      } else {
        for (let i = 0; i < 3; ++i) {
          c.globalAlpha = level > i / 3 ? 1 : 0.32
          arc(9, 10, 3 + i * 3, -0.72, 0.72)
        }
      }
    } else if (kind === "battery") {
      c.lineWidth = 1.25
      c.globalAlpha = 0.8
      c.beginPath()
      c.roundedRect(1, 4.5, 20, 11, 3, 3)
      c.stroke()
      path([23, 9, 23, 11])
      c.globalAlpha = 1
      c.fillStyle = charging ? "#4cde79" : level < 0.15 ? "#ff615b" : ink
      c.beginPath()
      c.roundedRect(2.6, 6.1, 16.8 * level, 7.8, 1.5, 1.5)
      c.fill()
      if (charging) {
        c.fillStyle = "#1b3024"
        path([12, 3, 7, 11, 11, 11, 10, 17, 15, 9, 11, 9], true)
      }
    } else if (kind === "wifi") {
      c.lineWidth = 2.4
      for (let i = 0; i < 3; ++i) {
        c.globalAlpha = connected && !inactive && level > i / 3 ? 1 : 0.38
        arc(10, 16, 4 + 4 * i, -2.31, -0.83)
      }
      c.globalAlpha = 1
      dot(10, 16, 1.6)
    } else if (kind === "bluetooth") {
      path([5.5, 5.5, 14, 14, 10, 18, 10, 2, 14, 6, 5.5, 14.5])
    } else if (kind === "search") {
      arc(8.5, 8.5, 5.8, 0, 2 * Math.PI)
      path([13, 13, 17.5, 17.5])
    } else if (kind === "controls") {
      c.lineWidth = 1.4
      c.beginPath()
      c.roundedRect(2, 2.8, 16, 5.8, 3, 3)
      c.stroke()
      dot(5.4, 5.7, 1.7)
      c.beginPath()
      c.roundedRect(1.3, 11, 17.4, 7, 3.5, 3.5)
      c.fill()
      c.globalCompositeOperation = "destination-out"
      dot(15, 14.5, 2.2)
    } else if (kind === "brightness") {
      dot(10, 10, 4.3)
      for (let i = 0; i < 8; ++i) {
        const x = Math.cos(i * Math.PI / 4), y = Math.sin(i * Math.PI / 4)
        path([10 + x * 7, 10 + y * 7, 10 + x * 9, 10 + y * 9])
      }
    }
    if (inactive && (kind === "wifi" || kind === "bluetooth")) path([3, 3, 17, 17])
  }
}
