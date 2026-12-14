import QtQuick
import QtQuick.Controls

Rectangle {
  id: root
  color: "#1a1b26"
  property bool busy: false
  property string message: ""
  readonly property string face: "JetBrainsMono Nerd Font"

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
    anchors.fill: parent
    source: "file:///var/lib/desktop-background/blur.png"
    fillMode: Image.PreserveAspectCrop
    smooth: true
    opacity: 0.62
  }

  Rectangle {
    anchors.centerIn: parent
    width: Math.min(378, parent.width - 32)
    height: form.height + 64
    radius: 22
    color: "#ea161927"
    border.color: "#42506c"

    Column {
      id: form
      anchors.centerIn: parent
      width: parent.width - 64
      spacing: 14

      Text {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        font.family: root.face
        font.pixelSize: 46
        color: "#c0caf5"
        Timer {
          interval: 1000
          triggeredOnStart: true
          repeat: true
          running: true
          onTriggered: clock.text = Qt.formatTime(new Date(), "HH:mm")
        }
      }

      component Field: TextField {
        width: parent.width
        height: 46
        leftPadding: 14
        font.family: root.face
        font.pixelSize: 15
        color: "#e2e6ef"
        placeholderTextColor: "#939fbd"
        enabled: !root.busy
        background: Rectangle {
          color: "#101421"
          border.color: parent.activeFocus ? "#7aa2f7" : "#343b55"
          radius: 9
        }
      }

      Field {
        id: username
        placeholderText: "Username"
        text: userModel.lastUser || ""
        onAccepted: password.forceActiveFocus()
      }
      Field {
        id: password
        echoMode: TextInput.Password
        placeholderText: "Password"
        onAccepted: submit.clicked()
      }
      Button {
        id: submit
        width: parent.width
        height: 46
        enabled: !root.busy
        contentItem: Text {
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          text: root.busy ? "Signing in…" : "Sign in"
          font.family: root.face
          font.bold: true
          color: "#101421"
        }
        background: Rectangle {
          radius: 9
          color: submit.hovered || submit.activeFocus ? "#a9c4ff" : "#7aa2f7"
        }
        onClicked: {
          if (!username.text.trim()) return username.forceActiveFocus()
          if (sessionModel.rowCount() === 0) {
            root.message = "No desktop session found"
            return
          }
          root.message = ""
          root.busy = true
          sddm.login(username.text.trim(), password.text, 0)
        }
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#f7768e"
        font.family: root.face
        text: root.message
        visible: text.length > 0
      }
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 26
        Repeater {
          model: ["Restart", "Shut down"]
          delegate: Button {
            flat: true
            contentItem: Text {
              text: modelData
              font.family: root.face
              color: parent.hovered || parent.activeFocus ? "#7dcfff" : "#abb6d6"
            }
            onClicked: index === 0 ? sddm.reboot() : sddm.powerOff()
          }
        }
      }
    }
  }
  Component.onCompleted: (username.text ? password : username).forceActiveFocus()
}
