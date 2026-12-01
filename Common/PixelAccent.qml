import QtQuick
import qs.Common

Item {
  id: root

  property bool active: false
  property bool compact: false
  property color accentColor: Theme.primary
  property color secondaryColor: Theme.tertiary

  readonly property real cellSize: compact
    ? Theme.spaceXXS / 2 : Theme.spaceXXS
  readonly property real gapSize: cellSize

  implicitWidth: cellSize * 4 + gapSize * 3
  implicitHeight: cellSize * 3
  width: visible ? implicitWidth : 0
  height: visible ? implicitHeight : 0
  opacity: root.active ? 1 : 0.58

  Behavior on opacity {
    NumberAnimation { duration: Theme.shortDuration }
  }

  Rectangle {
    x: 0
    y: root.cellSize * 2
    width: root.cellSize
    height: root.cellSize
    color: root.accentColor
  }

  Rectangle {
    x: root.cellSize + root.gapSize
    y: root.cellSize
    width: root.cellSize
    height: root.cellSize * 2
    color: root.secondaryColor
  }

  Rectangle {
    x: (root.cellSize + root.gapSize) * 2
    y: 0
    width: root.cellSize
    height: root.cellSize * 3
    color: root.accentColor
  }

  Rectangle {
    x: (root.cellSize + root.gapSize) * 3
    y: root.cellSize * 2
    width: root.cellSize
    height: root.cellSize
    color: root.secondaryColor
  }
}
***
