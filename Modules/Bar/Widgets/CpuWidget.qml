import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import qs.Common
import qs.Modules.Bar.Widgets
import qs.Modules.SystemMonitor
import qs.Services

// CPU usage pill. Reads the shared SystemStatsService so all stats share one
// poller. Left click cycles the display format (percent vs a short label).
BasePill {
  id: root

  property var barWindow: null
  property var parentScreen: null
  property bool showLabel: false
  property bool groupedMemory: false
  property bool showMemoryLabel: false
  property bool cpuHovered: false
  property bool memoryHovered: false
  property bool gpuExpanded: false
  property bool gpuTooltipHovered: false
  property string gpuTooltipText: ""
  property real gpuTooltipX: 0
  property real gpuTooltipY: 0

  function showGpuTooltip(item, text) {
    if (!root.barWindow)
      return
    root.gpuTooltipText = text
    const point = item.mapToItem(root.barWindow.contentItem, item.width / 2, item.height)
    const screenWidth = root.parentScreen ? root.parentScreen.width : root.barWindow.width
    const popupWidth = gpuTooltipPopup.implicitWidth
    root.gpuTooltipX = Math.max(16, Math.min(screenWidth - popupWidth - 16, point.x - popupWidth / 2))
    root.gpuTooltipY = Math.round(point.y + Theme.spaceXS)
    gpuTooltipDelay.restart()
  }

  function hideGpuTooltip() {
    root.gpuTooltipHovered = false
    gpuTooltipDelay.stop()
    gpuTooltipPopup.visible = false
  }

  content: Component {
    Item {
      implicitWidth: contentRow.implicitWidth
      implicitHeight: root.widgetThickness

      Row {
        id: contentRow
        height: parent.implicitHeight
        spacing: 8
        anchors.centerIn: parent

        Item {
          id: cpuSection
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: (root.showLabel ? cpuExpanded.implicitWidth : cpuCompact.implicitWidth)
            + Theme.spaceXS * 2
          implicitHeight: (root.showLabel ? cpuExpanded.implicitHeight : cpuCompact.implicitHeight)
            + Theme.hoverVerticalInset * 2
          width: implicitWidth
          height: Math.min(parent.height, implicitHeight)

          Row {
            id: cpuCompact
            visible: !root.showLabel
            spacing: 4
            anchors.centerIn: parent

            DmsIcon {
              name: "speed"
              size: root.iconSize()
              color: root.usageColor()
              anchors.verticalCenter: parent.verticalCenter
            }

            Text {
              text: Math.round(SystemStatsService.cpuUsage) + "%"
              color: root.usageColor()
              font.family: Theme.fontFamily
              font.pixelSize: root.textSize()
              font.bold: true
            }
          }

          Column {
            id: cpuExpanded
            visible: root.showLabel
            spacing: 0
            anchors.centerIn: parent

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: "CPU"
              color: Theme.primary
              font.family: Theme.fontFamily
              font.pixelSize: root.textSize()
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: Math.round(SystemStatsService.cpuUsage) + "%"
              color: root.usageColor()
              font.family: Theme.fontFamily
              font.pixelSize: Math.round(root.textSize() * 0.7)
            }
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: root.cpuHovered = containsMouse
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton)
                root.openOverview("processor", cpuSection)
              else
                root.showLabel = !root.showLabel
            }
          }

          Rectangle {
            anchors.fill: parent
            radius: Theme.hoverRadius
            color: root.cpuHovered ? Theme.withAlpha(Theme.surfaceText, Theme.stateHoverOpacity) : "transparent"
            z: -1
          }

          Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(18, parent.width - 8)
            height: 2
            radius: 1
            color: Theme.withAlpha(Theme.outline, 0.28)

            Rectangle {
              width: parent.width * Math.max(0, Math.min(100, SystemStatsService.cpuUsage)) / 100
              height: parent.height
              radius: parent.radius
              color: root.usageColor()
              Behavior on width {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
              }
              Behavior on color {
                ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
              }
            }
          }
        }

        Rectangle {
          visible: root.groupedMemory
          width: 1
          height: Math.round(root.widgetThickness * 0.55)
          anchors.verticalCenter: parent.verticalCenter
          color: Theme.withAlpha(Theme.outline, 0.25)
        }

        Item {
          id: memorySection
          visible: root.groupedMemory
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: (root.showMemoryLabel ? memoryExpanded.implicitWidth : memoryCompact.implicitWidth)
            + Theme.spaceXS * 2
          implicitHeight: (root.showMemoryLabel ? memoryExpanded.implicitHeight : memoryCompact.implicitHeight)
            + Theme.hoverVerticalInset * 2
          width: implicitWidth
          height: Math.min(parent.height, implicitHeight)

          Row {
            id: memoryCompact
            visible: !root.showMemoryLabel
            spacing: 4
            anchors.centerIn: parent

            DmsIcon {
              name: "developer_board"
              size: root.iconSize()
              color: root.memoryColor()
              anchors.verticalCenter: parent.verticalCenter
            }

            Text {
              text: Math.round(SystemStatsService.memoryUsage) + "%"
              color: root.memoryColor()
              font.family: Theme.fontFamily
              font.pixelSize: root.textSize()
              font.bold: true
            }
          }

          Column {
            id: memoryExpanded
            visible: root.showMemoryLabel
            spacing: 0
            anchors.centerIn: parent

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: "MEM"
              color: Theme.primary
              font.family: Theme.fontFamily
              font.pixelSize: root.textSize()
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: SystemStatsService.memUsedText + "/" + SystemStatsService.memTotalText
              color: root.memoryColor()
              font.family: Theme.fontFamily
              font.pixelSize: Math.round(root.textSize() * 0.7)
            }
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: root.memoryHovered = containsMouse
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton)
                root.openOverview("memory", memorySection)
              else
                root.showMemoryLabel = !root.showMemoryLabel
            }
          }

          Rectangle {
            anchors.fill: parent
            radius: Theme.hoverRadius
            color: root.memoryHovered ? Theme.withAlpha(Theme.surfaceText, Theme.stateHoverOpacity) : "transparent"
            z: -1
          }

          Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(18, parent.width - 8)
            height: 2
            radius: 1
            color: Theme.withAlpha(Theme.outline, 0.28)

            Rectangle {
              width: parent.width * Math.max(0, Math.min(100, SystemStatsService.memoryUsage)) / 100
              height: parent.height
              radius: parent.radius
              color: root.memoryColor()
              Behavior on width {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
              }
              Behavior on color {
                ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
              }
            }
          }
        }

        Repeater {
          model: SystemStatsService.gpus

          delegate: Item {
            required property var modelData
            implicitWidth: gpuContent.implicitWidth + Theme.spaceXS * 2
            implicitHeight: gpuContent.implicitHeight + Theme.hoverVerticalInset * 2
            width: implicitWidth
            height: Math.min(contentRow.height, implicitHeight)
            anchors.verticalCenter: contentRow.verticalCenter

            Rectangle {
              width: 1
              height: Math.round(root.widgetThickness * 0.55)
              anchors.verticalCenter: parent.verticalCenter
              color: Theme.withAlpha(Theme.outline, 0.25)
            }

            Column {
              id: gpuContent
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.verticalCenter: parent.verticalCenter
              spacing: 0

              Row {
                id: gpuPrimaryRow
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 3
                height: Math.max(gpuIcon.size, gpuValue.implicitHeight)

                DmsIcon {
                  id: gpuIcon
                  name: "developer_board"
                  size: root.gpuExpanded ? root.iconSize() : Math.round(root.iconSize() * 0.85)
                  color: modelData.utilization >= 90 ? Theme.error : Theme.widgetIconColor
                  anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                  id: gpuValue
                  anchors.verticalCenter: parent.verticalCenter
                  text: modelData.utilization >= 0
                    ? Math.round(modelData.utilization) + "%"
                    : "—"
                  color: modelData.utilization >= 90 ? Theme.error : Theme.widgetTextColor
                  font.family: Theme.fontFamily
                  font.pixelSize: root.gpuExpanded ? Math.round(root.textSize() * 0.8)
                    : root.textSize()
                  font.bold: true
                }
              }

              Text {
                id: gpuVramPercent
                visible: !root.gpuExpanded
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData.memoryPercent >= 0
                  ? "VRAM " + Math.round(modelData.memoryPercent) + "%"
                  : modelData.memoryType === "shared"
                    ? (modelData.memoryUsage >= 0
                      ? qsTr("SH %1M").arg(Math.round(modelData.memoryUsage))
                      : qsTr("SH —"))
                    : "VRAM —"
                color: Theme.widgetInactiveIconColor
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(9, Math.round(root.textSize() * 0.7))
              }

              Text {
                id: gpuVramDetails
                visible: root.gpuExpanded
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData.memoryUsage >= 0 && modelData.memoryTotal > 0
                  ? Math.round(modelData.memoryUsage) + "/" + Math.round(modelData.memoryTotal) + " MiB"
                  : modelData.memoryUsage >= 0
                    ? (modelData.memoryType === "shared"
                      ? qsTr("%1 MiB shared").arg(Math.round(modelData.memoryUsage))
                      : qsTr("%1 MiB VRAM").arg(Math.round(modelData.memoryUsage)))
                    : modelData.memoryType === "shared" ? qsTr("Shared —") : qsTr("VRAM —")
                color: Theme.widgetInactiveIconColor
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(9, Math.round(root.textSize() * 0.55))
              }
            }

            Rectangle {
              anchors.fill: parent
              radius: Theme.hoverRadius
              color: gpuMouse.containsMouse ? Theme.withAlpha(Theme.surfaceText, Theme.stateHoverOpacity) : "transparent"
              z: -1
            }

            MouseArea {
              id: gpuMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              onEntered: {
                root.gpuTooltipHovered = true
                const memoryText = modelData.memoryUsage >= 0 && modelData.memoryTotal > 0
                  ? qsTr("%1 / %2 MiB VRAM")
                    .arg(Math.round(modelData.memoryUsage))
                    .arg(Math.round(modelData.memoryTotal))
                  : modelData.memoryUsage >= 0
                    ? (modelData.memoryType === "shared"
                      ? qsTr("%1 MiB shared GPU memory").arg(Math.round(modelData.memoryUsage))
                      : qsTr("%1 MiB VRAM").arg(Math.round(modelData.memoryUsage)))
                    : modelData.memoryType === "shared"
                      ? qsTr("Shared GPU memory unavailable")
                      : qsTr("VRAM unavailable")
                root.showGpuTooltip(parent,
                  modelData.name + " · "
                    + (modelData.utilization >= 0
                      ? qsTr("%1% GPU").arg(modelData.utilization.toFixed(1))
                      : qsTr("GPU utilization unavailable"))
                    + " · " + memoryText)
              }
              onExited: root.hideGpuTooltip()
              onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton)
                  root.openOverview("gpu")
                else
                  root.gpuExpanded = !root.gpuExpanded
              }
            }
          }
        }
      }
    }
  }


  Timer {
    id: gpuTooltipDelay
    interval: 450
    repeat: false
    onTriggered: {
      if (root.gpuTooltipHovered)
        gpuTooltipPopup.visible = true
    }
  }

  PopupWindow {
    id: gpuTooltipPopup
    anchor.window: root.barWindow
    anchor.rect.x: root.gpuTooltipX
    anchor.rect.y: root.gpuTooltipY
    visible: false
    color: "transparent"
    implicitWidth: gpuTooltipText.implicitWidth + Theme.spaceL * 2
    implicitHeight: gpuTooltipText.implicitHeight + Theme.spaceM * 2

    Rectangle {
      anchors.fill: parent
      radius: Theme.popupRadius
      color: Theme.popupSurfaceColor
      border.width: 1
      border.color: Theme.popupBorderColor

      Text {
        id: gpuTooltipText
        anchors.centerIn: parent
        text: root.gpuTooltipText
        color: Theme.widgetTextColor
        font.family: Theme.fontFamily
        font.pixelSize: root.textSize()
      }
    }
  }

  function openOverview(tab, sourceItem) {
    systemMonitor.openOverview(tab, sourceItem || root)
  }

  SystemMonitor {
    id: systemMonitor
    barWindow: root.barWindow
    parentScreen: root.parentScreen
  }

  function usageColor() {
    return SystemStatsService.cpuUsage > 80 ? Theme.error
      : (SystemStatsService.cpuUsage > 60 ? Theme.warning : Theme.widgetIconColor)
  }

  function memoryColor() {
    return SystemStatsService.memoryUsage > 90 ? Theme.error
      : (SystemStatsService.memoryUsage > 75 ? Theme.warning : Theme.widgetIconColor)
  }

  onClicked: {
    if (root.groupedMemory)
      root.openOverview("processes")
    else
      root.showLabel = !root.showLabel
  }
}
