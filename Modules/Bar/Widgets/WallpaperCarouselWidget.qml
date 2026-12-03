import QtQuick
import qs.Common
import qs.Modules.Bar.Widgets
import qs.Services

// Compact switch button: no thumbnail or index badge is rendered in the bar.
BasePill {
  id: root

  readonly property string applyScope: ["global", "monitor", "workspace"]
    .includes(SettingsData.wallpaperApplyScope)
    ? SettingsData.wallpaperApplyScope : "global"
  readonly property int itemCount:
    WallpaperService.switcherItemCount(root.applyScope, root.screen)
  readonly property int itemIndex: root.itemCount > 0
    ? WallpaperService.currentSwitcherIndex(root.applyScope, root.screen) + 1 : 0

  function changeWallpaper(direction) {
    if (root.itemCount < 2) {
      WallpaperService.openOverview(root.screen)
      return
    }

    if (direction < 0)
      WallpaperService.previousWallpaper(root.applyScope, root.screen)
    else
      WallpaperService.nextWallpaper(root.applyScope, root.screen)
  }

  Accessible.name: root.itemCount > 0
    ? qsTr("Trocar papel de parede, %1 de %2. Clique direito para abrir a biblioteca.")
        .arg(root.itemIndex).arg(root.itemCount)
    : qsTr("Abrir biblioteca de papéis de parede")

  onClicked: root.changeWallpaper(1)
  onRightClicked: WallpaperService.openOverview(root.screen)
  onWheel: function(wheelEvent) {
    if (wheelEvent.angleDelta.y > 0)
      root.changeWallpaper(-1)
    else if (wheelEvent.angleDelta.y < 0)
      root.changeWallpaper(1)
    wheelEvent.accepted = true
  }

  content: Component {
    Item {
      implicitWidth: 22
      implicitHeight: 22

      DmsIcon {
        anchors.centerIn: parent
        name: "wallpaper"
        size: Math.min(Theme.iconSizeSmall, root.widgetThickness * 0.62)
        color: root.isPressed ? Theme.primaryText : Theme.primary
      }
    }
  }
}
