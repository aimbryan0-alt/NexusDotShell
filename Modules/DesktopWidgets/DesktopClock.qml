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
    }

    Column {
      anchors.fill: parent
      anchors.leftMargin: 26
      anchors.rightMargin: 22
      anchors.topMargin: 16
      anchors.bottomMargin: 16
      spacing: 0

      Text {
        text: ClockService.timeString
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 48
        font.weight: Font.Medium
      }

      Text {
        text: ClockService.weekdayString + "  ·  " + ClockService.dateString
        color: Theme.surfaceVariantText
        font.family: Theme.fontFamily
        font.pixelSize: 14
      }
    }
  }
}
