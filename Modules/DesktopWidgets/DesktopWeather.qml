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
    width: 256
    height: 126
    x: 28
    y: 196

    Rectangle {
      anchors.fill: parent
      radius: Theme.popupRadius
      color: Theme.surfaceContainer
      border.width: 1
      border.color: Theme.pixelUiEnabled
        ? Theme.withAlpha(Theme.secondary, 0.48) : Theme.outlineVariant
    }

    Column {
      anchors.fill: parent
      anchors.margins: 16
      spacing: 5

      Item {
        width: parent.width
        height: 13

        Text {
          anchors.left: parent.left
          anchors.leftMargin: weatherAccent.visible
            ? weatherAccent.width + Theme.spaceXXS : 0
          anchors.verticalCenter: parent.verticalCenter
          text: "WEATHER"
          color: Theme.primary
          font.family: Theme.monoFontFamily
          font.pixelSize: 9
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
          font.pixelSize: 9
        }
      }

      Row {
        width: parent.width
        spacing: 12

        Text {
          text: root.weatherSymbol(WeatherService.weather.wCode)
          color: Theme.primary
          font.pixelSize: 38
          anchors.verticalCenter: parent.verticalCenter
        }

        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 1

          Text {
            text: WeatherService.currentTempText()
            color: Theme.surfaceText
            font.family: Theme.monoFontFamily
            font.pixelSize: 30
            font.weight: Font.DemiBold
          }

          Text {
            text: WeatherService.weather.available
              ? WeatherService.weatherCondition(WeatherService.weather.wCode)
              : (WeatherService.weather.loading ? "Carregando previsão..." : "Clima indisponível")
            color: Theme.surfaceVariantText
            font.family: Theme.fontFamily
            font.pixelSize: 11
          }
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
        font.pixelSize: 11
        elide: Text.ElideRight
      }
    }
  }
}
