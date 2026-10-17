import QtQuick
import QtQuick.Controls

ApplicationWindow{
	width: 800
	height: 500
	visible: true
	title: "Windows Screen Time Tracker"

	Column {
		anchors.centerIn: parent
		spacing: 20
	
		Text {
			text: "Window Screen Time Tracker"
			font.pixelSize: 28
			font.bold: true
		}
		Button {
			text: "Qt Quick is working!"
		}
	}
}