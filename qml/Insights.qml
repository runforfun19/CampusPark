import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: sheet

    required property var records
    required property var updates

    required property string bay

    required property bool animate

    required property color surface
    required property color ink
    required property color accent

    signal inspect(string ticket)

    anchors.centerIn: parent

    width: 640
    height: 580

    padding: 24

    modal: true
    focus: true

    property int hour: -1

    property var arrivals: {
        const result = Array(24).fill(0)

        records.forEach(function(record) {
            if (record.start >= 0 &&
                record.start < 24) {
                result[record.start]++
            }
        })

        return result
    }

    property int peak:
        Math.max(1, ...arrivals)

    property int slot:
        Number(bay.slice(1)) || 1

    background: Rectangle {
        radius: 22

        color: sheet.surface

        border.width: 1

        border.color: "#408499B7"
    }

    enter: Transition {
        enabled: sheet.animate

        ParallelAnimation {
            NumberAnimation {
                property: "opacity"

                from: 0
                to: 1

                duration: 200
            }

            NumberAnimation {
                property: "scale"

                from: 0.92
                to: 1

                duration: 280

                easing.type: Easing.OutBack
            }
        }
    }

    exit: Transition {
        enabled: sheet.animate

        NumberAnimation {
            property: "opacity"

            from: 1
            to: 0

            duration: 150
        }
    }

    onOpened: hour = -1

    ColumnLayout {
        anchors.fill: parent

        spacing: 10

        RowLayout {
            Layout.fillWidth: true

            Label {
                text: "Shift Overview"

                font.bold: true

                font.pixelSize: 24

                color: sheet.ink

                Layout.fillWidth: true
            }

            Button {
                text: "Close"

                onClicked: sheet.close()
            }
        }

        Rectangle {
            Layout.fillWidth: true

            implicitHeight: 45

            radius: 12

            color: "#202563EB"

            Label {
                anchors.centerIn: parent

                text: sheet.bay.length > 0
                      ? "Bay " + sheet.bay +
                        "    •    Zone " +
                        sheet.bay[0] +
                        "    →    Row " +
                        (sheet.slot > 4 ? 2 : 1) +
                        "    →    Column " +
                        ((sheet.slot - 1) % 4 + 1)
                      : "Select a parking space"

                color: sheet.ink

                font.bold: true

                font.pixelSize: 14
            }
        }

        Label {
            text: "Hourly arrivals • All dates"

            color: sheet.ink

            font.bold: true
        }

        RowLayout {
            Layout.fillWidth: true

            spacing: 3

            Repeater {
                model: 24

                ColumnLayout {
                    id: bar

                    required property int index

                    Layout.fillWidth: true

                    Layout.preferredWidth: 20

                    Rectangle {
                        Layout.fillWidth: true

                        implicitHeight: 75

                        radius: 4

                        color: "#22778DA8"

                        Rectangle {
                            anchors.bottom: parent.bottom

                            width: parent.width

                            radius: 4

                            height: parent.height *
                                    sheet.arrivals[bar.index] /
                                    sheet.peak

                            color: sheet.hour === bar.index
                                   ? "#F59E0B"
                                   : barMouse.containsMouse
                                     ? "#38BDF8"
                                     : sheet.accent

                            Behavior on height {
                                enabled: sheet.animate

                                NumberAnimation {
                                    duration: 400

                                    easing.type:
                                        Easing.OutCubic
                                }
                            }

                            Behavior on color {
                                enabled: sheet.animate

                                ColorAnimation {
                                    duration: 200
                                }
                            }
                        }

                        MouseArea {
                            id: barMouse

                            anchors.fill: parent

                            hoverEnabled: true

                            cursorShape:
                                Qt.PointingHandCursor

                            onClicked: {
                                sheet.hour =
                                    sheet.hour === bar.index
                                    ? -1
                                    : bar.index
                            }
                        }

                        ToolTip.visible:
                            barMouse.containsMouse

                        ToolTip.text:
                            bar.index + ":00 — " +
                            sheet.arrivals[bar.index] +
                            " arrivals"
                    }

                    Label {
                        text: bar.index

                        font.pixelSize: 11

                        color: sheet.ink

                        Layout.alignment:
                            Qt.AlignHCenter
                    }
                }
            }
        }

        Label {
            color: sheet.ink

            text: sheet.hour < 0
                  ? "Select an hour to inspect tickets"
                  : sheet.hour + ":00  •  " +
                    sheet.arrivals[sheet.hour] +
                    " arrivals"
        }

        ListView {
            id: ticketList

            Layout.fillWidth: true

            Layout.preferredHeight: 105

            clip: true

            model: sheet.records.filter(
                function(record) {
                    return sheet.hour < 0
                           ? record.active
                           : record.start === sheet.hour
                }
            )

            ScrollBar.vertical: ScrollBar {}

            delegate: ItemDelegate {
                required property var modelData

                width: ListView.view.width

                height: 35

                contentItem: Label {
                    color: sheet.ink

                    textFormat: Text.PlainText

                    elide: Text.ElideRight

                    text: modelData.id +
                          "    /    " +
                          modelData.space +
                          "    /    " +
                          modelData.plate +
                          "    /    " +
                          (modelData.active
                           ? "Active"
                           : "RM " +
                             modelData.fee.toFixed(2))
                }

                onClicked: {
                    sheet.close()

                    sheet.inspect(modelData.id)
                }
            }

            Label {
                anchors.centerIn: parent

                visible: ticketList.count === 0

                text: "No matching tickets"

                color: sheet.ink

                opacity: 0.65
            }
        }

        Label {
            text: "Recent Notifications"

            font.bold: true

            color: sheet.ink
        }

        ListView {
            id: notificationList

            Layout.fillWidth: true

            Layout.fillHeight: true

            clip: true

            model: sheet.updates

            ScrollBar.vertical: ScrollBar {}

            delegate: Label {
                required property string modelData

                width: ListView.view.width

                height: 26

                textFormat: Text.PlainText

                text: modelData

                color: sheet.ink

                elide: Text.ElideRight
            }

            Label {
                anchors.centerIn: parent

                visible: notificationList.count === 0

                text: "No recent notifications"

                color: sheet.ink

                opacity: 0.65
            }
        }
    }
}