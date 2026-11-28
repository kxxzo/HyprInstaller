pragma Singleton
import QtQuick

// Single source of truth for typography and palette. Components reference this
// instead of forwarding font/color properties through every parent.
QtObject {
    readonly property string fontFamily: "Maple Mono NF"
    readonly property int fontSize: 17
    readonly property int fontWeight: 700

    readonly property color bg: Colors.bg
    readonly property color bgs: Colors.bgs
    readonly property color fg: Colors.fg
    readonly property color dim: Colors.dim
    readonly property color surface: Colors.surface
    readonly property color accent: Colors.accent
}
