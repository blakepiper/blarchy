import QtQuick

// Paint only on resize or wallpaper load. No live screen capture or GPU
// shader is needed in the greeter, including with Qt's software renderer.
Canvas {
  id: glass
  required property rect panel
  readonly property url preview: "file:///var/lib/desktop-background/blur.png"
  antialiasing: true
  onPanelChanged: requestPaint()
  onImageLoaded: requestPaint()
  Component.onCompleted: loadImage(preview)

  Image {
    id: wallpaper
    visible: false
    source: glass.preview
    onStatusChanged: glass.requestPaint()
  }

  function scene(ctx) {
    ctx.fillStyle = "#11182d"
    ctx.fillRect(0, 0, width, height)
    if (wallpaper.status === Image.Ready && isImageLoaded(preview)) {
      const scale = Math.max(width / wallpaper.width, height / wallpaper.height)
      const w = wallpaper.width * scale
      const h = wallpaper.height * scale
      ctx.globalAlpha = 0.68
      ctx.drawImage(preview, (width - w) / 2, (height - h) / 2, w, h)
      ctx.globalAlpha = 1
    }

    // Two broad folds of light keep even a blank first login legible.
    ctx.save()
    ctx.scale(width, height)
    const tint = ctx.createLinearGradient(0, 0, 0.85, 1)
    tint.addColorStop(0, "#ce486e92")
    tint.addColorStop(0.48, "#81101939")
    tint.addColorStop(1, "#a87865ae")
    ctx.fillStyle = tint
    ctx.fillRect(0, 0, 1, 1)

    const wave = ctx.createLinearGradient(0.42, 0.35, 0.58, 0.85)
    wave.addColorStop(0, "#bc82beef")
    wave.addColorStop(0.46, "#981b587d")
    wave.addColorStop(1, "#00132d51")
    ctx.beginPath()
    ctx.moveTo(0, 0.34)
    ctx.bezierCurveTo(0.33, 0.36, 0.38, 0.92, 1, 0.4)
    ctx.lineTo(1, 1)
    ctx.lineTo(0, 1)
    ctx.closePath()
    ctx.fillStyle = wave
    ctx.fill()

    const crest = ctx.createLinearGradient(0.45, 0.55, 0.55, 0.86)
    crest.addColorStop(0, "#acb4ace4")
    crest.addColorStop(0.35, "#a5695bae")
    crest.addColorStop(1, "#9e0b152c")
    ctx.beginPath()
    ctx.moveTo(0, 0.82)
    ctx.bezierCurveTo(0.46, 0.99, 0.63, 0.18, 1, 0.22)
    ctx.lineTo(1, 1)
    ctx.lineTo(0, 1)
    ctx.closePath()
    ctx.fillStyle = crest
    ctx.fill()
    ctx.restore()
  }

  onPaint: {
    const ctx = getContext("2d")
    ctx.reset()
    scene(ctx)
    const p = panel
    if (p.width <= 0 || p.height <= 0) return

    ctx.beginPath()
    ctx.roundedRect(p.x, p.y, p.width, p.height, 38, 38)
    ctx.save()
    ctx.shadowColor = "#66040b20"
    ctx.shadowBlur = 32
    ctx.shadowOffsetY = 12
    ctx.fillStyle = "#101728"
    ctx.fill()
    ctx.restore()

    // Bend the folds more sharply at the lip than in the center.
    for (let inset = 0; inset <= 8; inset++) {
      const zoom = 1.16 + 0.28 * Math.pow(1 - inset / 8, 2)
      ctx.save()
      ctx.beginPath()
      ctx.roundedRect(p.x + inset, p.y + inset, p.width - inset * 2,
                      p.height - inset * 2, 38 - inset, 38 - inset)
      ctx.clip()
      ctx.translate((1 - zoom) * (p.x + p.width / 2), (1 - zoom) * (p.y + p.height / 2))
      ctx.scale(zoom, zoom)
      scene(ctx)
      ctx.restore()
    }

    const sheen = ctx.createLinearGradient(0, p.y, 0, p.y + p.height)
    sheen.addColorStop(0, "#8aefffff")
    sheen.addColorStop(0.13, "#421c2b48")
    sheen.addColorStop(0.85, "#50111b36")
    sheen.addColorStop(1, "#52b9d5ff")
    ctx.fillStyle = sheen
    ctx.beginPath()
    ctx.roundedRect(p.x, p.y, p.width, p.height, 38, 38)
    ctx.fill()
    const rim = ctx.createLinearGradient(p.x, p.y, p.x + p.width, p.y + p.height)
    rim.addColorStop(0, "#ffffff")
    rim.addColorStop(0.38, "#35ffffff")
    rim.addColorStop(0.68, "#53c5deff")
    rim.addColorStop(1, "#efffff")
    ctx.strokeStyle = rim
    ctx.lineWidth = 1.6
    ctx.stroke()
  }
}
