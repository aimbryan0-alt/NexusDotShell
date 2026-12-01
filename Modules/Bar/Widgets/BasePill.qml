import QtQuick
import qs.Common
import qs.Services

// Shared wrapper for bar widgets. Material 3 tonal pill with a subtle pixel
// accent, plus click / right-click / wheel signals and sizing helpers.
// Vertical orientation is supported though the current bar is horizontal.
Item {
  id: root

  property QtObject screen: null
  property real widgetThickness: Theme.widgetThickness * 0.90
  property real barThickness: Theme.barThickness * 0.91
  property real barSpacing: 0
  property bool vertical: false
  property color backgroundTint: "transparent"
  property alias content: contentLoader.sourceComponent

  signal clicked
  signal rightClicked(real rootX, real rootY)
  signal wheel(var wheelEvent)

  readonly property real dpr: root.screen ? Theme.screenScaleOf(root.screen) : 1
  readonly property real horizontalPadding: Theme.snap(Math.max(4, widgetThickness * 0.13), dpr)
  readonly property bool isMouseHovered: mouseArea.containsMouse
  readonly property bool isPressed: mouseArea.pressed

  readonly property real visualWidth: vertical
    ? widgetThickness
    : (contentLoader.item ? contentLoader.item.implicitWidth + horizontalPadding * 2 : 20)
  readonly property real visualHeight: vertical
    ? (contentLoader.item ? contentLoader.item.implicitHeight + horizontalPadding * 2 : 20)
    : widgetThickness

  width: vertical ? barThickness : visualWidth
  height: vertical ? visualHeight : barThickness

  // Convenience size helpers for widgets that render their own text/icons.
  function iconSize(offset, maximize, scale) {
    return Theme.barIconSize(root.barThickness, offset, maximize, scale)
  }
  function textSize(maximize) {
    return Theme.barTextSize(root.barThickness, undefined, maximize)
  }

  Item {
    id: visualContent
    width: root.visualWidth
    height: root.visualHeight
    anchors.centerIn: parent

    Rectangle {
      id: background
      anchors.fill: parent
      radius: height / 2
      color: {
        const raw = typeof SettingsData !== "undefined"
          ? SettingsData.barWidgetTransparency : 0.65
        const alpha = Math.max(0.55, Math.min(0.85, raw))
        const base = Theme.surfaceContainerHighest
        const tintAmount = root.backgroundTint.a
        const tinted = tintAmount > 0
          ? Theme.blend(base, root.backgroundTint, tintAmount)
          : base
        return Theme.withAlpha(tinted, alpha)
      }

      border.width: root.isMouseHovered ? 1.2 : 0.7
      border.color: root.isMouseHovered
        ? Theme.withAlpha(Theme.primary, 0.82)
        : Theme.withAlpha(Theme.outlineVariant, 0.42)

      Behavior on color {
        ColorAnimation {
          duration: Theme.shortDuration
          easing.type: Easing.BezierSpline
          easing.bezierCurve: Theme.standardCurve
        }
      }

      Behavior on border.color {
        ColorAnimation {
          duration: Theme.shortDuration
          easing.type: Easing.OutCubic
        }
      }
    }

    // Material 3 state layer (hover 8 %, pressed 12 %).
    StateLayer {
      anchors.fill: background
      radius: background.radius
      hovered: root.isMouseHovered
      pressed: root.isPressed
    }

    PixelAccent {
      anchors.right: parent.right
      anchors.rightMargin: Theme.spaceXS
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Theme.spaceXS
      compact: true
      active: root.isMouseHovered || root.isPressed
      visible: Theme.pixelUiEnabled
    }

    Loader {
      id: contentLoader
      anchors.centerIn: parent
    }
  }

  MouseArea {
    id: mouseArea
    z: -1
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onPressed: function(mouse) {
      if (mouse.button === Qt.RightButton) {
        const pos = mouseArea.mapToItem(root, mouse.x, mouse.y)
        root.rightClicked(pos.x, pos.y)
      } else {
        root.clicked()
      }
    }
    onWheel: function(wheelEvent) {
      wheelEvent.accepted = false
      root.wheel(wheelEvent)
    }
  }
}
