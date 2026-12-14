import QtQuick
import QtQuick.Controls.Basic

Rectangle {
  id: root
  gradient: Gradient {
    GradientStop { position: 0; color: "#719b96" }
    GradientStop { position: 0.5; color: "#345959" }
    GradientStop { position: 1; color: "#142522" }
  }
  property bool busy: false
  property string message: ""
  readonly property string face: "Noto Sans"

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
    opacity: 0.94
  }

  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0; color: "#10000b0a" }
      GradientStop { position: 1; color: "#66000b0a" }
    }
  }

  Rectangle {
    anchors.centerIn: parent
    width: Math.min(378, parent.width - 32)
    height: form.height + 64
    radius: 36
    gradient: Gradient {
      GradientStop { position: 0; color: "#a0374845" }
      GradientStop { position: 0.32; color: "#aa101b19" }
      GradientStop { position: 1; color: "#bd07100f" }
    }
    border.color: "#90ffffff"
    Rectangle {
      anchors.fill: parent
      anchors.margins: 2
      radius: parent.radius - 2
      color: "transparent"
      border.color: "#25ffffff"
    }

    Column {
      id: form
      anchors.centerIn: parent
      width: parent.width - 64
      spacing: 14

      Text {
        id: clock
        property date now: new Date()
        text: Qt.formatTime(now, "HH:mm")
        anchors.horizontalCenter: parent.horizontalCenter
        font.family: root.face
        font.pixelSize: 46
        color: "#ffffff"
        Timer {
          interval: 1000
          triggeredOnStart: true
          repeat: true
          running: true
          onTriggered: clock.now = new Date()
        }
      }

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(clock.now, "dddd, MMMM d")
        color: "#e7f4ef"
      }

      ComboBox {
        id: profile
        width: parent.width
        height: 46
        model: userModel
        textRole: "name"
        currentIndex: count === 1 ? 0 : Math.min(count - 1, Math.max(0, userModel.lastIndex))
        enabled: !root.busy
        Accessible.name: "Profile"
        leftPadding: 16
        indicator: Text {
          anchors.right: parent.right
          anchors.rightMargin: 16
          anchors.verticalCenter: parent.verticalCenter
          text: "⌄"
          color: "white"
        }
        palette.text: "white"
        palette.buttonText: "white"
        palette.window: "#243330"
        palette.base: "#243330"
        palette.highlight: "#446b63"
        font.pixelSize: 16
        background: Rectangle {
          radius: 23
          color: "#26ffffff"
          border.color: profile.activeFocus ? "#cdfff3" : "#55ffffff"
        }
        onActivated: {
          password.clear()
          root.message = ""
          password.forceActiveFocus()
        }
      }

      TextField {
        width: parent.width
        height: 46
        leftPadding: 14
        font.family: root.face
        font.pixelSize: 15
        color: "#ffffff"
        placeholderTextColor: "#cad7d4"
        enabled: !root.busy
        background: Rectangle {
          color: "#55000908"
          border.color: parent.activeFocus ? "#c0f5e7" : "#55ffffff"
          radius: 23
        }
        id: password
        echoMode: TextInput.Password
        placeholderText: "Password"
        onAccepted: submit.clicked()
      }
      Button {
        id: submit
        width: parent.width
        height: 46
        enabled: !root.busy && profile.currentText.length > 0
        contentItem: Text {
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          text: root.busy ? "Signing in…" : "Sign in"
          font.family: root.face
          font.bold: true
          color: "#102521"
        }
        background: Rectangle {
          radius: 23
          color: submit.hovered || submit.activeFocus ? "#eafff9" : "#c0f5e7"
        }
        onClicked: {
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
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#ffc6bc"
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
              color: parent.hovered || parent.activeFocus ? "#c0f5e7" : "#e0eee9"
            }
            onClicked: index === 0 ? sddm.reboot() : sddm.powerOff()
          }
        }
      }
    }
  }
  Component.onCompleted: password.forceActiveFocus()
}
