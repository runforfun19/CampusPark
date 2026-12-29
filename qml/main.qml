import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

BaseWindow {
    id: app
    title: "CampusPark"
    minimumHeight: 760

    property bool ocean: false
    property var updates: []
    readonly property color accent: ocean ? "#0EAE99" : "#427AFB"

    color: ocean ? (dark ? "#07252C" : "#E2F5F2")
                 : (dark ? "#081527" : "#EFF3F9")
    surface: dark ? (ocean ? "#11343C" : "#172B47") : "white"

    Behavior on color {
        enabled: app.motion
        ColorAnimation { duration: 350 }
    }

    Behavior on surface {
        enabled: app.motion
        ColorAnimation { duration: 350 }
    }

    Connections {
        target: app

        function onNoticeChanged() {
            if (!app.signedIn || !app.notice.length)
                return

            const time = Qt.formatTime(new Date(), "hh:mm:ss")
            app.updates = [time + "   " + app.notice]
                .concat(app.updates).slice(0, 30)
        }

        function onSignedInChanged() {
            if (!app.signedIn) {
                overview.close()
                app.updates = []
            }
        }
    }

    Insights {
        id: overview
        records: app.dataSet.records
        updates: app.updates
        bay: app.bay
        animate: app.motion
        surface: app.surface
        ink: app.ink
        accent: app.accent

        onInspect: function(ticketId) {
            app.navigate(0)
            app.openTicket(ticketId)
        }
    }

    header: Rectangle {
        visible: app.signedIn
        implicitHeight: visible ? 52 : 0
        color: app.ocean ? "#073B42" : "#102344"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 14

            Label {
                text: "CampusPark"
                color: "white"
                font.pixelSize: 19
                font.bold: true
            }

            Label {
                text: app.dataSet.available + " / 24 free"
                color: app.dataSet.available <= 3 ? "#FFC56A" : "#69E6CF"
                font.bold: true
            }

            Label {
                Layout.fillWidth: true
                text: app.notice
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: "#D5E5F8"
            }

            Button {
                text: "Shift overview"
                onClicked: overview.open()
            }

            Button {
                text: app.ocean ? "Switch to Navy" : "Switch to Ocean"
                onClicked: app.ocean = !app.ocean
            }
        }
    }
}
