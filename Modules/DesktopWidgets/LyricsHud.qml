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
  readonly property string trackTitle: player ? String(player.trackTitle || "Faixa desconhecida") : ""
  readonly property string trackArtist: player ? String(player.trackArtist || "Artista desconhecido") : ""
  readonly property string artworkUrl: {
    if (!player)
      return ""
    if (player.trackArtUrl)
      return String(player.trackArtUrl)
    const metadata = player.metadata
    return metadata && metadata["mpris:artUrl"] ? String(metadata["mpris:artUrl"]) : ""
  }
  readonly property string currentLyric: {
    if (LyricsService.synced && LyricsService.lines.length > 0) {
      const index = LyricsService.activeIndex >= 0
        ? LyricsService.activeIndex : 0
      return LyricsService.lines[index] ? LyricsService.lines[index].x : ""
    }
    return LyricsService.plainLines.length > 0
      ? String(LyricsService.plainLines[0]) : ""
  }
  readonly property string nextLyric: {
    if (LyricsService.synced) {
      const index = LyricsService.activeIndex >= 0
        ? LyricsService.activeIndex + 1 : 1
      return LyricsService.lines[index] ? LyricsService.lines[index].x : ""
    }
    return LyricsService.plainLines.length > 1
      ? String(LyricsService.plainLines[1]) : ""
  }

  screen: root.targetScreen
  visible: SettingsData.lyricsHudEnabled && !!root.player && root.trackTitle !== ""
  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  surfaceFormat.opaque: false
  WlrLayershell.namespace: "nexus-live-lyrics"
  WlrLayershell.layer: WlrLayer.Bottom
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  Item {
    id: hud
    width: 320
    height: 326

    x: SettingsData.lyricsHudPosition === "right-center"
      || SettingsData.lyricsHudPosition === "bottom-right"
      ? parent.width - width - 26 : 26
    y: SettingsData.lyricsHudPosition === "right-center"
      || SettingsData.lyricsHudPosition === "left-center"
      ? (parent.height - height) / 2
      : SettingsData.lyricsHudPosition === "top-left"
        ? 26 : parent.height - height - 26

    Rectangle {
      anchors.fill: parent
      radius: Theme.popupRadius
      color: Theme.withAlpha(Theme.surfaceDim, 0.91)
      border.width: 1
      border.color: Theme.pixelUiEnabled
        ? Theme.withAlpha(Theme.tertiary, 0.68)
        : Theme.withAlpha(Theme.primary, 0.48)
    }

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: 1
      height: 1
      radius: 1
      color: Theme.withAlpha(Theme.surfaceText, 0.16)
    }

    Column {
      anchors.fill: parent
      anchors.margins: 17
      spacing: 8

      Row {
        width: parent.width
        height: 24
        spacing: 8

        PixelAccent {
          anchors.verticalCenter: parent.verticalCenter
          visible: Theme.pixelUiEnabled
          compact: true
          active: LyricsService.state === "ready"
        }

        Text {
          width: parent.width - 80
          height: 24
          anchors.verticalCenter: parent.verticalCenter
          text: "Letras"
          color: Theme.primary
          font.family: Theme.monoFontFamily
          font.pixelSize: 9
          font.weight: Font.DemiBold
          elide: Text.ElideRight
        }

        Text {
          text: "⌖"
          width: 24
          height: 24
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.surfaceVariantText
          font.pixelSize: 16
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              const positions = ["right-center", "left-center", "bottom-right", "bottom-left"]
              const index = positions.indexOf(SettingsData.lyricsHudPosition)
              SettingsData.set("lyricsHudPosition", positions[(index + 1) % positions.length])
            }
          }
        }

        Text {
          text: "×"
          width: 24
          height: 24
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.surfaceVariantText
          font.pixelSize: 19
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: SettingsData.set("lyricsHudEnabled", false)
          }
        }
      }

      Item {
        width: parent.width
        height: 105

        ClippingRectangle {
          width: 88
          height: 88
          anchors.centerIn: parent
          radius: 20
          color: Theme.withAlpha(Theme.primaryContainer, 0.48)

          Image {
            id: coverImage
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
            visible: coverImage.status !== Image.Ready
          }
        }
      }

      Column {
        width: parent.width
        spacing: 3

        Text {
          width: parent.width
          text: root.trackTitle
          color: Theme.surfaceText
          font.family: Theme.fontFamily
          font.pixelSize: 14
          font.weight: Font.DemiBold
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
        }

        Text {
          width: parent.width
          text: root.trackArtist
          color: Theme.surfaceVariantText
          font.family: Theme.fontFamily
          font.pixelSize: 11
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Theme.withAlpha(Theme.primary, 0.22)
      }

      Item {
        width: parent.width
        height: 67

        Column {
          anchors.centerIn: parent
          width: parent.width - 8
          spacing: 5

          Text {
            width: parent.width
            text: LyricsService.state === "ready"
              ? (root.currentLyric || "Aguardando a próxima linha…")
              : LyricsService.state === "loading"
                ? "Procurando letras…"
                : LyricsService.state === "instrumental"
                  ? "Faixa instrumental"
                  : "Letras indisponíveis"
            color: Theme.surfaceText
            font.family: Theme.fontFamily
            font.pixelSize: 15
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
          }

          Text {
            width: parent.width
            visible: root.nextLyric !== ""
            text: root.nextLyric
            color: Theme.withAlpha(Theme.surfaceVariantText, 0.78)
            font.family: Theme.fontFamily
            font.pixelSize: 10
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 1
          }
        }
      }

      Item {
        width: parent.width
        height: 15

        Text {
          anchors.centerIn: parent
          text: LyricsService.state === "ready"
            ? (LyricsService.synced ? "●  SYNCED" : "●  LYRICS")
            : LyricsService.state === "loading" ? "◌  SEARCHING" : "●  NEXUS"
          color: Theme.withAlpha(Theme.primary, 0.9)
          font.family: Theme.monoFontFamily
          font.pixelSize: 8
        }
      }
    }
  }

  property bool _lyricsViewRegistered: false

  function syncLyricsViewRegistration() {
    if (root.visible && !root._lyricsViewRegistered) {
      root._lyricsViewRegistered = true
      LyricsService.addLyricsViewRef()
    } else if (!root.visible && root._lyricsViewRegistered) {
      root._lyricsViewRegistered = false
      LyricsService.removeLyricsViewRef()
    }
  }

  onVisibleChanged: root.syncLyricsViewRegistration()
  Component.onCompleted: root.syncLyricsViewRegistration()
  Component.onDestruction: {
    if (root._lyricsViewRegistered)
      LyricsService.removeLyricsViewRef()
  }
}
