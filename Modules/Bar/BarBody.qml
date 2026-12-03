import QtQuick
import qs.Common
import qs.Modules.Bar.Widgets

// A single transparent rail of independent capsules. Excess content scrolls
// horizontally; it never wraps or paints over another widget.
Item {
  id: root

  property QtObject screen: null
  property QtObject barWindow: null

  readonly property int spacing: Math.max(Theme.spaceXXS,
    Math.min(Theme.spaceXS,
      typeof SettingsData !== "undefined" ? SettingsData.barSpacing : Theme.spaceXXS))
  readonly property int innerPadding: Math.max(Theme.spaceXS,
    Math.min(Theme.spaceS,
      typeof SettingsData !== "undefined" ? SettingsData.barInnerPadding : Theme.spaceXS))
  readonly property bool groupCpuMemory:
    root.hasEnabledWidget("cpuUsage") && root.hasEnabledWidget("memUsage")

  implicitHeight: Theme.barHeight + Theme.space2() * 2

  Component { id: launcherButtonComp; LauncherButton {} }
  Component { id: profileComp; ProfileWidget {} }
  Component { id: submapComp; SubmapWidget {} }
  Component { id: workspaceSwitcherComp; WorkspacesWidget {} }
  Component { id: runningAppsComp; RunningAppsWidget {} }
  Component { id: playerComp; PlayerWidget {} }
  Component { id: clockComp; ClockWidget {} }
  Component { id: systemTrayComp; SystemTrayWidget {} }
  Component { id: cpuUsageComp; CpuWidget {} }
  Component { id: cpuTemperatureComp; TemperatureWidget {} }
  Component { id: memUsageComp; RamWidget {} }
  Component { id: diskUsageComp; DiskWidget {} }
  Component { id: batteryComp; BatteryWidget {} }
  Component { id: settingsComp; SettingsWidget {} }
  Component { id: notepadComp; NotesWidget {} }
  Component { id: notificationComp; NotificationWidget {} }
  Component { id: wallpaperCarouselComp; WallpaperCarouselWidget {} }
  Component { id: networkComp; NetworkWidget {} }

  function registryFor(id) {
    switch (id) {
    case "launcherButton": return launcherButtonComp
    case "profileButton": return profileComp
    case "submap": return submapComp
    case "workspaceSwitcher": return workspaceSwitcherComp
    case "runningApps": return runningAppsComp
    case "player": return playerComp
    case "clock": return clockComp
    case "systemTray": return systemTrayComp
    case "cpuUsage": return cpuUsageComp
    case "cpuTemperature": return cpuTemperatureComp
    case "memUsage": return memUsageComp
    case "diskUsage": return diskUsageComp
    case "battery": return batteryComp
    case "controlCenterButton": return settingsComp
    case "notepadButton": return notepadComp
    case "notificationButton": return notificationComp
    case "wallpaperCarousel": return wallpaperCarouselComp
    case "networkMonitor": return networkComp
    default: return null
    }
  }

  function hasEnabledWidget(id) {
    const lists = [
      SettingsData.barLeftWidgets,
      SettingsData.barCenterWidgets,
      SettingsData.barRightWidgets
    ]
    for (let listIndex = 0; listIndex < lists.length; listIndex++) {
      const list = lists[listIndex] || []
      for (let widgetIndex = 0; widgetIndex < list.length; widgetIndex++) {
        const entry = list[widgetIndex]
        if (entry && entry.id === id && entry.enabled === true)
          return true
      }
    }
    return false
  }

  property var _created: []

  function fillWidgets(list, accent) {
    if (!list)
      return

    for (var i = 0; i < list.length; i++) {
      var entry = list[i]
      if (!entry || entry.enabled !== true)
        continue

      // Window titles are intentionally omitted from the Nexus bar.
      if (entry.id === "focusedWindow")
        continue

      if (root.groupCpuMemory && entry.id === "memUsage")
        continue

      var comp = root.registryFor(entry.id)
      if (comp && comp.status === Component.Error)
        console.error("MQBAR component error for", entry.id, ":", comp.errorString())
      if (comp === null)
        continue

      var initProps = {
        "screen": root.screen,
        "parentScreen": root.screen,
        "barWindow": root.barWindow,
        "sectionTint": Theme.withAlpha(accent, 0.14)
      }

      if (root.groupCpuMemory && entry.id === "cpuUsage")
        initProps["groupedMemory"] = true

      var obj = comp.createObject(widgetRow, initProps)
      if (obj) {
        root._created.push(obj)
      } else {
        console.error("MQBAR failed to create obj for:", entry.id)
      }
    }
  }

  function rebuild() {
    for (var i = 0; i < root._created.length; i++)
      root._created[i].destroy()

    root._created = []
    root.fillWidgets(SettingsData.barLeftWidgets, Theme.secondary)
    root.fillWidgets(SettingsData.barCenterWidgets, Theme.primary)
    root.fillWidgets(SettingsData.barRightWidgets, Theme.tertiary)
  }

  Component.onCompleted: root.rebuild()

  Connections {
    target: SettingsData
    function onSettingsApplied() {
      root.rebuild()
    }
  }

  // No full-width background: only BasePill widgets render visible surfaces.
  Flickable {
    id: widgetViewport
    x: root.innerPadding
    width: Math.max(0, root.width - root.innerPadding * 2)
    height: Math.min(Theme.barHeight, root.height)
    anchors.verticalCenter: parent.verticalCenter
    contentWidth: widgetRow.implicitWidth
    contentHeight: height
    flickableDirection: Flickable.HorizontalFlick
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentWidth > width
    clip: true

    Row {
      id: widgetRow
      x: 0
      height: implicitHeight
      width: implicitWidth
      anchors.verticalCenter: parent.verticalCenter
      spacing: root.spacing
    }
  }
}
