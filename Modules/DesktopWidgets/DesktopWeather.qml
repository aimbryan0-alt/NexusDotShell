import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.Services

PanelWindow {
  id: root

  property var targetScreen: null
  property bool weatherRegistered: false

  function syncWeatherReference() {
    if (SettingsData.weatherEnabled && !weatherRegistered) {
      WeatherService.addRef()
      weatherRegistered = true
    } else if (!SettingsData.weatherEnabled && weatherRegistered) {
      WeatherService.removeRef()
      weatherRegistered = false
    }
  }

  function weatherSymbol(code) {
    if (code === 0)
      return "☀"
    if (code === 1 || code === 2)
      return "◐"
    if (code === 3 || code === 45 || code === 48)
      return "☁"
    if (code >= 51 && code <= 67)
      return "☂"
    if (code >= 71 && code <= 86)
      return "❄"
    if (code >= 95)
      return "⚡"
    return "☁"
  }

  screen: targetScreen
  visible: SettingsData.weatherEnabled
  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  surfaceFormat.opaque: false
  WlrLayershell.namespace: "nexus-desktop-weather"
  WlrLayershell.layer: WlrLayer.Bottom
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  Component.onCompleted: syncWeatherReference()
  Component.onDestruction: {
    if (weatherRegistered)
      WeatherService.removeRef()
  }

  Connections {
    target: SettingsData
    function onWeatherEnabledChanged() {
      root.syncWeatherReference()
    }
  }

  Item {
    width: Math.min(360, parent.width - Theme.spaceXL * 2)
    height: Theme.iconSizeLarge + Theme.spaceXL * 2 + Theme.spaceS
    x: Theme.spaceL
    y: Theme.barHeight + Theme.spaceXL

    Rectangle {
      anchors.fill: parent
      radius: Theme.pillRadius
      color: Theme.popupSurfaceColor
      border.width: 1
      border.color: Theme.paperEdgeColor
    }

    Row {
      anchors.fill: parent
      anchors.margins: Theme.spaceM
      spacing: Theme.spaceM

      Text {
        id: weatherIcon
        width: Theme.iconSizeLarge + Theme.spaceXS
        anchors.verticalCenter: parent.verticalCenter
        text: root.weatherSymbol(WeatherService.weather.wCode)
        color: Theme.primary
        font.pixelSize: Theme.iconSizeLarge
        horizontalAlignment: Text.AlignHCenter
      }

      Column {
        id: weatherReading
        width: Theme.fontSizeMedium * 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spaceXXS

        Text {
          text: WeatherService.currentTempText()
          color: Theme.surfaceText
          font.family: Theme.monoFontFamily
          font.pixelSize: Theme.fontSizeMedium * 2
          font.weight: Font.DemiBold
        }

        Text {
          width: parent.width
          text: WeatherService.weather.available
            ? WeatherService.weatherCondition(WeatherService.weather.wCode)
            : (WeatherService.weather.loading ? "Carregando previsão..." : "Clima indisponível")
          color: Theme.surfaceVariantText
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall - 1
          elide: Text.ElideRight
        }
      }

      Column {
        width: parent.width - weatherIcon.width - weatherReading.width - parent.spacing * 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spaceXS

        Item {
          width: parent.width
          height: Theme.fontSizeSmall

          Text {
            anchors.left: parent.left
            anchors.leftMargin: weatherAccent.visible
              ? weatherAccent.width + Theme.spaceXXS : 0
            anchors.verticalCenter: parent.verticalCenter
            text: "WEATHER"
            color: Theme.primary
            font.family: Theme.monoFontFamily
            font.pixelSize: Theme.fontSizeSmall - 3
          }

          PixelAccent {
            id: weatherAccent
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: Theme.pixelUiEnabled
            compact: true
            active: WeatherService.weather.loading
          }

          Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: WeatherService.weather.loading ? "UPDATING" : "LIVE"
            color: Theme.surfaceVariantText
            font.family: Theme.monoFontFamily
            font.pixelSize: Theme.fontSizeSmall - 3
          }
        }

        Text {
          width: parent.width
          text: {
            const city = WeatherService.weather.city
              || (WeatherService.location ? WeatherService.location.city : "")
            return city || "Localização não definida"
          }
          color: Theme.surfaceText
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall - 1
          elide: Text.ElideRight
        }
      }
    }
  }
}
