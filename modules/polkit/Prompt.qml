pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Polkit
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.effects
import qs.services

Item {
    id: root

    required property AuthFlow flow
    required property bool showCard

    readonly property var identities: flow?.identities ?? []
    readonly property bool busy: !!flow && !flow.isResponseRequired && !flow.isCompleted

    function submit(): void {
        if (!flow?.isResponseRequired)
            return;
        flow.submit(field.text);
        field.text = "";
    }

    function cancel(): void {
        flow?.cancelAuthenticationRequest();
    }

    function cycleIdentity(): void {
        if (identities.length < 2)
            return;
        const i = identities.indexOf(flow.selectedIdentity);
        flow.selectedIdentity = identities[(i + 1) % identities.length];
    }

    focus: true
    Keys.onEscapePressed: cancel()

    StyledRect {
        anchors.fill: parent
        color: Colours.palette.m3scrim
        opacity: 0
        Component.onCompleted: opacity = 0.5

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    // Swallow clicks outside the card
    MouseArea {
        anchors.fill: parent
    }

    StyledRect {
        id: card

        anchors.centerIn: parent
        visible: root.showCard

        implicitWidth: Math.min(parent.width - Tokens.padding.extraLargeIncreased * 2, Tokens.sizes.launcher.itemWidth * 0.75)
        implicitHeight: layout.implicitHeight + Tokens.padding.large * 3

        radius: Tokens.rounding.extraLarge
        color: Colours.palette.m3surfaceContainerHigh

        scale: 0.9
        opacity: 0
        transform: Translate {
            id: shakeOffset
        }

        Component.onCompleted: {
            scale = 1;
            opacity = 1;
        }

        Elevation {
            anchors.fill: parent
            radius: parent.radius
            z: -1
            level: 3
        }

        ColumnLayout {
            id: layout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Tokens.padding.large * 1.5
            spacing: Tokens.spacing.medium

            StyledRect {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Tokens.font.icon.extraLarge.pointSize * 2.4
                implicitHeight: implicitWidth
                radius: Tokens.rounding.full
                color: Colours.palette.m3secondaryContainer

                Loader {
                    anchors.centerIn: parent
                    sourceComponent: root.flow?.iconName ? appIcon : genericIcon
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Authentication required")
                font: Tokens.font.title.small
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.flow?.message ?? ""
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.small
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            }

            // Who is authenticating, clickable when there's more than one admin identity
            StyledRect {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: identityRow.implicitWidth + Tokens.padding.large * 2
                implicitHeight: identityRow.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.full
                color: Colours.tPalette.m3surfaceContainerHighest

                StateLayer {
                    disabled: root.identities.length < 2
                    onClicked: root.cycleIdentity()
                }

                RowLayout {
                    id: identityRow

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        text: "person"
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        text: root.flow?.selectedIdentity?.displayName ?? Tr.tr("Unknown user")
                        font: Tokens.font.label.large
                    }

                    MaterialIcon {
                        visible: root.identities.length > 1
                        text: "swap_horiz"
                        fontStyle: Tokens.font.icon.small
                    }
                }
            }

            StyledTextField {
                id: field

                Layout.fillWidth: true
                Layout.topMargin: Tokens.spacing.small

                focus: true
                enabled: root.flow?.isResponseRequired ?? false
                placeholderText: root.flow?.inputPrompt.replace(/:\s*$/, "") || Tr.tr("Password")
                leadingIcon: "key"
                echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                isError: root.flow?.supplementaryIsError ?? false
                errorText: root.flow?.supplementaryMessage ?? ""
                supportingText: root.flow?.supplementaryIsError ? "" : (root.flow?.supplementaryMessage ?? "")

                onAccepted: root.submit()
                onEnabledChanged: {
                    if (enabled)
                        forceActiveFocus();
                }
                Component.onCompleted: forceActiveFocus()
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: Tokens.spacing.small
                spacing: Tokens.spacing.small

                LoadingIndicator {
                    visible: root.busy
                    implicitSize: Tokens.font.icon.large.pointSize * 1.5
                }

                TextButton {
                    isRound: true
                    horizontalPadding: Tokens.padding.extraLarge
                    type: TextButton.Tonal
                    text: Tr.trCtx("Cancel", "button")
                    onClicked: root.cancel()
                }

                TextButton {
                    isRound: true
                    horizontalPadding: Tokens.padding.extraLarge
                    disabled: !field.enabled || !field.text
                    text: Tr.trCtx("Authenticate", "button")
                    onClicked: root.submit()
                }
            }
        }

        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        SequentialAnimation {
            id: shake

            Anim {
                target: shakeOffset
                property: "x"
                to: -12
                duration: Tokens.anim.durations.small / 3
            }
            Anim {
                target: shakeOffset
                property: "x"
                to: 10
                duration: Tokens.anim.durations.small / 3
            }
            Anim {
                target: shakeOffset
                property: "x"
                to: -6
                duration: Tokens.anim.durations.small / 3
            }
            Anim {
                target: shakeOffset
                property: "x"
                to: 0
                duration: Tokens.anim.durations.small / 3
            }
        }
    }

    Connections {
        function onAuthenticationFailed(): void {
            shake.restart();
        }

        target: root.flow
    }

    Component {
        id: appIcon

        ColouredIcon {
            implicitSize: Tokens.font.icon.extraLarge.pointSize * 1.4
            source: Quickshell.iconPath(root.flow?.iconName ?? "", "dialog-password")
            colour: Colours.palette.m3onSecondaryContainer
            layer.enabled: (root.flow?.iconName ?? "").endsWith("symbolic")
        }
    }

    Component {
        id: genericIcon

        MaterialIcon {
            text: "admin_panel_settings"
            color: Colours.palette.m3onSecondaryContainer
            fontStyle: Tokens.font.icon.extraLarge
        }
    }
}
