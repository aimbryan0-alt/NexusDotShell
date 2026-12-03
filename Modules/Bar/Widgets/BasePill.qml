import QtQuick
import qs.Common
import qs.Services

// Shared wrapper for bar widgets. A high-contrast Material 3 capsule with
// click, right-click and wheel signals, plus sizing helpers.
// Vertical orientation is supported though the current bar is horizontal.
Item {
  id: root

  property QtObject screen: null
  property real widgetThickness: Theme.widgetThickness * 0.82
  property real barThickness: Theme.barThickness * 0.86
  property real barSpacing: 0
  property bool vertical: false
  property color backgroundTint: "transparent"
  property color sectionTint: "transparent"
  property alias content: contentLoader.sourceComponent

  signal clicked
  signal rightClicked(real rootX, real rootY)
  signal wheel(var wheelEvent)

  readonly property real dpr: root.screen ? Theme.screenScaleOf(root.screen) : 1
  readonly property real horizontalPadding: Theme.snap(Math.max(Theme.spaceXS, widgetThickness * 0.10), dpr)
  readonly property bool isMouseHovered: mouseArea.containsMouse
  readonly property bool isPressed: mouseArea.pressed

  readonly property real naturalVisualWidth: contentLoader.item
    ? contentLoader.item.implicitWidth + horizontalPadding * 2
    : Theme.spaceL + Theme.spaceXS
  readonly property real maxVisualWidth: Math.max(0, Math.min(280,
    (root.screen ? root.screen.width : 1280) * 0.20))
  readonly property real visualWidth: vertical
    ? widgetThickness
    : Math.min(root.naturalVisualWidth, root.maxVisualWidth)
  readonly property real visualHeight: vertical
    ? (contentLoader.item ? contentLoader.item.implicitHeight + horizontalPadding * 2 : Theme.spaceL + Theme.spaceXS)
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
    clip: true

    Rectangle {
      id: background
      anchors.fill: parent
      radius: Theme.pillRadius
      color: {
        const raw = typeof SettingsData !== "undefined"
          ? SettingsData.barWidgetTransparency : 0.65
        const alpha = Math.max(0.55, Math.min(0.85, raw))
        const base = Theme.paperSurfaceColor
        const tintColor = root.backgroundTint.a > 0 ? root.backgroundTint : root.sectionTint
        const tintAmount = Math.max(0, Math.min(0.24, tintColor.a))
        const tinted = tintAmount > 0
          ? Theme.blend(base, tintColor, tintAmount)
          : base
        const stateTint = Theme.primaryContainer
        const stateMix = root.isPressed ? 0.82 : root.isMouseHovered ? 0.54 : 0
        const stateAlpha = root.isPressed ? Math.max(alpha, 0.98)
          : root.isMouseHovered ? Math.max(alpha, 0.94) : alpha
        return Theme.withAlpha(Theme.blend(tinted, stateTint, stateMix), stateAlpha)
      }

      border.width: root.isPressed ? 2 : root.isMouseHovered ? 1.8 : 1
      border.color: root.isMouseHovered
        ? Theme.withAlpha(Theme.primary, root.isPressed ? 0.98 : 0.88)
        : root.sectionTint.a > 0
          ? Theme.withAlpha(root.sectionTint, 0.58)
          : Theme.withAlpha(Theme.paperEdgeColor, 0.72)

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
      width: root.vertical ? implicitWidth
        : Math.max(0, visualContent.width - root.horizontalPadding * 2)
    }
  }

  MouseArea {
    id: mouseArea
    z: -1
    anchors.fill: visualContent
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
