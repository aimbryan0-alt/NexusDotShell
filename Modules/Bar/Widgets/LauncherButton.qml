import QtQuick
import Quickshell.Io
import qs.Common
import qs.Modules.Bar.Widgets
import qs.Services

// Launcher button. Opens the native NexusDotShell application grid;
// right-click continues to toggle the compositor overview.
BasePill {
  id: root

  property var barWindow: null
  property var parentScreen: null

  onClicked: launcher.opened = !launcher.opened

  onRightClicked: {
    overviewProc.command = ["hyprctl", "dispatch", "overview:toggle"]
    overviewProc.running = true
  }

  LauncherOverlay {
    id: launcher
    barWindow: root.barWindow
  }

  content: Component {
    Item {
      implicitWidth: 34
      implicitHeight: 28

      // Material 3 tonal mark: primaryContainer pill with the Nexus glyph.
      Rectangle {
        id: nexusMark
        anchors.centerIn: parent
        width: 32
        height: 24
        radius: height / 2
        color: Theme.primaryContainer

        Text {
          anchors.centerIn: parent
          text: "結"
          color: Theme.onPrimaryContainer
          font.family: "Noto Sans CJK JP"
          font.pixelSize: 15
          font.weight: Font.DemiBold
        }
      }
    }
  }

  property Process overviewProc: Process {
    id: overviewProc
    command: ["hyprctl", "dispatch", "overview:toggle"]
  }
}
