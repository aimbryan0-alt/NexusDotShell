import QtQuick
import Qt5Compat.GraphicalEffects
import qs.Common
import qs.Modules.Bar.Widgets
import qs.Services

// Compact wallpaper control. It previews the active wallpaper and switches
// through the configured library without downloading or duplicating service state.
BasePill {
  id: root

  readonly property string applyScope: ["global", "monitor", "workspace"]
    .includes(SettingsData.wallpaperApplyScope)
    ? SettingsData.wallpaperApplyScope : "global"
  readonly property string activeSource:
    WallpaperService.sourceForTarget(root.applyScope, root.screen)
  readonly property string activeType:
    WallpaperService.typeForTarget(root.applyScope, root.screen)
  readonly property int itemCount:
    WallpaperService.switcherItemCount(root.applyScope, root.screen)
  readonly property int itemIndex: root.itemCount > 0
    ? WallpaperService.currentSwitcherIndex(root.applyScope, root.screen) + 1 : 0
  readonly property bool hasImagePreview:
    root.activeSource.length > 0 && root.activeType === "image"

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
    ? qsTr("Papel de parede %1 de %2. Clique para trocar; clique direito para abrir a biblioteca.")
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
      implicitWidth: 36
      implicitHeight: 36

      Rectangle {
        anchors.fill: parent
        radius: Theme.cornerRadius
        color: root.activeType === "color" && root.activeSource.length > 0
          ? root.activeSource : Theme.withAlpha(Theme.primary, 0.10)
        border.width: 1
        border.color: Theme.withAlpha(Theme.primary, 0.65)
        clip: true

        OpacityMask {
          anchors.fill: parent
          anchors.margins: Theme.spaceXXS
          visible: root.hasImagePreview
          cached: true

          source: Image {
            anchors.fill: parent
            source: root.hasImagePreview ? root.activeSource : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            mipmap: true
          }

          maskSource: Rectangle {
            width: 32
            height: 32
            radius: Theme.hoverRadius
            color: "white"
          }
        }

        DmsIcon {
          anchors.centerIn: parent
          name: root.activeType === "video" ? "movie"
            : root.activeType === "audio" ? "music_note" : "wallpaper"
          size: Theme.iconSizeSmall
          color: Theme.primary
          visible: !root.hasImagePreview
        }

        Rectangle {
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.margins: Theme.spaceXXS
          visible: root.itemCount > 0
          width: countLabel.implicitWidth + Theme.spaceXXS * 2
          height: countLabel.implicitHeight + Theme.spaceXXS
          radius: Theme.pillRadius
          color: Theme.surfaceContainerHighest
          border.width: 1
          border.color: Theme.withAlpha(Theme.primary, 0.55)

          Text {
            id: countLabel
            anchors.centerIn: parent
            text: root.itemIndex
            color: Theme.surfaceText
            font.family: Theme.monoFontFamily
            font.pixelSize: Theme.fontSizeSmall
          }
        }
      }
    }
  }
}
