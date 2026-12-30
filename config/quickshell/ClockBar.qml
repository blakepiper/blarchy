import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: clockGlass
  required property var ownerPanel
  required property DesktopStatus desktop
  required property var calendarPopup
  screen: ownerPanel.screen
  WlrLayershell.namespace: "desktop-clock-glass"
  anchors.top: true
  exclusionMode: ExclusionMode.Ignore
  focusable: false
  color: "transparent"
  property real expansion: calendarPopup.visible ? 1 : 0
  Behavior on expansion {
    NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
  }
  // Keep the Wayland buffer stable; animate only the card inside it.
  implicitWidth: 264
  implicitHeight: desktop.barHeight + 270
  mask: Region { item: clockCard }
  Rectangle {
    id: clockCard
    anchors.horizontalCenter: parent.horizontalCenter
    y: 3
    width: centerClock.implicitWidth + 28
      + (264 - centerClock.implicitWidth - 28) * clockGlass.expansion
    height: 30 + 270 * clockGlass.expansion
    clip: true
    radius: 15
    color: ownerPanel.barOpaque ? "#171717" : "#18141414"
    border.color: "#40ffffff"
    border.width: 1
    Text {
      id: centerClock
      anchors.horizontalCenter: parent.horizontalCenter
      y: (30 - height) / 2
      readonly property string currentTime: Qt.formatDateTime(desktop.currentDate, "HH:mm")
      text: currentTime
      color: "white"
      font.family: "JetBrainsMono Nerd Font"
      font.bold: true
      font.pixelSize: 16

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: ownerPanel.toggleCalendar()
      }
    }

    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      y: 42 - 10 * (1 - clockGlass.expansion)
      width: 240
      opacity: Math.max(0, (clockGlass.expansion - 0.25) / 0.75)
      visible: clockGlass.expansion > 0
      enabled: calendarPopup.visible
      spacing: 8

      Row {
        width: parent.width
        height: 26
        spacing: 8

        Rectangle {
          width: 26
          height: 26
          radius: 6
          color: "#15ffffff"
          Text {
            anchors.centerIn: parent
            text: "‹"
            color: "white"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 20
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: calendarPopup.changeMonth(-1)
          }
        }

        Text {
          width: parent.width - 68
          height: 26
          text: Qt.formatDateTime(calendarPopup.displayedMonth, "MMMM yyyy")
          color: "white"
          font.family: "JetBrainsMono Nerd Font"
          font.bold: true
          font.pixelSize: 14
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
        }

        Rectangle {
          width: 26
          height: 26
          radius: 6
          color: "#15ffffff"
          Text {
            anchors.centerIn: parent
            text: "›"
            color: "white"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 20
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: calendarPopup.changeMonth(1)
          }
        }
      }

      Row {
        id: weekdayRow
        width: parent.width
        height: 18
        spacing: 2

        Repeater {
          model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
          Item {
            required property string modelData
            width: (weekdayRow.width - 12) / 7
            height: weekdayRow.height
            Text {
              anchors.fill: parent
              text: modelData
              color: "white"
              font.family: "JetBrainsMono Nerd Font"
              font.bold: true
              font.pixelSize: 11
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
            }
          }
        }
      }

      Grid {
        id: calendarGrid
        width: parent.width
        height: 6 * 28 + 5 * 2
        columns: 7
        rowSpacing: 2
        columnSpacing: 2

        Repeater {
          model: 42
          Rectangle {
            required property int index
            readonly property int dayNumber: index - calendarPopup.firstWeekday + 1
            readonly property bool inDisplayedMonth:
              dayNumber >= 1 && dayNumber <= calendarPopup.daysInMonth
            readonly property bool isToday: inDisplayedMonth
              && dayNumber === desktop.currentDate.getDate()
              && calendarPopup.displayedMonth.getMonth() === desktop.currentDate.getMonth()
              && calendarPopup.displayedMonth.getFullYear() === desktop.currentDate.getFullYear()
            width: (calendarGrid.width - 12) / 7
            height: 28
            radius: 6
            color: isToday ? "#38ffffff" : "transparent"
            border.color: isToday ? "#aaffffff" : "transparent"
            border.width: 1

            Text {
              anchors.fill: parent
              text: parent.inDisplayedMonth ? parent.dayNumber : ""
              color: "white"
              font.family: "JetBrainsMono Nerd Font"
              font.pixelSize: 13
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
            }
          }
        }
      }
    }
  }
}
