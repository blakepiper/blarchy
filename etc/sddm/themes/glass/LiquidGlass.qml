import QtQuick
import QtQuick.Controls.Basic

Rectangle {
  id: root
  color: "#1a1b26"
  property bool busy: false
  property string message: ""
  property real wallpaperOpacity: 0.94
  property real buttonRadius: 19
  property color buttonFill: "#5909152a"
  property color buttonHover: "#90425a80"
  property Component profileBackground: Component {
    Glass {
      backdrop: wallpaper
      focused: profile.activeFocus
      screenY: form.y + profile.y
    }
  }
  property string face: "JetBrainsMono Nerd Font"

  Connections {
    target: sddm
    function onLoginFailed() {
      root.busy = false
      root.message = "Sign-in failed. Try again."
      password.clear()
      password.forceActiveFocus()
    }
  }

  Image {
    id: wallpaper
    anchors.fill: parent
    source: "file:///var/lib/desktop-background/blur.png"
    fillMode: Image.PreserveAspectCrop
    opacity: root.wallpaperOpacity
  }

  Column {
    anchors.bottom: form.top
    anchors.bottomMargin: 20
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: -6
    Text {
      id: clock
      property date now: new Date()
      text: Qt.formatTime(now, "HH:mm")
      anchors.horizontalCenter: parent.horizontalCenter
      font.family: root.face
      font.pixelSize: root.height < 560 ? 50 : 82
      font.weight: Font.DemiBold
      color: "white"
      style: Text.Raised
      styleColor: "#88051122"
      Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: clock.now = new Date()
      }
    }
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.formatDate(clock.now, "dddd, MMMM d")
      font.family: root.face
      font.pixelSize: 18
      color: "white"
      style: Text.Raised
      styleColor: "#88051122"
    }
  }

  Column {
    id: form
    anchors.centerIn: parent
    anchors.verticalCenterOffset: 18
    width: Math.min(310, parent.width - 80)
    spacing: 12

    Text {
      visible: profile.count === 1
      anchors.horizontalCenter: parent.horizontalCenter
      text: profile.currentText
      font.family: root.face
      font.pixelSize: 20
      font.weight: Font.DemiBold
      color: "white"
      style: Text.Raised
      styleColor: "#88051122"
    }

    ComboBox {
      id: profile
      visible: count !== 1
      width: parent.width
      height: 48
      model: userModel
      textRole: "name"
      currentIndex: count === 1 ? 0 : Math.min(count - 1, Math.max(0, userModel.lastIndex))
      enabled: !root.busy
      Accessible.name: "Profile"
      leftPadding: 12
      indicator: Text {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        text: "⌄"
        color: "white"
      }
      palette.text: "white"
      palette.buttonText: "white"
      palette.window: "#202b43"
      palette.base: "#202b43"
      palette.highlight: "#455d8e"
      font.family: root.face
      font.pixelSize: 16
      background: Loader { sourceComponent: root.profileBackground }
      onActivated: {
        password.clear()
        root.message = ""
        password.forceActiveFocus()
      }
    }

    TextInput {
      id: password
      activeFocusOnTab: true
      width: parent.width
      height: 48
      horizontalAlignment: TextInput.AlignHCenter
      verticalAlignment: TextInput.AlignVCenter
      clip: true
      cursorDelegate: Item {}
      font.family: root.face
      font.pixelSize: 22
      font.letterSpacing: 4
      color: keyboard.capsLock ? "#ffdc97" : "white"
      enabled: !root.busy
      Accessible.name: "Password"
      echoMode: TextInput.Password
      passwordMaskDelay: 0
      onAccepted: {
        if (root.busy || !profile.currentText) return
        if (sessionModel.rowCount() === 0) {
          root.message = "No desktop session found"
          return
        }
        root.message = ""
        root.busy = true
        sddm.login(profile.currentText, password.text, 0)
      }
    }
  }

  Text {
    anchors.top: form.bottom
    anchors.topMargin: 12
    anchors.horizontalCenter: parent.horizontalCenter
    color: "white"
    style: Text.Raised
    styleColor: "#88051122"
    font.family: root.face
    text: root.busy ? "Signing in…" : root.message
  }

  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Math.min(40, root.height * 0.04)
    spacing: 16
    Repeater {
      model: ["Restart", "Shut down"]
      delegate: Button {
        text: modelData
        font.family: root.face
        font.pixelSize: 14
        palette.buttonText: "white"
        horizontalPadding: 18
        height: 38
        background: Rectangle {
          radius: root.buttonRadius
          color: parent.hovered || parent.activeFocus ? root.buttonHover : root.buttonFill
          border.color: parent.activeFocus ? "white" : "#55ffffff"
        }
        onClicked: index === 0 ? sddm.reboot() : sddm.powerOff()
      }
    }
  }
  Component.onCompleted: password.forceActiveFocus()
}
