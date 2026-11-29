import QtQuick
import Quickshell

Item {
  id: root

  Variants {
    model: Quickshell.screens

    delegate: Component {
      Item {
        required property var modelData

        DesktopClock {
          targetScreen: modelData
        }

        DesktopWeather {
          targetScreen: modelData
        }

        LyricsHud {
          targetScreen: modelData
        }
      }
    }
  }
}
