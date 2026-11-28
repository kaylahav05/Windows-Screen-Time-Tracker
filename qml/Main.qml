import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow{

	property int savedSessionCount: 0
    property int periodOffset: 0
    property double totalScreenTimeMs: 0
    property double dailyAverageMs: 0
    property string dailyAveragePeriodLabel: ""
    property var mostUsedApplications: []

    Component.onCompleted: {
        window.refreshScreenTime()
    }

	Connections {
		target: databaseManager

		function onSessionAdded() {
			savedSessionCount++
			console.log("Session saved to database!")
            window.refreshScreenTime()
		}
	}
    
    function formatDuration(milliseconds) {
        let totalMinutes = Math.floor(milliseconds / 60000)
        let hours = Math.floor(totalMinutes / 60)
        let minutes = totalMinutes % 60

        return hours + "h " + minutes.toString().padStart(2, "0") + "m"
    }

    function formatApplicationDuration(milliseconds) {
        let totalSeconds = Math.floor(milliseconds / 1000)

        if (totalSeconds < 60) {
            return totalSeconds + "s"
        }

        return window.formatDuration(milliseconds)
    }

    function refreshScreenTime() {
        let now = new Date()
        let start
        let end

        switch (timePeriodSelector.currentText) {
            case "Day":
                start = new Date(
                    now.getFullYear(),
                    now.getMonth(),
                    now.getDate() + periodOffset
                )

                end = new Date(start)
                end.setDate(end.getDate() + 1)
                break

            case "Week":
                let daysSinceMonday = (now.getDay() + 6) % 7

                start = new Date(
                    now.getFullYear(),
                    now.getMonth(),
                    now.getDate() - daysSinceMonday + periodOffset * 7
                )

                end = new Date(start)
                end.setDate(end.getDate() + 7)
                break

            case "Month":
                start = new Date(
                    now.getFullYear(),
                    now.getMonth() + periodOffset,
                    1
                )

                end = new Date(
                    start.getFullYear(),
                    start.getMonth() + 1,
                    1
                )
                break

            default:
                return
        }

        // Don't query beyond the current moment
        if (end > now)
            end = now

        window.totalScreenTimeMs = databaseManager.GetTotalScreenTime(start, end)
        window.refreshDailyAverage()
        window.mostUsedApplications = databaseManager.GetMostUsedApplications(start, end)
        console.log("Applications found:", window.mostUsedApplications.length)
    }
    
    function refreshDailyAverage() {
        let now = new Date()
        let selectedDate = new Date(
            now.getFullYear(),
            now.getMonth(),
            now.getDate()
        )

        let start
        let end
        let days

        if (timePeriodSelector.currentText === "Month") {
            // Find the selected month's first day
            start = new Date(
                now.getFullYear(),
                now.getMonth() + periodOffset,
                1
            )

            // First day of the following month
            end = new Date(
                start.getFullYear(),
                start.getMonth() + 1,
                1
            )

            days = new Date(
                start.getFullYear(),
                start.getMonth() + 1,
                0
            ).getDate()

            window.dailyAveragePeriodLabel =
                Qt.formatDate(start, "MMMM yyyy")

        } else {
            // Day mode: find the selected day
            if (timePeriodSelector.currentText === "Day") {
                selectedDate.setDate(
                    selectedDate.getDate() + periodOffset
                )
            }

            // Week mode: find the selected week
            if (timePeriodSelector.currentText === "Week") {
                selectedDate.setDate(
                    selectedDate.getDate() + periodOffset * 7
                )
            }

            // Find Monday of the selected week
            let daysSinceMonday =
                (selectedDate.getDay() + 6) % 7

            start = new Date(
                selectedDate.getFullYear(),
                selectedDate.getMonth(),
                selectedDate.getDate() - daysSinceMonday
            )

            end = new Date(start)
            end.setDate(end.getDate() + 7)

            days = 7

            let lastDay = new Date(end)
            lastDay.setDate(lastDay.getDate() - 1)

            window.dailyAveragePeriodLabel =
                Qt.formatDate(start, "MMM d") + " – " +
                Qt.formatDate(lastDay, "MMM d, yyyy")
        }

        // For the current period, only count elapsed days
        if (end > now) {
            end = now

            let today = new Date(
                now.getFullYear(),
                now.getMonth(),
                now.getDate()
            )

            // Count calendar days, including today
            let cursor = new Date(start)
            days = 0

            while (cursor <= today) {
                days++
                cursor.setDate(cursor.getDate() + 1)
            }
        }

        let totalMs = databaseManager.GetTotalScreenTime(start, end)

        window.dailyAverageMs = days > 0 ? totalMs / days : 0
    }

    function getPeriodLabel() {
        let now = new Date()
        let date = new Date(now.getFullYear(), now.getMonth(), now.getDate())

        switch (timePeriodSelector.currentText) {
            case "Day":
                date.setDate(date.getDate() + periodOffset)

                if (periodOffset === 0)
                    return "Today"

                if (periodOffset === -1)
                    return "Yesterday"

                return Qt.formatDate(date, "MMM d, yyyy")

            case "Week":
                let daysSinceMonday = (date.getDay() + 6) % 7
                date.setDate(date.getDate() - daysSinceMonday + periodOffset * 7)

                let endOfWeek = new Date(date)
                endOfWeek.setDate(endOfWeek.getDate() + 6)

                return Qt.formatDate(date, "MMM d") + " - " +
                       Qt.formatDate(endOfWeek, "MMM d")

            case "Month":
                date = new Date(date.getFullYear(), date.getMonth() + periodOffset, 1)
                return Qt.formatDate(date, "MMMM yyyy")
        }

        return ""
    }

    function getApplicationBarRatio(milliseconds) {
        if (window.mostUsedApplications.length === 0)
            return 0

        let maxDuration = window.mostUsedApplications[0].duration_ms

        if (maxDuration <= 0)
            return 0

        return milliseconds / maxDuration
    }


	id: window

	visible: true

	width: 1100
	height: 700
	minimumWidth:850
	minimumHeight:550

	title: "Windows Screen Time Tracker"
	color: "#351e45"
	property string currentPage: "Dashboard"

	property int currentPageIndex: {
		switch (currentPage) {
		case "Dashboard": return 0
		case "Applications": return 1
		case "Categories": return 2
		case "Settings": return 3
		default: return 0
		}
	}
	
	ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Top navigation header
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 75

            color: "#351e45"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 30
                anchors.rightMargin: 30

                spacing: 15

                Label {
                    text: "Windows Screen Time Tracker"
                    color: "white"
                    font.pixelSize: 22
                    font.bold: true
                }

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    id: settingsButton
                    font.pixelSize: 15

                    background: Rectangle{
                        color: settingsButton.hovered ? "#8669A0" : "#74588A"
                        radius: 6
                    }
                    contentItem:Text{
                        text: settingsButton.text
                        color: "white"
                        font: settingsButton.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter 
                    }

                    text: window.currentPage === "Dashboard"
                          ? "Settings"
                          : "Back to Dashboard"

                    onClicked: {
                        if (window.currentPage === "Dashboard") {
                            window.currentPage = "Settings"
                        } else {
                            window.currentPage = "Dashboard"
                        }
                    }
                }
            }
        }

        // Main content area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true

            color: "#452959"

            StackLayout {
                anchors.fill: parent

                currentIndex: window.currentPage === "Dashboard"
                              ? 0 : 1

                // Dashboard page
                Rectangle {
                    color: "#452959"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 30
                        spacing: 15

                        
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 15

                            Label {
                                text: "Overview"
                                color: "white"
                                font.pixelSize: 28
                                font.bold: true
                            }

                            Item {
                                Layout.fillWidth: true
                            }
                            RowLayout{
                                ComboBox {
                                    id: timePeriodSelector

                                    Layout.preferredWidth: 110
                                    Layout.preferredHeight: 40

                                    model: ["Day", "Week", "Month"]
                                    currentIndex: 0


                                    onActivated: {
                                        window.periodOffset = 0
                                        window.refreshScreenTime()
                                    }
                                    

                                    font.pixelSize: 15

                                    background: Rectangle {
                                        color: "#74588A"
                                        radius: 6
                                    }

                                    contentItem: Text {
                                        text: timePeriodSelector.displayText
                                        color: "white"
                                        font: timePeriodSelector.font

                                        verticalAlignment: Text.AlignVCenter
                                        leftPadding: 12
                                        rightPadding: 28
                                        elide: Text.ElideRight
                                    }

                                    indicator: Label {
                                        text: "▼"
                                        color: "white"
                                        font.pixelSize: 11

                                        anchors.right: parent.right
                                        anchors.rightMargin: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    popup: Popup {
                                        y: timePeriodSelector.height
                                        width: timePeriodSelector.width
                                        implicitHeight: contentItem.implicitHeight
                                        padding: 4

                                        background: Rectangle {
                                            color: "#74588A"
                                            radius: 6
                                        }

                                        contentItem: ListView {
                                            implicitHeight: contentHeight
                                            model: timePeriodSelector.popup.visible
                                                   ? timePeriodSelector.delegateModel
                                                   : null

                                            currentIndex: timePeriodSelector.highlightedIndex
                                            clip: true
                                        }
                                    }

                                    delegate: ItemDelegate {
                                        width: timePeriodSelector.width - 8
                                        height: 36

                                        contentItem: Text {
                                            text: modelData
                                            color: "white"
                                            font.pixelSize: 14
                                            verticalAlignment: Text.AlignVCenter
                                            leftPadding: 10
                                        }

                                        background: Rectangle {
                                            color: highlighted ? "#9475AB" : "transparent"
                                            radius: 4
                                        }
                                    }
                                }

                                
                                Button {
                                    id: previousPeriodButton
                                    text: "❮"
                                    
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 40
                                    onClicked: {
                                        window.periodOffset--
                                        window.refreshScreenTime()
                                    }
                                    background: Rectangle {
                                        color: previousPeriodButton.hovered ? "#8669A0" : "#74588A"
                                        radius: 6
                                    }

                                    contentItem: Text {
                                        text: previousPeriodButton.text
                                        color: "white"
                                        font.pixelSize: 18
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                
                                Label {
                                    text: window.getPeriodLabel()
                                    color: "white"
                                    font.pixelSize: 16

                                    Layout.preferredWidth: 160
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                // NEW: Next date button

                                Button {
                                    id: nextPeriodButton
                                    text: "❯"

                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 40

                                    enabled: window.periodOffset < 0

                                    onClicked: {
                                        window.periodOffset++
                                        window.refreshScreenTime()
                                    }

                                    background: Rectangle {
                                        color: !nextPeriodButton.enabled ? "#5A4668"
                                             : nextPeriodButton.hovered ? "#8669A0"
                                             : "#74588A"
                                        radius: 6
                                    }

                                    contentItem: Text {
                                        text: nextPeriodButton.text
                                        color: nextPeriodButton.enabled ? "white" : "#AFA0B8"
                                        font.pixelSize: 18
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                            }

                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 20
                            
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 120

                                color: "#634978"
                                radius: 10

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 20
                                    spacing: 8

                                    Label {
                                        text: "Total Screen Time"
                                        color: "#E7D7EE"
                                        font.pixelSize: 16
                                    }

                                    Label {
                                        text: window.formatDuration(window.totalScreenTimeMs)
                                        color: "white"
                                        font.pixelSize: 30
                                        font.bold: true
                                    }
                                }
                            }
                            Rectangle{
                                Layout.fillWidth: true
                                Layout.preferredHeight: 120

                                color: "#634978"
                                radius: 10

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 20
                                    spacing: 8
                                    Label {
                                        text: "Daily Average"
                                        color: "#E7D7EE"
                                        font.pixelSize: 16
                                        }

                                    Label {
                                        text: window.formatDuration(window.dailyAverageMs)
                                        color: "white"
                                        font.pixelSize: 30
                                        font.bold: true
                                    }
                                    Label {
                                        text: window.dailyAveragePeriodLabel
                                        color: "#D9C5E5"
                                        font.pixelSize: 12
                                    }
                                }
                            }

                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 20

                            // Left panel: Usage Over Time
                            Rectangle{
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumHeight: 250

                                color: "#634978"
                                radius: 10

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 20

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Label {
                                            text: "Usage Over Time"
                                            color: "white"
                                            font.pixelSize: 20
                                            font.bold: true
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        Label {
                                            anchors.centerIn: parent
                                            text: "Graph will go here"
                                            color: "#D9C5E5"
                                            font.pixelSize: 16
                                        }
                                    }
                                }
                                
                            }

                            // Right panel: Most Used Applications
                            Rectangle{
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumHeight: 250

                                color: "#634978"
                                radius: 10

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 20

                                    Label {
                                        text: "Most Used Applications"
                                        color: "white"
                                        font.pixelSize: 20
                                        font.bold: true
                                    }

                                    ScrollView {
                                        id: applicationsScrollView

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        clip: true

                                        ScrollBar.vertical: ScrollBar {
                                            policy: ScrollBar.AsNeeded
                                            width: 8

                                            anchors.right: parent.right
                                            anchors.top: parent.top

                                            contentItem: Rectangle {
                                                implicitWidth: 8
                                                radius: 4
                                                color: "#B99AD1"
                                            }

                                            background: Rectangle {
                                                implicitWidth: 8
                                                radius: 4
                                                color: "#452959"
                                            }
                                        }
                                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                                        ColumnLayout {
                                            width: applicationsScrollView.availableWidth - 15
                                            spacing: 10
                                        

                                            Repeater {
                                                model: window.mostUsedApplications

                                                delegate: ColumnLayout {
                                                    required property var modelData
                                                    Layout.fillWidth: true
                                                    spacing: 10

                                                    RowLayout{
                                                        Layout.fillWidth: true
                                                        spacing: 10
                                                        Label {
                                                            text: modelData.application_name
                                                            color: "white"
                                                            font.pixelSize: 14

                                                            Layout.fillWidth: true
                                                        }

                                                        Label {
                                                            text: window.formatApplicationDuration(modelData.duration_ms)
                                                            color: "#D9C5E5"
                                                            font.pixelSize: 14
                                                        }
                                                    }
                                                    Rectangle {
                                                        Layout.fillWidth: true
                                                        Layout.preferredHeight: 7

                                                        color: "#452959"
                                                        radius: 4

                                                        Rectangle {
                                                            width: parent.width *
                                                                    window.getApplicationBarRatio(modelData.duration_ms)

                                                            height: parent.height
                                                            radius: parent.radius
                                                            color: "#B99AD1"
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                       

                        Label {
                            text: "Sessions saved this run: "
                                  + window.savedSessionCount

                            color: "white"
                            font.pixelSize: 20
                            Layout.alignment: Qt.AlignRight
                        }
                    }
                }

                // Settings page (placeholder)
                Rectangle {
                    color: "#452959"

                    Label {
                        anchors.centerIn: parent
                        text: "Settings"
                        color: "white"
                        font.pixelSize: 28
                        font.bold: true
                    }
                }
            }
        }
    }
}