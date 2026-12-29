import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: lane

    required property int zone

    property bool animate: true

    Layout.fillWidth: true

    implicitHeight: 24

    radius: 6

    color: "#263B55"

    border.color: "#405570"

    border.width: 1

    clip: true

    RowLayout {
        anchors.fill: parent

        anchors.leftMargin: 10
        anchors.rightMargin: 10

        spacing: 12

        Repeater {
            model: 6

            RowLayout {
                required property int index

                Layout.fillWidth: true

                spacing: 6

                Rectangle {
                    Layout.fillWidth: true

                    implicitHeight: 2

                    radius: 1

                    color: "#7890AC"

                    opacity: 0.65
                }

                Label {
                    id: arrow

                    text: lane.zone === 1 ? "←" : "→"

                    color: "#E2E8F0"

                    font.pixelSize: 17

                    font.bold: true

                    SequentialAnimation on opacity {
                        running: lane.visible && lane.animate

                        loops: Animation.Infinite

                        NumberAnimation {
                            from: 0.35
                            to: 1.0

                            duration: 850

                            easing.type: Easing.InOutSine
                        }

                        NumberAnimation {
                            from: 1.0
                            to: 0.35

                            duration: 850

                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }
    }
}