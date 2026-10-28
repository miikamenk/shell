import QtQuick
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    default property alias content: inner.data

    implicitHeight: 380

    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.m3surfaceContainer

    Item {
        id: inner

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
    }
}
