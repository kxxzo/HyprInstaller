import QtQuick
import QtQuick.Effects
import ".."

// Rounded album art / thumbnail. Shows a music-note placeholder until (or if no) image loads.
Item {
    id: root

    property string source: ""
    property real radius: 8
    property bool hiRes: false

    // fit: the parent sizes this item from `ratio` (width / height of the real image)
    // so nothing is cropped. Otherwise the image is cropped to fill the item.
    property bool fit: false
    readonly property real ratio: fit && art.status === Image.Ready && art.implicitHeight > 0
        ? art.implicitWidth / art.implicitHeight
        : 1

    Item {
        id: mask

        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.textureSize: Qt.size(Math.max(1, Math.ceil(width * 2)), Math.max(1, Math.ceil(height * 2)))

        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: "black"
        }
    }

    Item {
        anchors.fill: parent

        layer.enabled: true
        layer.textureSize: Qt.size(Math.max(1, Math.ceil(width * 2)), Math.max(1, Math.ceil(height * 2)))
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.surface
        }

        Text {
            anchors.centerIn: parent

            visible: art.status !== Image.Ready
            text: "\uf001"
            color: Theme.dim

            font {
                family: Theme.fontFamily
                pixelSize: Math.round(root.height * 0.42)
                weight: Theme.fontWeight
            }
        }

        Image {
            id: art

            anchors.fill: parent

            source: root.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            mipmap: true
            sourceSize: root.fit && root.hiRes
                ? Qt.size(0, 0)
                : Qt.size(
                    Math.max(1, root.width * 2),
                    Math.max(1, root.height * 2)
                )
        }
    }
}
