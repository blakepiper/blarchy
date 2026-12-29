import QtQuick
import QtQuick.Controls

Item {
  required property DesktopStatus desktop
  width: parent.width
  height: desktop.brightness !== "" && desktop.canSetNightlight ? 128 : 62
  Text {
    visible: desktop.brightness !== ""
    text: "BRIGHTNESS"
    color: "white"
    font.family: "JetBrainsMono Nerd Font"
    font.bold: true
    font.pixelSize: 12
  }
  Text {
    visible: desktop.brightness !== ""
    anchors.right: parent.right
    text: desktop.brightness + "%"
    color: "white"
    font.family: "JetBrainsMono Nerd Font"
    font.bold: true
    font.pixelSize: 14
  }
  Slider {
    id: brightnessSlider
    visible: desktop.brightness !== ""
    enabled: desktop.canSetBrightness
    y: 27
    width: parent.width
    height: 28
    from: 1
    to: 100
    value: Number(desktop.brightness)
    onMoved: {
      desktop.brightness = Math.round(value).toString();
      desktop.setBrightness(desktop.brightness + "%");
    }
    background: Rectangle {
      x: brightnessSlider.leftPadding
      y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - 3
      width: brightnessSlider.availableWidth
      height: 6
      radius: 3
      color: "#38ffffff"
      Rectangle {
        width: brightnessSlider.visualPosition * parent.width
        height: parent.height
        radius: 3
        color: "white"
      }
    }
    handle: Rectangle {
      x: brightnessSlider.leftPadding + brightnessSlider.visualPosition * (brightnessSlider.availableWidth - width)
      y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - height / 2
      width: 16
      height: 16
      radius: 8
      color: "white"
      border.color: "white"
    }
  }
  Text {
    visible: desktop.canSetNightlight
    y: desktop.brightness !== "" ? 66 : 0
    text: "NIGHT LIGHT"
    color: "white"
    font.family: "JetBrainsMono Nerd Font"
    font.bold: true
    font.pixelSize: 12
  }
  Text {
    visible: desktop.canSetNightlight
    y: desktop.brightness !== "" ? 66 : 0
    anchors.right: parent.right
    text: desktop.nightlightLevel === 0 ? "OFF" : desktop.nightlightLevel + "%"
    color: "white"
    font.family: "JetBrainsMono Nerd Font"
    font.bold: true
    font.pixelSize: 14
  }
  Slider {
    id: nightlightSlider
    visible: desktop.canSetNightlight
    y: desktop.brightness !== "" ? 93 : 27
    width: parent.width
    height: 28
    from: 0
    to: 100
    value: desktop.nightlightLevel
    onMoved: {
      desktop.setNightlight(Math.round(value));
    }
    background: Rectangle {
      x: nightlightSlider.leftPadding
      y: nightlightSlider.topPadding + nightlightSlider.availableHeight / 2 - 3
      width: nightlightSlider.availableWidth
      height: 6
      radius: 3
      color: "#38ffffff"
      Rectangle {
        width: nightlightSlider.visualPosition * parent.width
        height: parent.height
        radius: 3
        color: "white"
      }
    }
    handle: Rectangle {
      x: nightlightSlider.leftPadding + nightlightSlider.visualPosition * (nightlightSlider.availableWidth - width)
      y: nightlightSlider.topPadding + nightlightSlider.availableHeight / 2 - height / 2
      width: 16
      height: 16
      radius: 8
      color: "white"
      border.color: "white"
    }
  }
}
