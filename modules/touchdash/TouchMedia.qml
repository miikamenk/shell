pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services
import qs.utils
import qs.modules.dashboard.media

// Large media card in the style of the dashboard's media widget, with finger-sized controls.
// `horizontal` puts the cover beside the controls (for short landscape screens).
StyledRect {
    id: root

    property bool horizontal

    property real playerProgress: {
        const active = Players.active;
        return active?.length ? (active.position % active.length) / active.length : 0;
    }

    readonly property real arcCoverGap: Tokens.spacing.extraSmall
    readonly property bool lyricsVisible: TouchDashConfig.showLyrics && Lyrics.hasLyrics

    // Look up lyrics for the active track even while the lyric list is hidden,
    // so it can appear as soon as some are found
    readonly property var _lyricsTrack: {
        const p = Players.active;
        if (!TouchDashConfig.showLyrics)
            return null;
        if (p)
            Lyrics.setTrack(p.trackArtist, p.trackTitle, p.trackAlbum, p.length);
        else
            Lyrics.clearTrack();
        return p;
    }

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.extraLarge * 2
    implicitHeight: layout.implicitHeight + Tokens.padding.extraLarge * 2

    Behavior on playerProgress {
        Anim {
            type: Anim.StandardLarge
        }
    }

    Timer {
        running: Players.active?.isPlaying ?? false
        interval: GlobalConfig.dashboard.mediaUpdateInterval
        triggeredOnStart: true
        repeat: true
        onTriggered: Players.active?.positionChanged()
    }

    GridLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: root.horizontal ? parent.bottom : undefined
        anchors.margins: Tokens.padding.extraLarge
        columns: root.horizontal ? 3 : 1
        columnSpacing: Tokens.spacing.extraLarge
        rowSpacing: Tokens.spacing.medium

        Item {
            // Smaller cover when the lyrics column needs the room
            readonly property real hSize: Math.min(layout.height, root.lyricsVisible ? 240 : 320)

            Layout.alignment: Qt.AlignCenter
            Layout.fillWidth: !root.horizontal
            Layout.maximumWidth: 420
            Layout.preferredWidth: root.horizontal ? hSize : -1
            Layout.preferredHeight: root.horizontal ? hSize : width

            CircularProgress {
                id: prog

                anchors.centerIn: cover
                implicitSize: cover.width + root.arcCoverGap + thickness * 2

                fgColour: Colours.palette.m3primary
                strokeWidth: Tokens.sizes.dashboard.mediaProgressThickness * 1.5
                startAngle: -90 - sweepAngle / 2
                sweepAngle: Tokens.sizes.dashboard.mediaProgressSweep
                value: root.playerProgress

                wavy: true
                waveFrequency: 10
                waveDuration: 2000
                wavePaused: !Players.active?.isPlaying
            }

            CoverArt {
                id: cover

                anchors.fill: parent
                anchors.margins: root.arcCoverGap + prog.thickness
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1 // take only the leftover width; don't grow with long titles
            Layout.minimumWidth: root.horizontal ? 360 : 0
            Layout.alignment: Qt.AlignVCenter
            spacing: Tokens.spacing.medium

            // Media source: tap to switch to the next player
            StyledRect {
                id: sourceChip

                readonly property int count: Players.list.length
                readonly property int index: Players.list.indexOf(Players.active)

                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: parent.width
                visible: TouchDashConfig.showSourcePicker
                implicitWidth: chipRow.implicitWidth + Tokens.padding.large * 2
                implicitHeight: Math.max(48, chipRow.implicitHeight + Tokens.padding.small * 2)
                radius: Tokens.rounding.full
                color: count > 1 ? Colours.palette.m3secondaryContainer : Colours.layer(Colours.palette.m3surfaceContainer, 2)

                StateLayer {
                    radius: sourceChip.radius
                    disabled: sourceChip.count < 2
                    color: Colours.palette.m3onSecondaryContainer
                    onClicked: {
                        const list = Players.list;
                        Players.manualActive = list[(sourceChip.index + 1) % list.length];
                    }
                }

                RowLayout {
                    id: chipRow

                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, sourceChip.width - Tokens.padding.large * 2)
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        text: sourceChip.count ? "music_note" : "music_off"
                        color: Colours.palette.m3onSecondaryContainer
                        fontStyle: Tokens.font.icon.medium
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Players.active ? Players.getIdentity(Players.active) : Tr.trCtx("No players", "no media players active")
                        color: Colours.palette.m3onSecondaryContainer
                        font: Tokens.font.title.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        visible: sourceChip.count > 1
                        text: `${sourceChip.index + 1}/${sourceChip.count}`
                        color: Colours.palette.m3onSecondaryContainer
                        font: Tokens.font.body.small
                    }

                    MaterialIcon {
                        visible: sourceChip.count > 1
                        text: "swap_horiz"
                        color: Colours.palette.m3onSecondaryContainer
                        fontStyle: Tokens.font.icon.medium
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                animate: true
                horizontalAlignment: Text.AlignHCenter
                text: (Players.active?.trackTitle ?? Tr.tr("No media")) || Tr.tr("Unknown title")
                color: Colours.palette.m3primary
                font: Tokens.font.title.large
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                Layout.topMargin: -Tokens.spacing.small
                animate: true
                horizontalAlignment: Text.AlignHCenter
                text: (Players.active?.trackArtist ?? Tr.tr("No media")) || Tr.tr("Unknown artist")
                color: Colours.palette.m3secondary
                font: Tokens.font.body.large
                elide: Text.ElideRight
            }

            // Seek bar (drag with a finger)
            StyledSlider {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                value: root.playerProgress
                enabled: (Players.active?.canSeek ?? false) && (Players.active?.length ?? 0) > 0
                wavy: true
                animateWave: Players.active?.isPlaying ?? false
                waveFrequency: 5
                waveDuration: 2000
                interactionOnMove: false
                onInteraction: value => {
                    const active = Players.active;
                    if (active?.canSeek && active?.positionSupported)
                        active.position = value * active.length;
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.large

                TouchButton {
                    type: IconButton.Tonal
                    icon: "skip_previous"
                    disabled: !Players.active?.canGoPrevious
                    onClicked: Players.active?.previous()
                }

                TouchButton {
                    Layout.preferredWidth: implicitHeight * 1.8
                    icon: Players.active?.isPlaying ? "pause" : "play_arrow"
                    checked: Players.active?.isPlaying ?? false
                    disabled: !Players.active?.canTogglePlaying
                    onClicked: Players.active?.togglePlaying()
                }

                TouchButton {
                    type: IconButton.Tonal
                    icon: "skip_next"
                    disabled: !Players.active?.canGoNext
                    onClicked: Players.active?.next()
                }
            }

            // Volume
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.medium

                TouchButton {
                    type: IconButton.Text
                    icon: Icons.getVolumeIcon(Audio.volume, Audio.muted)
                    onClicked: {
                        if (Audio.sink?.audio)
                            Audio.sink.audio.muted = !Audio.muted;
                    }
                }

                StyledSlider {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    value: Audio.volume
                    to: GlobalConfig.services.maxVolume
                    onMoved: Audio.setVolume(value)
                }

                StyledText {
                    text: Strings.percentOne(Audio.volume)
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.medium
                }
            }
        }

        // Lyrics, only when the current track has them (tap a line to seek)
        LyricList {
            Layout.fillWidth: true
            Layout.fillHeight: root.horizontal
            Layout.preferredWidth: 1
            Layout.minimumWidth: root.horizontal ? 240 : 0
            Layout.preferredHeight: root.horizontal ? -1 : 240
            visible: root.lyricsVisible
        }
    }
}
