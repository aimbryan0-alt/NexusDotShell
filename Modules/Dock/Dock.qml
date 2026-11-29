import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Common

// Material 3 dock: tonal container, rounded-square tiles, state layers.
Item {
  id: root

  property var screen: null
  property bool dockHovered: false
  property bool triggerHovered: false

  readonly property real baseIconSize: Math.max(36, Math.min(
    64, Number(SettingsData.dockIconSize) || 45
  ))
  readonly property var monitorWindows: {
    const monitorName = root.screen ? root.screen.name : ""
    const windows = Hyprland.toplevels ? Hyprland.toplevels.values : []
    return windows.filter(window =>
      window && window.wayland && window.monitor
        && (!monitorName || window.monitor.name === monitorName)
    )
  }
  function appAliases(value) {
    const full = String(value || "").toLowerCase().replace(/\.desktop$/, "")
    const tail = full.split(".").pop()
    return full ? [full, tail] : []
  }
  function desktopEntryForAppId(appId) {
    const aliases = root.appAliases(appId)
    if (aliases.length === 0 || !DesktopEntries.applications)
      return null
    const entries = DesktopEntries.applications.values || []
    return entries.find(entry =>
      root.appAliases(entry.id).some(alias => aliases.indexOf(alias) !== -1)
    ) || null
  }
  function matchesPinnedWindow(entry, window) {
    if (!entry || !window)
      return false
    const pinnedAliases = root.appAliases(entry.id)
    const windowValues = [window.class, window.initialClass,
      window.wayland ? window.wayland.appId : ""]
    return windowValues.some(value =>
      root.appAliases(value).some(alias => pinnedAliases.indexOf(alias) !== -1)
    )
  }
  function isFocusedEntry(entry) {
    const window = root.runningWindowFor(entry)
    return !!(window && window.wayland && window.wayland.activated)
  }
  function runningWindowFor(entry) {
    return root.monitorWindows.find(window => root.matchesPinnedWindow(entry, window)) || null
  }
  readonly property var dockWindows: {
    const windows = root.monitorWindows.filter(window =>
      window && window.wayland
        && !root.pinnedEntries.some(entry => root.matchesPinnedWindow(entry, window))
    )
    if (!SettingsData.dockGroupByApp)
      return windows.map(window => window.wayland)
    const seen = []
    const grouped = []
    for (let i = 0; i < windows.length; i++) {
      const appId = String(windows[i].class || windows[i].initialClass
        || windows[i].wayland.appId || windows[i].wayland.title || "")
      if (seen.indexOf(appId) !== -1)
        continue
      seen.push(appId)
      grouped.push(windows[i].wayland)
    }
    return grouped
  }
  readonly property var pinnedEntries: {
    const ids = Array.isArray(SettingsData.dockPinnedApps) ? SettingsData.dockPinnedApps : []
    const entries = DesktopEntries.applications ? DesktopEntries.applications.values : []
    return ids.map(id => entries.find(entry => String(entry.id) === String(id))).filter(entry => !!entry)
  }
  readonly property bool shouldShow: !SettingsData.dockAutoHide
    || root.dockHovered || root.triggerHovered

  Rectangle {
    id: dockSurface
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: root.shouldShow ? 10 : -dockSurface.height - 8
    width: dockRow.implicitWidth + 40
    height: root.baseIconSize + 34
    radius: Math.min(height / 2, Theme.tileRadius * 2)
    color: Theme.withAlpha(Theme.surfaceContainer, 0.94)
    border.width: 1
    border.color: Theme.withAlpha(Theme.outlineVariant, 0.45)
    opacity: root.shouldShow ? 1 : 0
    visible: opacity > 0

    HoverHandler {
      onHoveredChanged: root.dockHovered = hovered
    }

    Behavior on anchors.bottomMargin {
      NumberAnimation {
        duration: Theme.emphasizedDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.emphasizedDecelCurve
      }
    }
    Behavior on opacity {
      NumberAnimation { duration: 130 }
    }

    Row {
      id: dockRow
      anchors.centerIn: parent
      spacing: 8

      Repeater {
        model: root.pinnedEntries
        delegate: Item {
          required property var modelData
          readonly property var entry: modelData
          readonly property real iconSize: root.baseIconSize
          width: iconSize + 12
          height: iconSize + 12
          scale: favoriteMouse.pressed ? 0.94 : (favoriteMouse.containsMouse ? 1.1 : 1.0)
          Behavior on scale {
            NumberAnimation {
              duration: Theme.mediumDuration
              easing.type: Easing.BezierSpline
              easing.bezierCurve: Theme.emphasizedDecelCurve
            }
          }
          Rectangle {
            id: pinnedTile
            anchors.fill: parent
            radius: Theme.tileRadius
            color: root.isFocusedEntry(entry) ? Theme.secondaryContainer : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.mediumDuration } }
          }
          StateLayer {
            anchors.fill: parent
            radius: Theme.tileRadius
            stateColor: root.isFocusedEntry(entry) ? Theme.onSecondaryContainer : Theme.surfaceText
            hovered: favoriteMouse.containsMouse
            pressed: favoriteMouse.pressed
          }
          IconImage {
            anchors.centerIn: parent
            width: iconSize - 4
            height: iconSize - 4
            source: (entry.icon ? Theme.themedIconPath(entry.icon) : "") || Theme.getAppIcon(entry.id || "")
            asynchronous: true
          }
          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: root.runningWindowFor(entry) ? 12 : 4
            height: 4
            radius: 2
            color: Theme.primary
            opacity: root.runningWindowFor(entry) ? 1 : 0.42
            Behavior on width { NumberAnimation { duration: 145 } }
            Behavior on opacity { NumberAnimation { duration: 145 } }
          }
          MouseArea {
            id: favoriteMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton) {
                const pinned = Array.isArray(SettingsData.dockPinnedApps) ? SettingsData.dockPinnedApps : []
                SettingsData.set("dockPinnedApps", pinned.filter(id => id !== String(entry.id)))
                return
              }
              const running = root.runningWindowFor(entry)
              if (running && running.wayland)
                running.wayland.activate()
              else
                entry.execute()
            }
          }
          ToolTip.visible: favoriteMouse.containsMouse
          ToolTip.text: entry.name || "Pinned application"
          ToolTip.delay: 450
        }
      }

      Rectangle {
        visible: root.pinnedEntries.length > 0 && root.dockWindows.length > 0
        width: 2
        height: root.baseIconSize * 0.5
        radius: 1
        color: Theme.outlineVariant
        anchors.verticalCenter: parent.verticalCenter
      }

      Repeater {
        model: root.dockWindows

        delegate: Item {
          required property var modelData
          readonly property var appWindow: modelData || null
          readonly property real iconSize: root.baseIconSize
          visible: !!appWindow

          width: iconSize + 12
          height: iconSize + 12
          scale: iconMouse.pressed ? 0.94 : (iconMouse.containsMouse ? 1.1 : 1.0)
          Behavior on scale {
            NumberAnimation {
              duration: Theme.mediumDuration
              easing.type: Easing.BezierSpline
              easing.bezierCurve: Theme.emphasizedDecelCurve
            }
          }

          Behavior on width {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
          }

          Rectangle {
            id: windowTile
            anchors.fill: parent
            radius: Theme.tileRadius
            color: appWindow && appWindow.activated ? Theme.secondaryContainer : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.mediumDuration } }
          }
          StateLayer {
            anchors.fill: parent
            radius: Theme.tileRadius
            stateColor: appWindow && appWindow.activated ? Theme.onSecondaryContainer : Theme.surfaceText
            hovered: iconMouse.containsMouse
            pressed: iconMouse.pressed
          }

          IconImage {
            anchors.centerIn: parent
            width: iconSize - 4
            height: iconSize - 4
            source: appWindow ? Theme.getAppIcon(appWindow.appId || "") : ""
            asynchronous: true
          }

          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            width: appWindow && appWindow.activated ? 12 : 4
            height: 4
            radius: 2
            color: Theme.primary
            opacity: appWindow && appWindow.activated ? 1 : 0.42
            Behavior on width { NumberAnimation { duration: 145 } }
            Behavior on opacity { NumberAnimation { duration: 145 } }
          }

          MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            enabled: !!appWindow
            onClicked: function(mouse) {
              if (!appWindow)
                return
              if (mouse.button === Qt.RightButton) {
                const entry = root.desktopEntryForAppId(appWindow.appId)
                if (!entry)
                  return
                const pinned = Array.isArray(SettingsData.dockPinnedApps)
                  ? SettingsData.dockPinnedApps : []
                const entryId = String(entry.id)
                if (pinned.indexOf(entryId) === -1)
                  SettingsData.set("dockPinnedApps", pinned.concat([entryId]))
                return
              }
              appWindow.activate()
            }
          }

          ToolTip.visible: !!appWindow && iconMouse.containsMouse && !!(appWindow.title || appWindow.appId)
          ToolTip.text: appWindow
            ? (appWindow.title || appWindow.appId || "Application") + " · right-click to pin"
            : "Application"
          ToolTip.delay: 450
        }
      }

      Text {
        visible: root.pinnedEntries.length === 0 && root.dockWindows.length === 0
        text: "Nenhum app fixado ou aberto"
        color: Theme.surfaceVariantText
        font.family: Theme.fontFamily
        font.pixelSize: 10
        anchors.verticalCenter: parent.verticalCenter
      }
    }
  }

  // Large invisible activation zone: easier to reach without blocking icons.
  Rectangle {
    id: dockActivationZone
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: 42
    z: 0
    color: "transparent"
    visible: SettingsData.dockAutoHide

    HoverHandler {
      onHoveredChanged: root.triggerHovered = hovered
    }
  }
}
