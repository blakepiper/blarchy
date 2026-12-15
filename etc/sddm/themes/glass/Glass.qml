import QtQuick

// Sample only the blurred preview behind this control. Canvas also works
// when the Qt greeter uses software rendering.
Canvas {
  required property Image backdrop
  required property real screenY
  required property bool focused
  antialiasing: true
  Component.onCompleted: loadImage(backdrop.source)
  onImageLoaded: requestPaint()
  onScreenYChanged: requestPaint()
  onFocusedChanged: requestPaint()
  Connections {
    target: backdrop
    function onPaintedWidthChanged() { requestPaint() }
    function onPaintedHeightChanged() { requestPaint() }
  }

  onPaint: {
    const ctx = getContext("2d")
    ctx.reset()
    ctx.clearRect(0, 0, width, height)
    const radius = height / 2
    function capsule(inset) {
      ctx.beginPath()
      ctx.roundedRect(inset, inset, width - inset * 2, height - inset * 2,
                      radius - inset, radius - inset)
    }

    // Increase magnification toward the curved edge of the field.
    if (isImageLoaded(backdrop.source)) {
      for (let inset = 0; inset <= 5; inset++) {
        const zoom = 1.12 + 0.36 * Math.pow(1 - inset / 5, 2)
        const w = backdrop.paintedWidth * zoom
        const h = backdrop.paintedHeight * zoom
        const dy = backdrop.height / 2 - screenY - radius
        ctx.save()
        capsule(inset)
        ctx.clip()
        ctx.drawImage(backdrop.source, (width - w) / 2, radius + dy * zoom - h / 2, w, h)
        ctx.restore()
      }
    }

    capsule(1)
    const sheen = ctx.createLinearGradient(0, 0, 0, height)
    sheen.addColorStop(0, "#60effaff")
    sheen.addColorStop(0.15, "#5009152a")
    sheen.addColorStop(0.84, "#6209152a")
    sheen.addColorStop(1, "#49b9d5ff")
    ctx.fillStyle = sheen
    ctx.fill()
    const rim = ctx.createLinearGradient(0, 0, width, height)
    rim.addColorStop(0, "#ffffff")
    rim.addColorStop(0.42, focused ? "#b0ffffff" : "#40ffffff")
    rim.addColorStop(1, "#e4faff")
    ctx.strokeStyle = rim
    ctx.lineWidth = focused ? 1.5 : 1
    ctx.stroke()
  }
}
