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
    width: 264
    height: 124
    x: 28
    y: 72

    // Material 3 filled card on surfaceContainer.
    Rectangle {
      anchors.fill: parent
      radius: Theme.popupRadius
      color: Theme.popupSurfaceColor
      border.width: Theme.pixelUiEnabled ? 1 : 0
      border.color: Theme.withAlpha(Theme.primary, 0.42)
    }

    Column {
      anchors.fill: parent
      anchors.margins: Theme.spaceL
      spacing: Theme.spaceXS

      Row {
        width: parent.width
        height: 12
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
          font.pixelSize: Theme.fontSizeSmall - 2
          font.weight: Font.DemiBold
        }
      }

      Text {
        text: ClockService.timeString
        color: Theme.primary
        font.family: Theme.monoFontFamily
        font.pixelSize: 48
        font.weight: Font.Medium
      }

      Text {
        text: ClockService.weekdayString + "  ·  " + ClockService.dateString
        color: Theme.surfaceVariantText
        font.family: Theme.monoFontFamily
        font.pixelSize: 14
      }
    }
  }
}
