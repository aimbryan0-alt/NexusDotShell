import QtQuick
import Quickshell
import qs.Common
import qs.Modules.Bar.Widgets

// Compact world-clock HUD. It only refreshes while the popup is visible.
PopupWindow {
  id: root

  property var barWindow: null
  property real anchorX: 0
  property real anchorY: 0
  property int refreshKey: 0

  readonly property var cities: [
    { "name": "São Paulo", "country": "BRASIL", "timeZone": "America/Sao_Paulo", "accent": Theme.primary },
    { "name": "Nova York", "country": "ESTADOS UNIDOS", "timeZone": "America/New_York", "accent": Theme.secondary },
    { "name": "Londres", "country": "REINO UNIDO", "timeZone": "Europe/London", "accent": Theme.tertiary },
    { "name": "Tóquio", "country": "JAPÃO", "timeZone": "Asia/Tokyo", "accent": Theme.primary }
  ]

  anchor.window: root.barWindow
  anchor.rect.x: Math.max(Theme.spaceS, Math.min(
    (root.barWindow ? root.barWindow.width : Screen.width) - implicitWidth - Theme.spaceS,
    root.anchorX - implicitWidth / 2
  ))
  anchor.rect.y: root.anchorY + Theme.spaceXS
  visible: false
  grabFocus: true
  color: "transparent"
  surfaceFormat.opaque: false
  implicitWidth: Math.min(460, Math.max(340, Screen.width - Theme.spaceL * 2))
  implicitHeight: 324

  function toggle(ax, ay) {
    anchorX = ax
    anchorY = ay
    visible = !visible
    if (visible)
      refreshKey++
  }

  function formatTime(timeZone) {
    const refresh = root.refreshKey
    try {
      return new Intl.DateTimeFormat("pt-BR", {
        timeZone: timeZone,
        hour: "2-digit",
        minute: "2-digit",
        hourCycle: "h23"
      }).format(new Date())
    } catch (error) {
      return "--:--"
    }
  }

  function formatDate(timeZone) {
    const refresh = root.refreshKey
    try {
      return new Intl.DateTimeFormat("pt-BR", {
        timeZone: timeZone,
        weekday: "short",
        day: "2-digit",
        month: "short"
      }).format(new Date())
    } catch (error) {
      return ""
    }
  }

  Timer {
    interval: 30000
    repeat: true
    running: root.visible
    onTriggered: root.refreshKey++
  }

  Rectangle {
    anchors.fill: parent
    radius: Theme.popupRadius
    color: Theme.popupSurfaceColor
    border.width: 1
    border.color: Theme.popupBorderColor
    focus: true
    Keys.priority: Keys.BeforeItem
    Keys.onEscapePressed: root.visible = false

    Column {
      anchors.fill: parent
      anchors.margins: Theme.spaceL
      spacing: Theme.spaceS

      Row {
        width: parent.width
        height: 48
        spacing: Theme.spaceS

        DmsIcon {
          id: globeIcon
          anchors.verticalCenter: parent.verticalCenter
          name: "public"
          size: Theme.iconSize
          color: Theme.primary
        }

        Column {
          id: heading
          anchors.verticalCenter: parent.verticalCenter
          spacing: Theme.spaceXXS

          Text {
            text: qsTr("Relógio mundial")
            color: Theme.widgetTextColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.DemiBold
          }

          Text {
            text: qsTr("Fusos pelo mundo")
            color: Theme.withAlpha(Theme.surfaceText, 0.78)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
          }
        }

        Item {
          width: Math.max(0, parent.width - globeIcon.width - heading.width - liveBadge.width - closeButton.width - Theme.spaceS * 4)
          height: 1
        }

        Rectangle {
          id: liveBadge
          anchors.verticalCenter: parent.verticalCenter
          width: liveLabel.implicitWidth + Theme.spaceM * 2
          height: Theme.spaceXL + Theme.spaceS
          radius: Theme.pillRadius
          color: Theme.withAlpha(Theme.tertiary, 0.14)

          Text {
            id: liveLabel
            anchors.centerIn: parent
            text: qsTr("AO VIVO")
            color: Theme.tertiary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
          }
        }

        Rectangle {
          id: closeButton
          width: Theme.spaceXL + Theme.spaceS
          height: Theme.spaceXL + Theme.spaceS
          anchors.verticalCenter: parent.verticalCenter
          radius: Theme.pillRadius
          color: closeClockMouse.containsMouse
            ? Theme.withAlpha(Theme.error, Theme.stateHoverOpacity)
            : "transparent"

          DmsIcon {
            anchors.centerIn: parent
            name: "close"
            size: Theme.iconSizeSmall
            color: closeClockMouse.containsMouse ? Theme.error : Theme.widgetInactiveIconColor
          }

          MouseArea {
            id: closeClockMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.visible = false
          }
        }
      }

      Grid {
        width: parent.width
        columns: 2
        columnSpacing: Theme.spaceS
        rowSpacing: Theme.spaceS

        Repeater {
          model: root.cities

          delegate: Rectangle {
            required property var modelData
            width: (parent.width - parent.columnSpacing) / 2
            height: 92
            radius: Theme.cornerRadius
            color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.78)
            border.width: 1
            border.color: Theme.withAlpha(Theme.outlineVariant, 0.58)

            Rectangle {
              anchors.left: parent.left
              anchors.top: parent.top
              anchors.bottom: parent.bottom
              width: Theme.spaceXXS
              radius: Theme.pillRadius
              color: modelData.accent
            }

            Column {
              anchors.fill: parent
              anchors.leftMargin: Theme.spaceM
              anchors.rightMargin: Theme.spaceS
              anchors.topMargin: Theme.spaceS
              anchors.bottomMargin: Theme.spaceS
              spacing: Theme.spaceXXS

              Row {
                width: parent.width
                spacing: Theme.spaceXS

                Text {
                  width: parent.width - countryLabel.implicitWidth - parent.spacing
                  text: modelData.name
                  color: Theme.widgetTextColor
                  font.family: Theme.fontFamily
                  font.pixelSize: Theme.fontSizeSmall
                  font.weight: Font.Medium
                  elide: Text.ElideRight
                }

                Text {
                  id: countryLabel
                  width: implicitWidth
                  text: modelData.country
                  color: Theme.withAlpha(Theme.surfaceText, 0.78)
                  font.family: Theme.fontFamily
                  font.pixelSize: Theme.fontSizeSmall
                  horizontalAlignment: Text.AlignRight
                  elide: Text.ElideRight
                }
              }

              Text {
                text: root.formatTime(modelData.timeZone)
                color: Theme.widgetTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium * 2
                font.weight: Font.DemiBold
              }

              Text {
                text: root.formatDate(modelData.timeZone)
                color: Theme.withAlpha(Theme.surfaceText, 0.78)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
              }
            }
          }
        }
      }

      Text {
        width: parent.width
        text: qsTr("Atualiza a cada 30 segundos enquanto aberto")
        color: Theme.withAlpha(Theme.surfaceText, 0.78)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        horizontalAlignment: Text.AlignRight
      }
    }
  }
}
