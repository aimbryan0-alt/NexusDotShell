import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.Services

PanelWindow {
  id: root

  property var targetScreen: null

  screen: targetScreen
  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  surfaceFormat.opaque: false
  WlrLayershell.namespace: "nexus-desktop-clock"
  WlrLayershell.layer: WlrLayer.Bottom
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  Item {
    width: Math.min(352, parent.width - Theme.spaceXL * 2)
    height: Theme.iconSizeLarge + Theme.spaceXL * 2 + Theme.spaceS
    x: Math.max(Theme.spaceL, parent.width - width - Theme.spaceL)
    y: Math.max(Theme.barHeight + Theme.spaceL,
      parent.height - height - Theme.barHeight - Theme.spaceXL)

    Rectangle {
      anchors.fill: parent
      radius: Theme.pillRadius
      color: Theme.popupSurfaceColor
      border.width: 1
      border.color: Theme.paperEdgeColor
    }

    Row {
      anchors.fill: parent
      anchors.margins: Theme.spaceM
      spacing: Theme.spaceM

      Text {
        id: clockTime
        anchors.verticalCenter: parent.verticalCenter
        text: ClockService.timeString
        color: Theme.primary
        font.family: Theme.monoFontFamily
        font.pixelSize: Theme.fontSizeMedium * 3
        font.weight: Font.Medium
      }

      Column {
        width: parent.width - clockTime.implicitWidth - parent.spacing
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spaceXS

        Row {
          width: parent.width
          height: Theme.fontSizeSmall
          spacing: Theme.spaceXS

          PixelAccent {
            visible: Theme.pixelUiEnabled
            compact: true
            active: true
            anchors.verticalCenter: parent.verticalCenter
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("NEXUS / TIME")
            color: Theme.primary
            font.family: Theme.monoFontFamily
            font.pixelSize: Theme.fontSizeSmall - 3
            font.weight: Font.DemiBold
          }
        }

        Text {
          width: parent.width
          text: ClockService.weekdayString + "  ·  " + ClockService.dateString
          color: Theme.surfaceVariantText
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
          elide: Text.ElideRight
        }
      }
    }
  }
}
