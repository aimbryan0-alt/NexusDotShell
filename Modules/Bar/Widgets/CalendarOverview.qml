import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services

PopupWindow {
    id: root

    property var barWindow: null
    property real anchorX: 0
    property real anchorY: 0
    property date today: new Date()
    property string timeWithMilliseconds: ""

    function updateMillisecondsTime() {
        const now = new Date()
        const h = now.getHours().toString().padStart(2, "0")
        const m = now.getMinutes().toString().padStart(2, "0")
        const s = now.getSeconds().toString().padStart(2, "0")
        const ms = now.getMilliseconds().toString().padStart(3, "0")
        root.timeWithMilliseconds = h + ":" + m + ":" + s + "." + ms
    }
    property int shownYear: today.getFullYear()
    property int shownMonth: today.getMonth()
    property date selectedDate: today
    property bool showMementoMori: false
    property bool editingLifeProgress: false
    property string lifeProgressError: ""
    property bool editingEvent: false
    property string eventTitle: ""
    property string pomodoroMode: "Work"
    property int pomodoroRemaining: SettingsData.pomodoroWorkMinutes * 60
    property bool pomodoroRunning: false
    property bool celebrationRunning: false
    property int celebrationElapsed: 0
    readonly property var calendarDays: makeCalendarDays()

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function makeCalendarDays() {
        const first = new Date(shownYear, shownMonth, 1);
        const localeFirstDay = Qt.locale().firstDayOfWeek;
        const weekStart = localeFirstDay === 7 ? 0 : localeFirstDay;
        const offset = (first.getDay() - weekStart + 7) % 7;
        const start = new Date(shownYear, shownMonth, 1 - offset);
        const days = [];
        for (let i = 0; i < 42; i++) {
            const day = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
            days.push({
                "date": day,
                "number": day.getDate(),
                "inMonth": day.getMonth() === shownMonth,
                "isToday": sameDay(day, today),
                "isSelected": sameDay(day, selectedDate),
                "hasEvent": SettingsData.calendarEvents.some(function(event) {
                    return event.date === dateKey(day);
                })
            });
        }
        return days;
    }

    function shiftMonth(amount) {
        const next = new Date(shownYear, shownMonth + amount, 1);
        shownYear = next.getFullYear();
        shownMonth = next.getMonth();
    }

    function dateKey(date) {
        return date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0") + "-" + String(date.getDate()).padStart(2, "0");
    }

    function eventsForSelectedDate() {
        return SettingsData.calendarEvents.filter(function(event) {
            return event.date === dateKey(selectedDate);
        });
    }

    function selectedDateLabel() {
        const day = selectedDate.getDay() === 0 ? 7 : selectedDate.getDay();
        return Qt.locale().dayName(day, Locale.LongFormat) + ", "
            + selectedDate.getDate() + " "
            + Qt.locale().monthName(selectedDate.getMonth(), Locale.LongFormat);
    }

    function upcomingEvents(limit) {
        return SettingsData.calendarEvents
            .filter(function(event) {
                return event.date >= dateKey(selectedDate);
            })
            .slice()
            .sort(function(a, b) {
                return a.date.localeCompare(b.date);
            })
            .slice(0, limit);
    }

    function formatEventDate(dateString) {
        const parts = dateString.split("-");
        return parts.length === 3 ? parts[2] + "/" + parts[1] : dateString;
    }

    function selectedDayForecast() {
        if (!WeatherService.weather.available)
            return null;
        const forecast = WeatherService.weather.forecast || [];
        const key = dateKey(selectedDate);
        for (let i = 0; i < forecast.length; i++) {
            if (forecast[i].date === key)
                return forecast[i];
        }
        return null;
    }

    function selectedDateIsToday() {
        return sameDay(selectedDate, today);
    }

    function addEvent() {
        const title = eventTitle.trim();
        if (!title)
            return ;

        const events = SettingsData.calendarEvents.slice();
        events.push({
            "id": String(Date.now()) + "-" + String(Math.floor(Math.random() * 1e+06)),
            "date": dateKey(selectedDate),
            "title": title
        });
        SettingsData.set("calendarEvents", events);
        eventTitle = "";
        editingEvent = false;
    }

    function removeEvent(eventId) {
        SettingsData.set("calendarEvents", SettingsData.calendarEvents.filter(function(event) {
            return event.id !== eventId;
        }));
    }

    function formatPomodoroTime() {
        return String(Math.floor(pomodoroRemaining / 60)).padStart(2, "0") + ":" + String(pomodoroRemaining % 60).padStart(2, "0");
    }

    function switchPomodoroMode() {
        pomodoroMode = pomodoroMode === "Work" ? "Break" : "Work";
        pomodoroRemaining = (pomodoroMode === "Work" ? SettingsData.pomodoroWorkMinutes : SettingsData.pomodoroBreakMinutes) * 60;
        celebrationElapsed = 0;
        celebrationRunning = true;
        celebrationTimer.restart();
        completionSound.running = true;
    }

    function setPomodoroDuration(mode, text) {
        const minutes = Number(text);
        if (!Number.isInteger(minutes) || minutes < 1 || minutes > 180) {
            if (mode === "Work")
                workMinutesInput.text = String(SettingsData.pomodoroWorkMinutes);
            else
                breakMinutesInput.text = String(SettingsData.pomodoroBreakMinutes);
            return ;
        }
        const key = mode === "Work" ? "pomodoroWorkMinutes" : "pomodoroBreakMinutes";
        SettingsData.set(key, minutes);
        if (!pomodoroRunning && pomodoroMode === mode)
            pomodoroRemaining = minutes * 60;

    }

    function toggle(ax, ay) {
        anchorX = ax;
        anchorY = ay;
        if (!visible) {
            const dateParts = ClockService.dateString.split("-");
            const now = dateParts.length === 3
                ? new Date(Number(dateParts[0]), Number(dateParts[1]) - 1, Number(dateParts[2]))
                : new Date();
            today = now;
            selectedDate = now;
            shownYear = now.getFullYear();
            shownMonth = now.getMonth();
        }
        visible = !visible;
    }

    function close() {
        visible = false;
    }

    function startEditingLifeProgress() {
        showMementoMori = true;
        editingLifeProgress = true;
        lifeProgressError = "";
        Qt.callLater(function() {
            birthYearInput.text = SettingsData.calendarBirthYear >= 0
                ? String(SettingsData.calendarBirthYear)
                : "";
            lifeExpectancyInput.text = String(SettingsData.calendarLifeExpectancy);
            birthYearInput.selectAll();
            birthYearInput.forceActiveFocus();
        });
    }

    function saveLifeProgress() {
        const birthYearText = birthYearInput.text.trim();
        const expectancyText = lifeExpectancyInput.text.trim();
        const numberPattern = /^(?:\d+(?:\.\d*)?|\.\d+)$/;
        const birthYear = numberPattern.test(birthYearText) ? Number(birthYearText) : NaN;
        const expectancy = numberPattern.test(expectancyText) ? Number(expectancyText) : NaN;
        if (!Number.isFinite(birthYear) || birthYear < 0) {
            lifeProgressError = qsTr("Enter a valid nonnegative birth year.");
            return;
        }
        if (!Number.isFinite(expectancy) || expectancy < 0) {
            lifeProgressError = qsTr("Enter a valid nonnegative life expectancy.");
            return;
        }
        if (!SettingsData.setMany({
            "calendarBirthYear": birthYear,
            "calendarLifeExpectancy": expectancy
        })) {
            lifeProgressError = qsTr("Settings are not ready yet. Try again.");
            return;
        }
        editingLifeProgress = false;
        lifeProgressError = "";
    }

    function clearLifeProgress() {
        if (SettingsData.calendarBirthYear < 0)
            return;
        SettingsData.set("calendarBirthYear", -1);
        editingLifeProgress = false;
        lifeProgressError = "";
    }

    function resetLifeProgress() {
        return SettingsData.setMany({
            "calendarBirthYear": -1,
            "calendarLifeExpectancy": 90
        });
    }

    function progressForYear() {
        const start = new Date(today.getFullYear(), 0, 1).getTime();
        const end = new Date(today.getFullYear() + 1, 0, 1).getTime();
        return Math.max(0, Math.min(1, (today.getTime() - start) / (end - start)));
    }

    function progressForLife() {
        const birthYear = SettingsData.calendarBirthYear;
        const expectancy = SettingsData.calendarLifeExpectancy;
        if (birthYear < 0 || expectancy < 0)
            return 0;
        const age = Math.max(0, today.getFullYear() - birthYear);
        if (expectancy === 0)
            return age > 0 ? Infinity : 0;
        return age / expectancy;
    }

    function lifeProgressLabel() {
        const percentage = progressForLife() * 100;
        if (!Number.isFinite(percentage))
            return "∞%";
        const displayedPercentage = percentage.toFixed(8)
            .replace(/(\.\d*?[1-9])0+$|\.0+$/, "$1");
        return displayedPercentage + "%";
    }

    implicitWidth: 1010
    implicitHeight: 650
    color: "transparent"
    anchor.window: barWindow
    anchor.rect.x: Math.max(8, Math.min((barWindow ? barWindow.width : Screen.width) - implicitWidth - 8, anchorX - implicitWidth / 2))
    anchor.rect.y: anchorY + Theme.spaceXS
    visible: false
    grabFocus: true
    surfaceFormat.opaque: false

    Timer {
        // Keep the HUD milliseconds responsive without waking the UI every 10 ms.
        interval: 100
        running: root.visible
        repeat: true
        onTriggered: root.updateMillisecondsTime()
        Component.onCompleted: root.updateMillisecondsTime()
    }

    Timer {
        interval: 30000
        running: root.visible
        repeat: true
        onTriggered: {
            root.today = new Date();
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.popupRadius
        color: Theme.popupSurfaceColor
        border.width: 1
        border.color: Theme.popupBorderColor
        focus: true
        Keys.priority: Keys.BeforeItem
        Keys.onEscapePressed: root.close()

        Row {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            Column {
                width: (parent.width - parent.spacing) * 0.5
                height: parent.height
                spacing: 14

                Row {
                    width: parent.width
                    height: 112
                    spacing: 12

                    Rectangle {
                        width: SettingsData.weatherEnabled ? (parent.width - parent.spacing) * 0.56 : parent.width
                        height: parent.height
                        radius: Theme.cornerRadius
                        color: Theme.withAlpha(Theme.primaryContainer, 0.78)

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Text {
                                text: root.timeWithMilliseconds
                                color: Theme.widgetTextColor
                                font.family: Theme.fontFamily
                                font.pixelSize: 48
                                font.weight: Font.Bold
                                fontSizeMode: Text.Fit
                                minimumPixelSize: 28
                                width: parent.parent.width - 32
                            }

                            Text {
                                text: Qt.locale().dayName(root.today.getDay() === 0 ? 7 : root.today.getDay(), Locale.LongFormat) + ", " + Qt.locale().monthName(root.today.getMonth(), Locale.LongFormat) + " " + root.today.getDate()
                                color: Theme.widgetTextColor
                                font.pixelSize: 13
                            }

                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.showMementoMori) {
                                    if (!root.resetLifeProgress()) {
                                        root.startEditingLifeProgress();
                                        root.lifeProgressError = qsTr("Settings are not ready yet. Try again.");
                                        return;
                                    }
                                    root.showMementoMori = false;
                                    root.editingLifeProgress = false;
                                    root.lifeProgressError = "";
                                    return;
                                }

                                root.showMementoMori = true;
                                root.editingLifeProgress = SettingsData.calendarBirthYear < 0;
                                root.lifeProgressError = "";
                                if (root.editingLifeProgress)
                                    root.startEditingLifeProgress();
                            }
                        }

                    }

                    Rectangle {
                        width: SettingsData.weatherEnabled ? (parent.width - parent.spacing) * 0.44 : 0
                        height: parent.height
                        radius: Theme.cornerRadius
                        color: Theme.withAlpha(Theme.secondaryContainer, 0.78)
                        visible: SettingsData.weatherEnabled

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            DmsIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: root.selectedDayForecast()
                                    ? WeatherService.weatherIcon(root.selectedDayForecast().wCode, true)
                                    : root.selectedDateIsToday()
                                        ? WeatherService.weatherIcon(WeatherService.weather.wCode, WeatherService.weather.isDay)
                                        : "cloud"
                                size: 34
                                color: Theme.primary
                            }

                            Column {
                                width: parent.width - 42
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3

                                Text {
                                    text: root.selectedDayForecast()
                                        ? WeatherService.formatTemp(Math.round(root.selectedDayForecast().tempMin)) + " / " + WeatherService.formatTemp(Math.round(root.selectedDayForecast().tempMax))
                                        : root.selectedDateIsToday() ? WeatherService.currentTempText() : "--"
                                    color: Theme.widgetTextColor
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.selectedDayForecast() ? 17 : 23
                                    font.weight: Font.Medium
                                }

                                Text {
                                    width: parent.width
                                    text: root.selectedDayForecast()
                                        ? WeatherService.weatherCondition(root.selectedDayForecast().wCode)
                                        : root.selectedDateIsToday() && WeatherService.weather.available
                                            ? WeatherService.weatherCondition(WeatherService.weather.wCode)
                                            : qsTr("Sem previsão para esta data")
                                    color: Theme.widgetTextColor
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: WeatherService.weather.city || ""
                                    color: Theme.widgetInactiveIconColor
                                    font.pixelSize: 10
                                    visible: text.length > 0
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: root.selectedDayForecast()
                                        ? qsTr("Chuva %1 · %2").arg(WeatherService.formatPercent(root.selectedDayForecast().precipitationProbability)).arg(WeatherService.formatRain(root.selectedDayForecast().precipitationMm))
                                        : root.selectedDateIsToday() && WeatherService.weather.available
                                            ? qsTr("Chuva %1 · %2").arg(WeatherService.formatPercent(WeatherService.weather.precipitationProbability)).arg(WeatherService.formatRain(WeatherService.weather.precipitationMm))
                                            : qsTr("Previsão indisponível para esta data")
                                    color: Theme.widgetInactiveIconColor
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }

                            }

                        }

                    }

                }

                Row {
                    width: parent.width
                    height: 32
                    spacing: 8

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 16
                        color: previousMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                        DmsIcon {
                            anchors.centerIn: parent
                            name: "chevron_left"
                            color: Theme.widgetInactiveIconColor
                            size: 19
                        }

                        MouseArea {
                            id: previousMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.shiftMonth(-1)
                        }

                    }

                    Text {
                        width: parent.width - 160
                        height: parent.height
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.locale().monthName(root.shownMonth, Locale.LongFormat) + " " + root.shownYear
                        color: Theme.widgetTextColor
                        font.pixelSize: 17
                        font.weight: Font.Medium
                    }

                    Rectangle {
                        width: 32
                        height: 32
                        radius: Theme.hoverRadius
                        color: wallpaperMouse.containsMouse
                            ? Theme.withAlpha(Theme.primary, 0.16)
                            : "transparent"

                        DmsIcon {
                            anchors.centerIn: parent
                            name: "wallpaper"
                            size: 17
                            color: Theme.widgetInactiveIconColor
                        }

                        MouseArea {
                            id: wallpaperMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                WallpaperService.openOverview(root.barWindow ? root.barWindow.screen : null)
                                root.visible = false
                            }
                        }
                    }

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 16
                        color: todayMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                        DmsIcon {
                            anchors.centerIn: parent
                            name: "today"
                            size: 17
                            color: Theme.widgetInactiveIconColor
                        }

                        MouseArea {
                            id: todayMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.today = new Date();
                                root.selectedDate = root.today;
                                root.shownYear = root.today.getFullYear();
                                root.shownMonth = root.today.getMonth();
                            }
                        }

                    }

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 16
                        color: nextMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                        DmsIcon {
                            anchors.centerIn: parent
                            name: "chevron_right"
                            color: Theme.widgetInactiveIconColor
                            size: 19
                        }

                        MouseArea {
                            id: nextMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.shiftMonth(1)
                        }

                    }

                }

                Grid {
                    width: parent.width
                    columns: 7
                    rowSpacing: 3
                    columnSpacing: 3

                    Repeater {
                        model: 7

                        Text {
                            required property int index

                            width: (parent.width - parent.columnSpacing * 6) / 7
                            height: 22
                            text: {
                                const firstDay = Qt.locale().firstDayOfWeek;
                                const start = firstDay === 7 ? 0 : firstDay;
                                return Qt.locale().dayName((start + index + 6) % 7 + 1, Locale.NarrowFormat);
                            }
                            color: Theme.widgetInactiveIconColor
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                    }

                    Repeater {
                        model: root.calendarDays

                        delegate: Rectangle {
                            required property var modelData

                            width: (parent.width - parent.columnSpacing * 6) / 7
                            height: 36
                            radius: Theme.cornerRadius
                            color: modelData.isSelected ? Theme.primary : modelData.inMonth ? Theme.withAlpha(Theme.surfaceContainerHigh, 0.58) : "transparent"
                            border.width: modelData.isToday && !modelData.isSelected ? 1 : 0
                            border.color: Theme.primary
                            opacity: modelData.inMonth ? 1 : 0.38

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: modelData.hasEvent ? -2 : 0
                                text: modelData.number
                                color: modelData.isSelected ? Theme.onPrimary : modelData.inMonth ? Theme.widgetTextColor : Theme.widgetInactiveIconColor
                                font.pixelSize: 13
                                font.weight: modelData.isToday || modelData.isSelected ? Font.DemiBold : Font.Normal
                            }

                            Rectangle {
                                width: 4
                                height: 4
                                radius: 2
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 3
                                color: modelData.isSelected ? Theme.onPrimary : Theme.primary
                                visible: modelData.hasEvent
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: function(mouse) {
                                    root.selectedDate = modelData.date;
                                    if (mouse.button === Qt.RightButton) {
                                        root.editingEvent = true;
                                        root.eventTitle = "";
                                    } else if (!modelData.inMonth) {
                                        root.shownMonth = modelData.date.getMonth();
                                        root.shownYear = modelData.date.getFullYear();
                                    }
                                }
                            }

                        }

                    }

                }

                Column {
                    width: parent.width
                    spacing: 9

                    Row {
                        width: parent.width
                        spacing: 9
                        visible: !root.editingLifeProgress

                        TapHandler {
                            enabled: !root.editingLifeProgress
                            onDoubleTapped: root.startEditingLifeProgress()
                        }

                        Text {
                            width: 88
                            height: 28
                            text: root.today.getFullYear()
                            color: Theme.widgetInactiveIconColor
                            font.pixelSize: 11
                            verticalAlignment: Text.AlignVCenter
                        }

                        Rectangle {
                            width: parent.width - 150
                            height: 28
                            color: "transparent"
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 10
                                radius: 3
                                color: Theme.surfaceContainerHighest
                                clip: true

                                Rectangle {
                                    width: parent.width * root.progressForYear()
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theme.primary
                                }

                                Repeater {
                                    model: 15
                                    delegate: Rectangle {
                                        required property int index
                                        x: parent.width * (index + 1) / 16
                                        width: 1
                                        height: parent.height
                                        color: Theme.withAlpha(
                                            Theme.widgetBaseBackgroundColor, 0.78
                                        )
                                    }
                                }
                            }
                        }

                        Text {
                            width: 44
                            height: 28
                            text: Math.round(root.progressForYear() * 100) + "%"
                            color: Theme.widgetInactiveIconColor
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                        }

                    }

                    Row {
                        width: parent.width
                        spacing: 9
                        visible: root.showMementoMori
                            && SettingsData.calendarBirthYear >= 0
                            && !root.editingLifeProgress

                        TapHandler {
                            onDoubleTapped: root.clearLifeProgress()
                        }

                        Text {
                            width: 88
                            height: 28
                            text: qsTr("LIFE")
                            color: Theme.widgetInactiveIconColor
                            font.pixelSize: 11
                            verticalAlignment: Text.AlignVCenter
                        }

                        Rectangle {
                            width: parent.width - 206
                            height: 28
                            color: "transparent"
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 10
                                radius: 3
                                color: Theme.surfaceContainerHighest
                                clip: true

                                Rectangle {
                                    width: parent.width * Math.min(1, root.progressForLife())
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theme.tertiary
                                }

                                Repeater {
                                    model: 15
                                    delegate: Rectangle {
                                        required property int index
                                        x: parent.width * (index + 1) / 16
                                        width: 1
                                        height: parent.height
                                        color: Theme.withAlpha(
                                            Theme.widgetBaseBackgroundColor, 0.78
                                        )
                                    }
                                }
                            }
                        }

                        Text {
                            width: 100
                            height: 28
                            text: root.lifeProgressLabel()
                            color: Theme.widgetInactiveIconColor
                            font.pixelSize: 11
                            fontSizeMode: Text.Fit
                            minimumPixelSize: 8
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8
                        visible: root.showMementoMori && root.editingLifeProgress

                        Text {
                            text: qsTr("BORN")
                            width: 48
                            height: 34
                            color: Theme.widgetInactiveIconColor
                            font.pixelSize: 11
                            verticalAlignment: Text.AlignVCenter
                        }

                        TextField {
                            id: birthYearInput
                            width: 92
                            height: 34
                            placeholderText: qsTr("Year")
                            text: SettingsData.calendarBirthYear >= 0
                                ? String(SettingsData.calendarBirthYear) : ""
                            color: Theme.widgetTextColor
                            placeholderTextColor: Theme.widgetInactiveIconColor
                            leftPadding: 8
                            rightPadding: 8
                            font.pixelSize: 12
                            inputMethodHints: Qt.ImhFormattedNumbersOnly
                            validator: DoubleValidator {
                                bottom: 0
                                top: Number.MAX_VALUE
                                decimals: 1000
                                notation: DoubleValidator.StandardNotation
                                locale: "C"
                            }
                            onAccepted: lifeExpectancyInput.forceActiveFocus()
                            Keys.onEscapePressed: root.close()

                            background: Rectangle {
                                radius: Theme.cornerRadius
                                color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.92)
                                border.width: birthYearInput.activeFocus ? 1 : 0
                                border.color: Theme.primary
                            }
                        }

                        Text {
                            text: qsTr("LIVE TO")
                            height: 34
                            color: Theme.widgetInactiveIconColor
                            font.pixelSize: 11
                            verticalAlignment: Text.AlignVCenter
                        }

                        TextField {
                            id: lifeExpectancyInput
                            width: 80
                            height: 34
                            placeholderText: "90"
                            text: String(SettingsData.calendarLifeExpectancy)
                            color: Theme.widgetTextColor
                            placeholderTextColor: Theme.widgetInactiveIconColor
                            leftPadding: 8
                            rightPadding: 8
                            font.pixelSize: 12
                            inputMethodHints: Qt.ImhFormattedNumbersOnly
                            validator: DoubleValidator {
                                bottom: 0
                                top: Number.MAX_VALUE
                                decimals: 1000
                                notation: DoubleValidator.StandardNotation
                                locale: "C"
                            }
                            onAccepted: root.saveLifeProgress()
                            Keys.onEscapePressed: root.close()

                            background: Rectangle {
                                radius: Theme.cornerRadius
                                color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.92)
                                border.width: lifeExpectancyInput.activeFocus ? 1 : 0
                                border.color: Theme.primary
                            }
                        }

                        Rectangle {
                            width: 56
                            height: 34
                            radius: Theme.cornerRadius
                            color: Theme.primary

                            Text {
                                anchors.centerIn: parent
                                text: qsTr("Save")
                                color: Theme.onPrimary
                                font.pixelSize: 12
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.saveLifeProgress()
                            }
                        }
                    }

                    Text {
                        text: root.lifeProgressError
                        color: Theme.error
                        font.pixelSize: 11
                        visible: root.showMementoMori
                            && root.editingLifeProgress
                            && text.length > 0
                    }

                }

            }

            Rectangle {
                width: (parent.width - parent.spacing) * 0.5
                height: parent.height
                radius: Theme.cornerRadius
                color: Theme.withAlpha(Theme.widgetBaseBackgroundColor, 0.72)
                border.width: 1
                border.color: Theme.withAlpha(Theme.outline, 0.2)

                Column {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 12

                    Row {
                        width: parent.width
                        height: 28
                        spacing: 8

                        DmsIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "event"
                            size: 19
                            color: Theme.primary
                        }

                        Text {
                            width: parent.width - 112
                            height: parent.height
                            text: qsTr("Agenda")
                            color: Theme.widgetTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            width: 32
                            height: 28
                            radius: Theme.hoverRadius
                            color: addEventMouse.containsMouse ? Theme.withAlpha(Theme.primary, 0.18) : "transparent"

                            DmsIcon {
                                anchors.centerIn: parent
                                name: "add"
                                size: 19
                                color: Theme.primary
                            }

                            MouseArea {
                                id: addEventMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    root.eventTitle = "";
                                    root.editingEvent = !root.editingEvent;
                                }
                            }

                        }

                        Rectangle {
                            width: 32
                            height: 28
                            radius: Theme.hoverRadius
                            color: closeCalendarMouse.containsMouse
                                ? Theme.withAlpha(Theme.error, Theme.stateHoverOpacity)
                                : "transparent"

                            DmsIcon {
                                anchors.centerIn: parent
                                name: "close"
                                size: Theme.iconSizeSmall
                                color: closeCalendarMouse.containsMouse
                                    ? Theme.error : Theme.widgetInactiveIconColor
                            }

                            MouseArea {
                                id: closeCalendarMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.close()
                            }
                        }

                    }

                    Text {
                        width: parent.width
                        height: 18
                        text: root.selectedDateLabel()
                            + (root.eventsForSelectedDate().length > 0
                                ? "  ·  " + root.eventsForSelectedDate().length + " " + qsTr("event(s)")
                                : "  ·  " + qsTr("Agenda livre"))
                        color: Theme.widgetInactiveIconColor
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Item {
                        width: parent.width
                        height: parent.height - 180

                        Flickable {
                            id: eventFlickable

                            anchors.fill: parent
                            contentHeight: eventColumn.implicitHeight
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            Column {
                                id: eventColumn

                                width: parent.width
                                height: root.eventsForSelectedDate().length === 0 && !root.editingEvent ? eventFlickable.height : implicitHeight
                                spacing: 8

                                Row {
                                    width: parent.width
                                    spacing: 8
                                    visible: root.editingEvent

                                    TextField {
                                        width: parent.width - 84
                                        height: 38
                                        placeholderText: qsTr("Novo evento para ") + root.dateKey(root.selectedDate)
                                        text: root.eventTitle
                                        color: Theme.widgetTextColor
                                        placeholderTextColor: Theme.widgetInactiveIconColor
                                        leftPadding: 10
                                        font.pixelSize: 13
                                        onTextChanged: root.eventTitle = text
                                        onAccepted: root.addEvent()

                                        background: Rectangle {
                                            radius: Theme.cornerRadius
                                            color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.92)
                                            border.width: parent.activeFocus ? 1 : 0
                                            border.color: Theme.primary
                                        }

                                    }

                                    Rectangle {
                                        width: 76
                                        height: 38
                                        radius: Theme.cornerRadius
                                        color: Theme.primary

                                        Text {
                                            anchors.centerIn: parent
                                            text: qsTr("Adicionar")
                                            color: Theme.onPrimary
                                            font.pixelSize: 13
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: root.addEvent()
                                        }

                                    }

                                }

                                Repeater {
                                    model: root.eventsForSelectedDate()

                                    delegate: Rectangle {
                                        required property var modelData

                                        width: eventColumn.width
                                        height: 48
                                        radius: Theme.cornerRadius
                                        color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.72)
                                        border.width: 1
                                        border.color: Theme.withAlpha(Theme.outline, 0.12)

                                        Rectangle {
                                            width: 3
                                            height: parent.height - 14
                                            anchors.left: parent.left
                                            anchors.leftMargin: 1
                                            anchors.verticalCenter: parent.verticalCenter
                                            radius: 2
                                            color: Theme.primary
                                        }

                                        Row {
                                            anchors.fill: parent
                                            anchors.leftMargin: 14
                                            anchors.rightMargin: 8
                                            spacing: 8

                                            DmsIcon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                name: "radio_button_checked"
                                                size: 12
                                                color: Theme.primary
                                            }

                                            Text {
                                                width: parent.width - 58
                                                height: parent.height
                                                text: modelData.title
                                                color: Theme.widgetTextColor
                                                elide: Text.ElideRight
                                                verticalAlignment: Text.AlignVCenter
                                            }

                                            Rectangle {
                                                width: 32
                                                height: 32
                                                anchors.verticalCenter: parent.verticalCenter
                                                radius: 16
                                                color: deleteMouse.containsMouse ? Theme.withAlpha(Theme.error, 0.2) : "transparent"

                                                DmsIcon {
                                                    anchors.centerIn: parent
                                                    name: "delete_outline"
                                                    color: Theme.error
                                                    size: 18
                                                }

                                                MouseArea {
                                                    id: deleteMouse

                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    onClicked: root.removeEvent(modelData.id)
                                                }

                                            }

                                        }

                                    }

                                }

                                Item {
                                    width: parent.width
                                    height: parent.height
                                    visible: root.eventsForSelectedDate().length === 0 && !root.editingEvent

                                    Item {
                                        anchors.fill: parent

                                        Column {
                                            width: parent.width - 20
                                            anchors.centerIn: parent
                                            spacing: 7

                                            DmsIcon {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                name: "emoji_events"
                                                size: root.upcomingEvents(2).length > 0 ? 30 : 48
                                                color: Theme.withAlpha(Theme.primary, 0.85)
                                            }

                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: qsTr("Tudo em dia")
                                                color: Theme.widgetTextColor
                                                font.pixelSize: 16
                                            }

                                            Text {
                                                width: parent.width
                                                text: qsTr("Nenhum evento para este dia")
                                                color: Theme.widgetInactiveIconColor
                                                font.pixelSize: 12
                                                horizontalAlignment: Text.AlignHCenter
                                            }

                                            Text {
                                                width: parent.width
                                                visible: root.upcomingEvents(2).length > 0
                                                text: qsTr("PRÓXIMOS EVENTOS")
                                                color: Theme.primary
                                                font.pixelSize: 10
                                                font.weight: Font.DemiBold
                                                topPadding: 3
                                            }

                                            Repeater {
                                                model: root.upcomingEvents(2)

                                                delegate: Rectangle {
                                                    required property var modelData
                                                    width: parent.width
                                                    height: 30
                                                    radius: Theme.cornerRadius
                                                    color: upcomingEventMouse.containsMouse
                                                        ? Theme.withAlpha(Theme.primary, 0.14)
                                                        : Theme.withAlpha(Theme.surfaceContainerHigh, 0.72)

                                                    Row {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 9
                                                        anchors.rightMargin: 8
                                                        spacing: 8

                                                        Text {
                                                            width: 38
                                                            height: parent.height
                                                            text: root.formatEventDate(modelData.date)
                                                            color: Theme.primary
                                                            font.pixelSize: 10
                                                            font.weight: Font.DemiBold
                                                            verticalAlignment: Text.AlignVCenter
                                                        }

                                                        Text {
                                                            width: parent.width - 46
                                                            height: parent.height
                                                            text: modelData.title
                                                            color: Theme.widgetTextColor
                                                            font.pixelSize: 11
                                                            elide: Text.ElideRight
                                                            verticalAlignment: Text.AlignVCenter
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: upcomingEventMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            const parts = modelData.date.split("-");
                                                            if (parts.length === 3) {
                                                                root.selectedDate = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
                                                                root.shownYear = root.selectedDate.getFullYear();
                                                                root.shownMonth = root.selectedDate.getMonth();
                                                                root.editingEvent = false;
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                    }

                                }

                            }

                        }

                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.withAlpha(Theme.outline, 0.25)
                    }

                    Row {
                        width: parent.width
                        height: 76
                        spacing: 12

                        Column {
                            width: 78
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Text {
                                text: qsTr("Pomodoro")
                                color: Theme.widgetTextColor
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }

                            Text {
                                text: root.pomodoroMode.toUpperCase()
                                    + (root.pomodoroRunning ? " // ACTIVE" : " // READY")
                                color: root.pomodoroRunning
                                    ? Theme.primary : Theme.widgetInactiveIconColor
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                            }

                        }

                        Column {
                            id: pomodoroHudTimer
                            width: 72
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5

                            readonly property real progress: {
                                const duration = (
                                    root.pomodoroMode === "Work"
                                    ? SettingsData.pomodoroWorkMinutes
                                    : SettingsData.pomodoroBreakMinutes
                                ) * 60;
                                return duration > 0
                                    ? Math.max(0, Math.min(1, root.pomodoroRemaining / duration))
                                    : 0;
                            }

                            Text {
                                width: parent.width
                                height: 31
                                text: root.formatPomodoroTime()
                                color: root.pomodoroMode === "Work"
                                    ? Theme.primary : Theme.tertiary
                                font.family: Theme.fontFamily
                                font.pixelSize: 25
                                font.weight: Font.DemiBold
                                verticalAlignment: Text.AlignVCenter
                            }

                            Rectangle {
                                width: parent.width
                                height: 5
                                radius: 2
                                color: Theme.surfaceContainerHighest
                                clip: true

                                Rectangle {
                                    width: parent.width * pomodoroHudTimer.progress
                                    height: parent.height
                                    radius: parent.radius
                                    color: root.pomodoroMode === "Work"
                                        ? Theme.primary : Theme.tertiary
                                }

                                Repeater {
                                    model: 11
                                    delegate: Rectangle {
                                        required property int index
                                        x: parent.width * (index + 1) / 12
                                        width: 1
                                        height: parent.height
                                        color: Theme.withAlpha(
                                            Theme.widgetBaseBackgroundColor, 0.78
                                        )
                                    }
                                }
                            }
                        }

                        Column {
                            width: 58
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                text: qsTr("Work (min)")
                                color: Theme.widgetInactiveIconColor
                                font.pixelSize: 10
                            }

                            TextField {
                                id: workMinutesInput

                                width: 58
                                height: 32
                                text: String(SettingsData.pomodoroWorkMinutes)
                                color: Theme.widgetTextColor
                                horizontalAlignment: TextInput.AlignHCenter
                                font.pixelSize: 12
                                selectByMouse: true
                                onEditingFinished: root.setPomodoroDuration("Work", text)

                                validator: IntValidator {
                                    bottom: 1
                                    top: 180
                                }

                                background: Rectangle {
                                    radius: Theme.cornerRadius
                                    color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.9)
                                    border.width: workMinutesInput.activeFocus ? 1 : 0
                                    border.color: Theme.primary
                                }

                            }

                        }

                        Column {
                            width: 58
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                text: qsTr("Break (min)")
                                color: Theme.widgetInactiveIconColor
                                font.pixelSize: 10
                            }

                            TextField {
                                id: breakMinutesInput

                                width: 58
                                height: 32
                                text: String(SettingsData.pomodoroBreakMinutes)
                                color: Theme.widgetTextColor
                                horizontalAlignment: TextInput.AlignHCenter
                                font.pixelSize: 12
                                selectByMouse: true
                                onEditingFinished: root.setPomodoroDuration("Break", text)

                                validator: IntValidator {
                                    bottom: 1
                                    top: 180
                                }

                                background: Rectangle {
                                    radius: Theme.cornerRadius
                                    color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.9)
                                    border.width: breakMinutesInput.activeFocus ? 1 : 0
                                    border.color: Theme.primary
                                }

                            }

                        }

                        Rectangle {
                            width: 70
                            height: 36
                            anchors.verticalCenter: parent.verticalCenter
                            radius: Theme.cornerRadius
                            color: Theme.primary

                            Row {
                                anchors.centerIn: parent
                                spacing: 3

                                DmsIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: root.pomodoroRunning ? "pause" : "play_arrow"
                                    color: Theme.onPrimary
                                    size: 17
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.pomodoroRunning ? qsTr("Pause") : qsTr("Start")
                                    color: Theme.onPrimary
                                    font.pixelSize: 12
                                }

                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.pomodoroRunning = !root.pomodoroRunning
                            }

                        }

                        Rectangle {
                            width: 36
                            height: 36
                            anchors.verticalCenter: parent.verticalCenter
                            radius: Theme.cornerRadius
                            color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.8)

                            DmsIcon {
                                anchors.centerIn: parent
                                name: "restart_alt"
                                color: Theme.widgetTextColor
                                size: 18
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.pomodoroRunning = false;
                                    root.pomodoroMode = "Work";
                                    root.pomodoroRemaining = SettingsData.pomodoroWorkMinutes * 60;
                                    root.celebrationRunning = false;
                                }
                            }

                        }

                    }

                }

            }

        }

        Canvas {
            id: confettiCanvas

            anchors.fill: parent
            z: 10
            visible: root.celebrationRunning
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                const colors = [Theme.primary, Theme.tertiary, Theme.secondary, Theme.error];
                for (let i = 0; i < 54; i++) {
                    const seed = i * 0.618034;
                    const xStart = width * (0.12 + (seed % 0.76));
                    const drift = Math.sin(seed * 21 + root.celebrationElapsed / 260) * 24;
                    const seconds = root.celebrationElapsed / 1000;
                    const x = xStart + drift;
                    const y = -24 + seconds * (75 + (i % 7) * 16) + seconds * seconds * 28;
                    if (y < height + 12) {
                        ctx.save();
                        ctx.translate(x, y);
                        ctx.rotate(seconds * (i % 2 === 0 ? 3 : -3) + seed * 5);
                        ctx.fillStyle = colors[i % colors.length];
                        ctx.globalAlpha = Math.max(0, 1 - root.celebrationElapsed / 4500);
                        ctx.fillRect(-4, -7, 8, 14);
                        ctx.restore();
                    }
                }
            }
        }

        Timer {
            id: celebrationTimer

            interval: 32
            repeat: true
            running: root.celebrationRunning
            onTriggered: {
                root.celebrationElapsed += interval;
                confettiCanvas.requestPaint();
                if (root.celebrationElapsed >= 4500)
                    root.celebrationRunning = false;

            }
        }

        Process {
            id: completionSound

            command: ["canberra-gtk-play", "-i", "complete"]
            onExited: function(status, exitStatus) {
                if (status !== 0)
                    console.warn("Pomodoro completion sound failed with status " + exitStatus);

            }
        }

        Timer {
            interval: 1000
            repeat: true
            running: root.pomodoroRunning
            onTriggered: {
                if (root.pomodoroRemaining > 1) {
                    root.pomodoroRemaining--;
                } else {
                    root.pomodoroRemaining = 0;
                    root.pomodoroRunning = false;
                    root.switchPomodoroMode();
                }
            }
        }

    }

}
