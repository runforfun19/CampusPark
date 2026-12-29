import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: header

    required property int zone
    required property int freeCount
    required property bool dark

    signal pick()

    Layout.fillWidth: true

    spacing: 10

    Rectangle {
        width: 28
        height: 25

        radius: 7

        color: header.zone === 0
               ? "#2563EB"
               : header.zone === 1
                 ? "#7C3AED"
                 : "#0891B2"

        Label {
            anchors.centerIn: parent

            text: ["A", "B", "C"][header.zone]

            color: "white"

            font.pixelSize: 14

            font.bold: true
        }
    }

    Label {
        Layout.fillWidth: true

        text: [
            "Cars preferred",
            "Shared parking",
            "Motorcycles preferred"
        ][header.zone]

        color: header.dark
               ? "#C1D4ED"
               : "#405570"

        font.bold: true

        font.pixelSize: 12

        font.letterSpacing: 0.5

        elide: Text.ElideRight
    }

    Rectangle {
        id: availability

        implicitWidth: availabilityText.implicitWidth + 22

        implicitHeight: 25

        radius: 12

        color: header.freeCount === 0
               ? "#30EF4444"
               : header.freeCount <= 2
                 ? "#30F59E0B"
                 : "#3010B981"

        scale: selectArea.containsMouse &&
               header.freeCount > 0 ? 1.05 : 1.0

        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: 300
            }
        }

        Label {
            id: availabilityText

            anchors.centerIn: parent

            text: header.freeCount === 0
                  ? "FULL"
                  : "Pick first  •  " +
                    header.freeCount +
                    "/8 free  →"

            font.bold: true

            font.pixelSize: 12

            color: header.freeCount === 0
                   ? "#EF4444"
                   : header.freeCount <= 2
                     ? (header.dark
                        ? "#FBBF24"
                        : "#92400E")
                     : (header.dark
                        ? "#5EEAD4"
                        : "#047857")
        }

        MouseArea {
            id: selectArea

            anchors.fill: parent

            hoverEnabled: true

            enabled: header.freeCount > 0

            cursorShape: Qt.PointingHandCursor

            onClicked: header.pick()
        }
    }
}