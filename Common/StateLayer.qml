import QtQuick
import qs.Common

// Material 3 state layer. Place it above a surface, give it the same radius
// and anchors.fill, and bind hovered/pressed/focused from the owning
// MouseArea. The layer takes the content color of the surface (stateColor).
Rectangle {
  id: root

  property color stateColor: Theme.surfaceText
  property bool hovered: false
  property bool pressed: false
  property bool focused: false

  color: stateColor
  opacity: pressed ? Theme.statePressedOpacity
    : (focused ? Theme.stateFocusOpacity
    : (hovered ? Theme.stateHoverOpacity : 0))

  Behavior on opacity {
    NumberAnimation {
      duration: Theme.shortDuration
      easing.type: Easing.BezierSpline
      easing.bezierCurve: Theme.standardCurve
    }
  }
}
