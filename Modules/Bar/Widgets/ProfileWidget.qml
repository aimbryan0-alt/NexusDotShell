import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import qs.Common
import qs.Modules.Bar.Widgets
import qs.Services

// Nexus profile menu: personal context and reversible quick controls only.
BasePill {
  id: root

  property var barWindow: null
  property var parentScreen: null
  property bool panelOpen: false
  property real popupX: 0
  property real popupY: 0

  readonly property string username: String(
    Quickshell.env("USER") || Quickshell.env("LOGNAME") || qsTr("Usuário")
  )
  readonly property string userInitial: root.username.trim().charAt(0).toUpperCase() || "N"
  readonly property var wifiDevice: Networking.devices
    ? Networking.devices.values.find(device => device.type === DeviceType.Wifi) || null
    : null
  readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
  readonly property var audioSink: Pipewire.defaultAudioSink
  readonly property bool wifiActive: !!root.wifiDevice && Networking.wifiEnabled
  readonly property bool bluetoothActive: !!root.bluetoothAdapter && root.bluetoothAdapter.enabled
  readonly property bool audioMuted: !!root.audioSink && !!root.audioSink.audio
    && root.audioSink.audio.muted

  function togglePanel() {
    if (root.panelOpen) {
      root.panelOpen = false
      return
    }
    if (!root.barWindow)
      return
    const point = root.mapToItem(root.barWindow.contentItem, 0, root.height)
    const popupWidth = Math.min(360, root.parentScreen
      ? root.parentScreen.width - Theme.spaceL * 2 : 360)
    root.popupX = Math.round(Math.max(Theme.spaceS, Math.min(
      (root.parentScreen ? root.parentScreen.width : root.barWindow.width)
        - popupWidth - Theme.spaceS,
      point.x + root.width / 2 - popupWidth / 2
    )))
    root.popupY = Math.round(point.y + Theme.spaceXS)
    root.panelOpen = true
  }

  function openCalendar() {
    if (!root.barWindow)
      return
    const point = root.mapToItem(root.barWindow.contentItem, 0, root.height)
    const x = point.x + root.width / 2
    const y = root.barWindow.height
    root.panelOpen = false
    Qt.callLater(function() { calendarOverview.toggle(x, y) })
  }

  function openWorldClock() {
    if (!root.barWindow)
      return
    const point = root.mapToItem(root.barWindow.contentItem, 0, root.height)
    const x = point.x + root.width / 2
    const y = root.barWindow.height
    root.panelOpen = false
    Qt.callLater(function() { worldClockOverlay.toggle(x, y) })
  }

  function openWallpapers() {
    root.panelOpen = false
    Qt.callLater(function() { WallpaperService.openOverview(root.parentScreen) })
  }

  onClicked: root.togglePanel()
  onRightClicked: root.togglePanel()

  Accessible.name: qsTr("Perfil e controles rápidos de %1").arg(root.username)

  content: Component {
    Item {
      implicitWidth: 34
      implicitHeight: 30

      Rectangle {
        anchors.centerIn: parent
        width: 28
        height: 28
        radius: Theme.pillRadius
        color: Theme.withAlpha(Theme.primary, 0.16)
        border.width: 1
        border.color: Theme.withAlpha(Theme.primary, 0.56)

        Text {
          anchors.centerIn: parent
          text: root.userInitial
          color: Theme.onPrimaryContainer
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
          font.weight: Font.Bold
        }
      }
    }
  }

  CalendarOverview {
    id: calendarOverview
    barWindow: root.barWindow
  }

  WorldClockOverlay {
    id: worldClockOverlay
    barWindow: root.barWindow
  }

  PopupWindow {
    id: profilePopup
    anchor.window: root.barWindow
    anchor.rect.x: root.popupX
    anchor.rect.y: root.popupY
    visible: root.panelOpen
    grabFocus: true
    color: "transparent"
    surfaceFormat.opaque: false
    implicitWidth: Math.min(360, root.parentScreen
      ? root.parentScreen.width - Theme.spaceL * 2 : 360)
    implicitHeight: profileContent.implicitHeight + Theme.spaceM * 2

    onVisibleChanged: {
      if (!visible)
        root.panelOpen = false
    }

    Rectangle {
      id: profileSurface
      anchors.fill: parent
      radius: Theme.popupRadius
      color: Theme.popupSurfaceColor
      border.width: 1
      border.color: Theme.popupBorderColor
      focus: true
      Keys.priority: Keys.BeforeItem
      Keys.onEscapePressed: root.panelOpen = false

      Column {
        id: profileContent
        anchors.fill: parent
        anchors.margins: Theme.spaceM
        spacing: Theme.spaceXS

        Rectangle {
          width: parent.width
          height: 68
          radius: Theme.pillRadius
          color: Theme.withAlpha(Theme.surfaceContainerHighest, 0.78)
          border.width: 1
          border.color: Theme.withAlpha(Theme.primary, 0.48)

          Rectangle {
            x: Theme.spaceXS
            y: Theme.spaceS
            width: Theme.spaceXXS + 1
            height: parent.height - Theme.spaceS * 2
            radius: Theme.pillRadius
            color: Theme.primary
          }

          Row {
            anchors.fill: parent
            anchors.leftMargin: Theme.spaceS + Theme.spaceXS
            anchors.rightMargin: Theme.spaceS
            spacing: Theme.spaceXS

            Rectangle {
              width: 42
              height: 42
              anchors.verticalCenter: parent.verticalCenter
              radius: Theme.pillRadius
              color: Theme.primaryContainer
              border.width: 1
              border.color: Theme.withAlpha(Theme.primary, 0.42)

              Text {
                anchors.centerIn: parent
                text: root.userInitial
                color: Theme.onPrimaryContainer
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium * 1.5
                font.weight: Font.Bold
              }
            }

            Column {
              width: parent.width - 42 - timeBadge.width - closeButton.width
                - parent.spacing * 3
              anchors.verticalCenter: parent.verticalCenter
              spacing: Theme.spaceXXS

              Text {
                width: parent.width
                text: root.username
                color: Theme.surfaceText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium + 2
                font.weight: Font.DemiBold
                elide: Text.ElideRight
              }

              Text {
                width: parent.width
                text: ClockService.weekdayString + " · " + ClockService.dateString
                color: Theme.surfaceVariantText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                elide: Text.ElideRight
              }
            }

            Rectangle {
              id: timeBadge
              width: 78
              height: 40
              anchors.verticalCenter: parent.verticalCenter
              radius: Theme.pillRadius
              color: Theme.withAlpha(Theme.primary, 0.16)
              border.width: 1
              border.color: Theme.withAlpha(Theme.primary, 0.36)

              Row {
                anchors.centerIn: parent
                spacing: Theme.spaceXXS

                DmsIcon {
                  anchors.verticalCenter: parent.verticalCenter
                  name: "schedule"
                  size: Theme.iconSizeSmall
                  color: Theme.primary
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  text: ClockService.timeString
                  color: Theme.surfaceText
                  font.family: Theme.monoFontFamily
                  font.pixelSize: Theme.fontSizeSmall
                  font.weight: Font.DemiBold
                }
              }
            }

            Rectangle {
              id: closeButton
              width: 28
              height: 28
              anchors.verticalCenter: parent.verticalCenter
              radius: Theme.pillRadius
              color: closeMouse.containsMouse
                ? Theme.withAlpha(Theme.error, Theme.stateHoverOpacity)
                : "transparent"

              DmsIcon {
                anchors.centerIn: parent
                name: "close"
                size: Theme.iconSizeSmall
                color: closeMouse.containsMouse ? Theme.error : Theme.widgetInactiveIconColor
              }

              MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.panelOpen = false
              }
            }
          }
        }

        Text {
          width: parent.width
          text: qsTr("CONTROLES RÁPIDOS")
          color: Theme.surfaceVariantText
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall - 1
          font.weight: Font.DemiBold
        }

        Grid {
          width: parent.width
          columns: 2
          columnSpacing: Theme.spaceS
          rowSpacing: Theme.spaceS

          Repeater {
            model: [
              { key: "wifi", label: "Wi-Fi", icon: "wifi", active: root.wifiActive, available: !!root.wifiDevice },
              { key: "bluetooth", label: "Bluetooth", icon: "bluetooth", active: root.bluetoothActive, available: !!root.bluetoothAdapter },
              { key: "audio", label: "Áudio", icon: root.audioMuted ? "volume_off" : "volume_up", active: !!root.audioSink && !root.audioMuted, available: !!root.audioSink && !!root.audioSink.audio },
              { key: "lyrics", label: "HUD de letras", icon: "music_note", active: SettingsData.lyricsHudEnabled, available: true }
            ]

            delegate: Rectangle {
              required property var modelData
              width: (parent.width - parent.columnSpacing) / 2
              height: 52
              radius: Theme.pillRadius
              color: modelData.active
                ? Theme.withAlpha(Theme.primaryContainer, 0.94)
                : Theme.withAlpha(Theme.surfaceContainerHigh, 0.62)
              border.width: 1
              border.color: modelData.active
                ? Theme.withAlpha(Theme.primary, 0.58)
                : Theme.withAlpha(Theme.outlineVariant, 0.4)

              opacity: modelData.available ? 1 : 0.5

              Row {
                anchors.fill: parent
                anchors.leftMargin: Theme.spaceM
                anchors.rightMargin: Theme.spaceM
                spacing: Theme.spaceS

                Rectangle {
                  width: 30
                  height: 30
                  anchors.verticalCenter: parent.verticalCenter
                  radius: Theme.pillRadius
                  color: modelData.active
                    ? Theme.withAlpha(Theme.primary, 0.16)
                    : Theme.withAlpha(Theme.surfaceText, 0.06)

                  DmsIcon {
                    anchors.centerIn: parent
                    name: modelData.icon
                    size: Theme.iconSizeSmall
                    color: modelData.active ? Theme.onPrimaryContainer : Theme.surfaceVariantText
                  }
                }

                Column {
                  width: parent.width - 38
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Theme.spaceXXS

                  Text {
                    width: parent.width
                    text: modelData.label
                    color: modelData.active ? Theme.onPrimaryContainer : Theme.surfaceText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                  }

                  Text {
                    width: parent.width
                    text: !modelData.available ? qsTr("Indisponível")
                      : modelData.active ? qsTr("Ativo") : qsTr("Desativado")
                    color: modelData.active ? Theme.onPrimaryContainer : Theme.surfaceVariantText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall - 2
                  }
                }
              }

              MouseArea {
                anchors.fill: parent
                enabled: modelData.available
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                  if (modelData.key === "wifi" && root.wifiDevice)
                    Networking.wifiEnabled = !Networking.wifiEnabled
                  else if (modelData.key === "bluetooth" && root.bluetoothAdapter)
                    root.bluetoothAdapter.enabled = !root.bluetoothAdapter.enabled
                  else if (modelData.key === "audio" && root.audioSink && root.audioSink.audio)
                    root.audioSink.audio.muted = !root.audioSink.audio.muted
                  else if (modelData.key === "lyrics")
                    SettingsData.set("lyricsHudEnabled", !SettingsData.lyricsHudEnabled)
                }
              }
            }
          }
        }

        Text {
          width: parent.width
          text: qsTr("ATALHOS")
          color: Theme.surfaceVariantText
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall - 1
          font.weight: Font.DemiBold
        }

        Row {
          width: parent.width
          height: 40
          spacing: Theme.spaceXS

          ProfileShortcut {
            width: (parent.width - parent.spacing * 2) / 3
            iconName: "calendar_month"
            label: qsTr("Agenda")
            onClicked: root.openCalendar()
          }

          ProfileShortcut {
            width: (parent.width - parent.spacing * 2) / 3
            iconName: "public"
            label: qsTr("Horários")
            onClicked: root.openWorldClock()
          }

          ProfileShortcut {
            width: (parent.width - parent.spacing * 2) / 3
            iconName: "wallpaper"
            label: qsTr("Fundos")
            onClicked: root.openWallpapers()
          }
        }
      }
    }
  }

  component ProfileShortcut: Item {
    id: shortcut
    property string iconName: "circle"
    property string label: ""
    signal clicked

    Rectangle {
      anchors.fill: parent
      radius: Theme.pillRadius
      color: shortcutMouse.containsMouse
        ? Theme.withAlpha(Theme.primary, Theme.stateHoverOpacity)
        : Theme.withAlpha(Theme.surfaceContainerHigh, 0.68)

      Row {
        anchors.centerIn: parent
        spacing: Theme.spaceXS

        DmsIcon {
          anchors.verticalCenter: parent.verticalCenter
          name: shortcut.iconName
          size: Theme.iconSizeSmall
          color: Theme.primary
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: shortcut.label
          color: Theme.surfaceText
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall - 1
        }
      }

      MouseArea {
        id: shortcutMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: shortcut.clicked()
      }
    }
  }
}
