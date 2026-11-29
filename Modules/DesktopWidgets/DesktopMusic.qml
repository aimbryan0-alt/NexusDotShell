import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs.Common
import qs.Services

PanelWindow {
  id: root

  property var targetScreen: null
  readonly property var player: LyricsService.player
  readonly property string trackTitle: player ? String(player.trackTitle || "") : ""
  readonly property string trackArtist: player ? String(player.trackArtist || "") : ""
  readonly property string artworkUrl: {
    if (!player)
      return ""
    if (player.trackArtUrl)
      return String(player.trackArtUrl)
    const metadata = player.metadata
    return metadata && metadata["mpris:artUrl"]
      ? String(metadata["mpris:artUrl"]) : ""
  }

  function runPrevious() {
    if (root.player && typeof root.player.previous === "function"
        && root.player.canGoPrevious)
      root.player.previous()
  }

  function runNext() {
    if (root.player && typeof root.player.next === "function"
        && root.player.canGoNext)
      root.player.next()
  }

  function togglePlayback() {
    if (root.player && typeof root.player.togglePlaying === "function"
        && root.player.canTogglePlaying)
      root.player.togglePlaying()
  }

  screen: targetScreen
  visible: !!player && trackTitle.trim() !== ""
  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  surfaceFormat.opaque: false
  WlrLayershell.namespace: "nexus-desktop-music"
  WlrLayershell.layer: WlrLayer.Bottom
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  Item {
    width: 376
    height: 116
    x: 28
    y: parent.height - height - 34

    Rectangle {
      anchors.fill: parent
      radius: Theme.popupRadius
      color: Theme.surfaceContainer
      border.width: 1
      border.color: Theme.outlineVariant
    }

    Row {
      anchors.fill: parent
      anchors.margins: 14
      spacing: 13

      ClippingRectangle {
        width: 86
        height: 86
        radius: 17
        color: Theme.surfaceContainerHigh

        Image {
          id: cover
          anchors.fill: parent
          source: root.artworkUrl
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          cache: true
          mipmap: true
          smooth: true
          visible: status === Image.Ready
        }

        Text {
          anchors.centerIn: parent
          text: "♫"
          color: Theme.primary
          font.pixelSize: 34
          visible: cover.status !== Image.Ready
        }
      }

      Column {
        width: 245
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Row {
          spacing: 6

          Rectangle {
            width: 6
            height: 6
            radius: 3
            anchors.verticalCenter: parent.verticalCenter
            color: root.player && root.player.isPlaying
              ? Theme.primary : Theme.surfaceVariantText
          }

          Text {
            text: root.player && root.player.isPlaying
              ? "NOW PLAYING" : "PLAYBACK PAUSED"
            color: Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: 9
          }
        }

        Text {
          width: parent.width
          text: root.trackTitle
          color: Theme.surfaceText
          font.family: Theme.fontFamily
          font.pixelSize: 14
          font.weight: Font.DemiBold
          elide: Text.ElideRight
        }

        Text {
          width: parent.width
          text: root.trackArtist || "Artista desconhecido"
          color: Theme.surfaceVariantText
          font.family: Theme.fontFamily
          font.pixelSize: 11
          elide: Text.ElideRight
        }

        Row {
          spacing: 9

          Repeater {
            model: [
              { glyph: "⏮", action: "previous" },
              { glyph: root.player && root.player.isPlaying ? "Ⅱ" : "▶", action: "toggle" },
              { glyph: "⏭", action: "next" }
            ]

            delegate: Rectangle {
              required property var modelData
              width: 25
              height: 25
              radius: 13
              color: modelData.action === "toggle"
                ? Theme.primaryContainer : Theme.surfaceContainerHigh
              opacity: {
                if (modelData.action === "previous")
                  return root.player && root.player.canGoPrevious ? 1 : 0.4
                if (modelData.action === "next")
                  return root.player && root.player.canGoNext ? 1 : 0.4
                return root.player && root.player.canTogglePlaying ? 1 : 0.4
              }

              Text {
                anchors.centerIn: parent
                text: parent.modelData.glyph
                color: Theme.surfaceText
                font.pixelSize: 12
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (parent.modelData.action === "previous")
                    root.runPrevious()
                  else if (parent.modelData.action === "next")
                    root.runNext()
                  else
                    root.togglePlayback()
                }
              }
            }
          }
        }
      }
    }
  }
}
