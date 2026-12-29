import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: meter

    required property int freeCount
    required property bool animate

    Layout.preferredWidth: 78

    implicitHeight: 7

    radius: 4

    color: "#71839A"

    clip: true

    Rectangle {
        id: progress

        height: parent.height

        radius: 4

        width: parent.width *
               Math.max(0, Math.min(24, meter.freeCount)) / 24

        color: meter.freeCount === 0
               ? "#EF4444"
               : meter.freeCount <= 3
                 ? "#F59E0B"
                 : meter.freeCount <= 8
                   ? "#38BDF8"
                   : "#27D6AC"

        Behavior on width {
            enabled: meter.animate

            NumberAnimation {
                duration: 450
                easing.type: Easing.OutCubic
            }
        }

        Behavior on color {
            enabled: meter.animate

            ColorAnimation {
                duration: 350
            }
        }
    }
}