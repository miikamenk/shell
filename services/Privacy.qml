pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Which apps are capturing the mic, camera or screen, read from PipeWire's nodes.
Singleton {
    id: root

    readonly property list<PwNode> micStreams: Pipewire.nodes.values.filter(n => n.isStream && n.properties["media.class"] === "Stream/Input/Audio" && isApp(n))
    readonly property list<PwNode> cameraStreams: Pipewire.nodes.values.filter(n => n.isStream && n.properties["media.class"] === "Stream/Input/Video" && isApp(n))
    // xdg-desktop-portal-hyprland publishes a video source per active screencast
    readonly property list<PwNode> screenShares: Pipewire.nodes.values.filter(n => n.properties["media.class"] === "Video/Source" && (n.name ?? "").startsWith("xdph"))

    readonly property bool micInUse: micStreams.length > 0
    readonly property bool cameraInUse: cameraStreams.length > 0
    readonly property bool screenInUse: screenShares.length > 0
    readonly property bool anyInUse: micInUse || cameraInUse || screenInUse

    // Skip loopbacks, peak meters and anything recording a sink (like the shell's visualiser) rather than a mic
    function isApp(node: PwNode): bool {
        const props = node.properties;
        const binary = props["application.process.binary"] ?? "";
        return !!props["application.name"] && props["stream.monitor"] !== "true" && props["stream.capture.sink"] !== "true" && binary !== "quickshell" && binary !== "qs";
    }

    function appName(node: PwNode): string {
        return node.properties["application.name"] || node.description || node.name;
    }
}
