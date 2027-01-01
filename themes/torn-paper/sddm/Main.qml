import QtQuick
import "../.." as Desktop

Desktop.LiquidGlass {
  face: "Nimbus Mono PS"
  color: "#353728"
  wallpaperOpacity: 0.35
  buttonRadius: 0
  buttonFill: "#51543c"
  buttonHover: "#797b59"
  profileBackground: Component {
    Rectangle { color: "#595c44"; border.color: "#d5cdab" }
  }
}
