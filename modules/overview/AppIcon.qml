import QtQuick
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.utils

IconImage {
    required property HyprlandToplevel toplevel
    property real size: 32

    implicitSize: size
    asynchronous: true
    source: Icons.getAppIcon(toplevel?.lastIpcObject.class ?? "", "application-x-executable")
}
