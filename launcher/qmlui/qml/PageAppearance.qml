import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

// Theme picker and live editor. Every change is written to the theme's JSON file.
Item {
    id: page
    property var params: ({})
    property bool customizeOpen: false
    readonly property string mono: Style.mono

    component Heading: Text {
        color: Style.text
        font.family: Style.ui
        font.pixelSize: Style.fontLead
        font.weight: Font.DemiBold
        Layout.topMargin: Style.px(8)
    }

    component Segmented: Row {
        id: seg
        property var options: []      // [{ value, label }]
        property string value
        signal picked(string value)
        spacing: 0
        Repeater {
            model: seg.options
            delegate: AbstractButton {
                id: segBtn
                readonly property bool on: modelData.value === seg.value
                implicitHeight: Style.px(36)
                implicitWidth: segText.implicitWidth + Style.px(28)
                hoverEnabled: true
                Accessible.name: modelData.label
                onClicked: seg.picked(modelData.value)
                background: Rectangle {
                    radius: Style.radius - 2
                    color: segBtn.on ? Style.accent : segBtn.hovered ? Style.alpha(Style.text, 0.08) : "transparent"
                    border.width: segBtn.visualFocus ? 2 : 0
                    border.color: Style.text
                }
                contentItem: Text {
                    id: segText
                    text: modelData.label
                    color: segBtn.on ? Style.onAccent : Style.text
                    font.family: Style.ui
                    font.pixelSize: Style.fontBody
                    font.weight: segBtn.on ? Font.DemiBold : Font.Normal
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    component TokenSlider: RowLayout {
        id: ts
        property string label
        property real from: 0
        property real to: 1
        property real stepSize: 0.01
        property real value
        property string suffix: ""
        property int decimals: 2
        signal moved(real value)
        spacing: Style.px(14)
        Layout.fillWidth: true
        Txt { text: ts.label; Layout.preferredWidth: Style.px(150) }
        Slider {
            id: sl
            Layout.fillWidth: true
            from: ts.from; to: ts.to; stepSize: ts.stepSize
            value: ts.value
            onMoved: ts.moved(value)
            Connections {
                target: ts
                function onValueChanged() { if (!sl.pressed) sl.value = Qt.binding(() => ts.value) }
            }
            Accessible.name: ts.label
            background: Rectangle {
                x: sl.leftPadding; y: sl.topPadding + sl.availableHeight / 2 - height / 2
                width: sl.availableWidth; height: Style.px(4); radius: 2
                color: Style.line
                Rectangle { width: sl.visualPosition * parent.width; height: parent.height; radius: 2; color: Style.accent }
            }
            handle: Rectangle {
                x: sl.leftPadding + sl.visualPosition * (sl.availableWidth - width)
                y: sl.topPadding + sl.availableHeight / 2 - height / 2
                width: Style.px(18); height: width; radius: width / 2
                color: Style.text
                border.width: sl.visualFocus ? 3 : 0
                border.color: Style.accent
            }
        }
        Txt {
            text: ts.value.toFixed(ts.decimals) + ts.suffix
            muted: true
            Layout.preferredWidth: Style.px(56)
            horizontalAlignment: Text.AlignRight
        }
    }

    component ColorRow: RowLayout {
        id: cr
        property string key
        property string label
        spacing: Style.px(12)
        Layout.fillWidth: true
        Rectangle {
            width: Style.px(28); height: width; radius: Style.px(6)
            color: Theme.colors[cr.key] || "transparent"
            border.width: 1; border.color: Style.alpha(Style.text, 0.2)
        }
        Txt { text: cr.label; Layout.fillWidth: true }
        Field {
            id: hex
            Layout.preferredWidth: Style.px(120)
            text: Theme.colors[cr.key] || ""
            font.family: Style.mono
            validator: RegularExpressionValidator { regularExpression: /#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?/ }
            onEditingFinished: if (acceptableInput) Theme.setToken("colors", cr.key, text)
            Connections {
                target: Theme
                function onChanged() { if (!hex.activeFocus) hex.text = Qt.binding(() => Theme.colors[cr.key] || "") }
            }
        }
    }

    RowLayout {
        anchors { fill: parent; margins: Style.px(32) }
        spacing: Style.px(40)

        // Theme list
        ColumnLayout {
            Layout.preferredWidth: Style.px(300)
            Layout.fillHeight: true
            spacing: Style.px(14)
            Text {
                text: qsTr("Appearance")
                color: Style.text
                font.family: Style.display
                font.pixelSize: Style.px(34)
                font.weight: Font.DemiBold
            }
            ListView {
                id: themeList
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: Style.px(210)
                clip: true
                spacing: Style.px(8)
                model: Theme.themes
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: themeList.contentHeight > themeList.height ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded }
                delegate: AbstractButton {
                    id: themeCard
                    width: themeList.width
                    height: Style.px(64)
                    hoverEnabled: true
                    readonly property bool active: modelData.id === Theme.themeId
                    Accessible.name: modelData.name
                    onClicked: { page.forceActiveFocus(); Theme.apply(modelData.id) }
                    background: Rectangle {
                        radius: Style.radius
                        color: themeCard.hovered ? Style.alpha(Style.surfaceHi, 0.9) : Style.alpha(Style.surface, 0.9)
                        border.width: themeCard.active ? 2 : 1
                        border.color: themeCard.active ? Style.accent : Style.alpha(Style.text, 0.07)
                    }
                    contentItem: RowLayout {
                        anchors { fill: parent; leftMargin: Style.px(12); rightMargin: Style.px(12) }
                        spacing: Style.px(12)
                        // a tiny preview of the theme: its background with an accent block on it
                        Rectangle {
                            width: Style.px(44); height: Style.px(40); radius: Style.px(6)
                            color: modelData.bg
                            border.width: 1; border.color: Style.alpha(Style.text, 0.15)
                            Rectangle { x: Style.px(6); y: Style.px(22); width: Style.px(14); height: Style.px(12); radius: 2; color: modelData.accent }
                            Rectangle { x: Style.px(22); y: Style.px(22); width: Style.px(14); height: Style.px(12); radius: 2; color: modelData.surface }
                            Rectangle { x: Style.px(6); y: Style.px(7); width: Style.px(26); height: Style.px(4); radius: 2; color: modelData.text }
                        }
                        ColumnLayout {
                            spacing: 2
                            Layout.fillWidth: true
                            Txt { text: modelData.name; font.weight: Font.Medium; Layout.fillWidth: true }
                            Txt {
                                text: modelData.builtin ? qsTr("Built-in") : (modelData.author ? qsTr("By %1").arg(modelData.author) : qsTr("Yours"))
                                muted: true
                                font.pixelSize: Style.fontSmall
                            }
                        }
                        Icon { visible: themeCard.active; name: "check"; color: Style.accent; size: Style.px(18) }
                    }
                }
            }
            // What a theme is allowed to change when you switch to it
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Style.panelBorder }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: keepCol.implicitHeight + Style.px(20)
                radius: Style.radius
                color: Style.panel(0)
                border.width: 1
                border.color: Style.panelBorder
                ColumnLayout {
                    id: keepCol
                    anchors { fill: parent; margins: Style.px(10) }
                    spacing: Style.px(2)
                    Txt { text: qsTr("When switching themes"); font.weight: Font.DemiBold }
                    SettingsSwitch {
                        Layout.fillWidth: true
                        label: qsTr("Keep my layout and sizes")
                        description: qsTr("Themes only change colors.")
                        checked: Theme.keepLayout
                        onToggled: (on) => Theme.keepLayout = on
                    }
                    SettingsSwitch {
                        Layout.fillWidth: true
                        label: qsTr("Keep my background")
                        checked: Theme.keepBackground
                        onToggled: (on) => Theme.keepBackground = on
                    }
                }
            }
            PrimaryButton {
                Layout.fillWidth: true
                implicitHeight: Style.px(42)
                iconName: "globe"
                text: qsTr("Find more themes")
                onClicked: Router.open("gallery")
            }
            QuietButton {
                Layout.fillWidth: true
                iconName: "folder"
                text: qsTr("Open themes folder")
                onClicked: Theme.openThemesFolder()
            }
        }

        // Editor
        ScrollView {
            id: editorScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: Math.min(editorScroll.availableWidth, Style.px(640))
                spacing: Style.px(14)

                Rectangle {
                    Layout.fillWidth: true
                    visible: Theme.lastError.length > 0
                    implicitHeight: errText.implicitHeight + Style.px(20)
                    radius: Style.radius
                    color: Style.alpha(Style.danger, 0.15)
                    border.width: 1; border.color: Style.danger
                    Txt {
                        id: errText
                        anchors { fill: parent; margins: Style.px(10) }
                        text: qsTr("Your theme couldn't be loaded, so the default is shown. %1").arg(Theme.lastError)
                        wrapMode: Text.WordWrap
                    }
                }

                Heading { text: qsTr("Accent") }
                Flow {
                    Layout.fillWidth: true
                    spacing: Style.px(8)
                    Repeater {
                        // [accent, readable text on it]
                        model: [["#F5A524", "#1F1606"], ["#E5484D", "#FFFFFF"], ["#FF8DC7", "#2A0E1C"], ["#B48CF2", "#170D2B"],
                                ["#4C8DFF", "#FFFFFF"], ["#3DD6C6", "#06211E"], ["#7BD448", "#11200A"], ["#ECEEF2", "#1E2128"]]
                        delegate: AbstractButton {
                            id: sw
                            width: Style.px(36); height: width
                            hoverEnabled: true
                            Accessible.name: modelData[0]
                            onClicked: { Theme.setToken("colors", "accent", modelData[0]); Theme.setToken("colors", "onAccent", modelData[1]) }
                            background: Rectangle {
                                radius: width / 2
                                color: modelData[0]
                                border.width: Qt.colorEqual(Style.accent, modelData[0]) || sw.visualFocus ? 3 : 0
                                border.color: Style.text
                            }
                        }
                    }
                }

                SettingsSwitch {
                    Layout.fillWidth: true
                    label: qsTr("Take the accent from the background")
                    description: qsTr("The main color of the current picture becomes the accent. Changes with each instance.")
                    checked: Theme.accentFromBackground
                    onToggled: (on) => Theme.accentFromBackground = on
                }

                AppearanceBackground { Layout.fillWidth: true }

                Heading { text: qsTr("Sounds") }
                SettingsToggle {
                    label: qsTr("Play sounds on clicks and launches")
                    checked: Gallery.soundsOn
                    onToggled: (on) => { Gallery.soundsOn = on; if (on) Sounds.play("toggle") }
                }
                TokenSlider {
                    enabled: Gallery.soundsOn
                    opacity: enabled ? 1 : 0.5
                    label: qsTr("Volume")
                    from: 5; to: 100; stepSize: 5; decimals: 0; suffix: "%"
                    value: Math.round(Gallery.soundVolume * 100)
                    onMoved: (v) => { Gallery.soundVolume = v / 100; Sounds.play("click") }
                }

                // Advanced theme tokens tucked away for beginners
                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: Style.px(8)
                    implicitHeight: advHead.implicitHeight + (page.customizeOpen ? advBody.implicitHeight + Style.px(14) : 0) + Style.px(24)
                    radius: Style.radius
                    color: Style.panel(0)
                    border.width: 1
                    border.color: Style.panelBorder

                    ColumnLayout {
                        anchors { fill: parent; margins: Style.px(14) }
                        spacing: Style.px(12)

                        AbstractButton {
                            id: advHead
                            Layout.fillWidth: true
                            implicitHeight: advHeadRow.implicitHeight
                            hoverEnabled: true
                            focusPolicy: Qt.StrongFocus
                            Accessible.name: qsTr("Customize theme (Advanced)")
                            onClicked: page.customizeOpen = !page.customizeOpen
                            contentItem: RowLayout {
                                id: advHeadRow
                                spacing: Style.px(10)
                                Icon {
                                    name: "chevron-right"; size: Style.px(14); color: Style.textMuted
                                    rotation: page.customizeOpen ? 90 : 0
                                    Behavior on rotation { NumberAnimation { duration: Style.dur(120) } }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Txt { text: qsTr("Customize theme (Advanced)"); font.weight: Font.DemiBold }
                                    Txt {
                                        muted: true; font.pixelSize: Style.fontSmall; wrapMode: Text.WordWrap; Layout.fillWidth: true
                                        text: qsTr("Fine-tune layout, panel style, corner radius, fonts, animations, and theme colors.")
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            id: advBody
                            visible: page.customizeOpen
                            Layout.fillWidth: true
                            spacing: Style.px(12)

                            Heading { text: qsTr("Theme name"); Layout.topMargin: Style.px(4) }
                            Field {
                                id: nameField
                                Layout.fillWidth: true
                                text: Theme.name
                                onEditingFinished: {
                                    if (text !== Theme.name) Theme.rename(text)
                                    text = Qt.binding(() => Theme.name)
                                }
                                Connections {
                                    target: Theme
                                    function onChanged() { if (!nameField.activeFocus) nameField.text = Qt.binding(() => Theme.name) }
                                }
                            }
                            Txt {
                                Layout.fillWidth: true
                                text: qsTr("Put custom .json themes in the themes folder; edits reload automatically on save.")
                                muted: true
                                wrapMode: Text.WordWrap
                                font.pixelSize: Style.fontSmall
                            }
                            Txt {
                                visible: Theme.builtin
                                Layout.fillWidth: true
                                text: qsTr("Built-in themes stay as they are. Your first change saves a copy you can edit freely.")
                                muted: true
                                wrapMode: Text.WordWrap
                            }

                            Heading { text: qsTr("Shape and size") }
                            TokenSlider {
                                label: qsTr("Corner radius"); from: 0; to: 20; stepSize: 1; decimals: 0; suffix: " px"
                                value: Style.radius
                                onMoved: (v) => { Theme.setToken("shape", "radius", Math.round(v)); Theme.setToken("shape", "slotRadius", Math.max(0, Math.round(v) - 2)) }
                            }
                            TokenSlider {
                                label: qsTr("Hotbar slots"); from: 52; to: 96; stepSize: 2; decimals: 0; suffix: " px"
                                value: Style.slotSize
                                onMoved: (v) => Theme.setToken("shape", "slotSize", Math.round(v))
                            }
                            TokenSlider {
                                label: qsTr("Interface scale"); from: 0.85; to: 1.3; stepSize: 0.05
                                value: Style.scale
                                onMoved: (v) => Theme.setToken("type", "scale", Math.round(v * 100) / 100)
                            }

                            Heading { text: qsTr("Layout") }
                            RowLayout {
                                spacing: Style.px(14)
                                Txt { text: qsTr("Menu position"); Layout.preferredWidth: Style.px(150) }
                                Segmented {
                                    value: Style.navPosition
                                    options: [{ value: "left", label: qsTr("Left") }, { value: "right", label: qsTr("Right") }]
                                    onPicked: (v) => Theme.setToken("layout", "navPosition", v)
                                }
                            }
                            RowLayout {
                                spacing: Style.px(14)
                                Txt { text: qsTr("Menu style"); Layout.preferredWidth: Style.px(150) }
                                Segmented {
                                    value: Style.navCompact ? "compact" : "full"
                                    options: [{ value: "full", label: qsTr("Icons and names") }, { value: "compact", label: qsTr("Icons only") }]
                                    onPicked: (v) => Theme.setToken("layout", "navStyle", v)
                                }
                            }
                            RowLayout {
                                spacing: Style.px(14)
                                Txt { text: qsTr("Panels"); Layout.preferredWidth: Style.px(150) }
                                Segmented {
                                    value: Style.panelStyle
                                    options: [{ value: "glass", label: qsTr("Glass") }, { value: "solid", label: qsTr("Solid") },
                                              { value: "outline", label: qsTr("Outline") }]
                                    onPicked: (v) => Theme.setToken("layout", "panelStyle", v)
                                }
                            }
                            TokenSlider {
                                visible: Style.panelStyle === "glass"
                                label: qsTr("Panel opacity"); from: 0.4; to: 1
                                value: Style.panelOpacity
                                onMoved: (v) => Theme.setToken("layout", "panelOpacity", Math.round(v * 100) / 100)
                            }
                            TokenSlider {
                                label: qsTr("Title size"); from: 36; to: 76; stepSize: 2; decimals: 0; suffix: " px"
                                value: Theme.layout.heroSize || 52
                                onMoved: (v) => Theme.setToken("layout", "heroSize", Math.round(v))
                            }
                            RowLayout {
                                spacing: Style.px(12)
                                Switch {
                                    id: hotbarSwitch
                                    checked: Style.showHotbar
                                    onToggled: {
                                        Theme.setToken("layout", "showHotbar", checked)
                                        checked = Qt.binding(() => Style.showHotbar)
                                    }
                                    Accessible.name: qsTr("Show hotbar on Home")
                                    indicator: Rectangle {
                                        implicitWidth: Style.px(42); implicitHeight: Style.px(24); radius: height / 2
                                        color: hotbarSwitch.checked ? Style.accent : Style.line
                                        border.width: hotbarSwitch.visualFocus ? 2 : 0
                                        border.color: Style.text
                                        Rectangle {
                                            width: Style.px(18); height: width; radius: width / 2
                                            y: (parent.height - height) / 2
                                            x: hotbarSwitch.checked ? parent.width - width - 3 : 3
                                            color: hotbarSwitch.checked ? Style.onAccent : Style.text
                                            Behavior on x { NumberAnimation { duration: Style.dur(120) } }
                                        }
                                    }
                                }
                                Txt { text: qsTr("Show hotbar on Home") }
                            }

                            Heading { text: qsTr("Fonts") }
                            FontPicker {
                                label: qsTr("Titles")
                                value: Style.display
                                onPicked: (f) => Theme.setToken("type", "display", f)
                            }
                            FontPicker {
                                label: qsTr("Interface")
                                value: Style.ui
                                onPicked: (f) => Theme.setToken("type", "ui", f)
                            }

                            Heading { text: qsTr("Motion") }
                            RowLayout {
                                spacing: Style.px(12)
                                Switch {
                                    id: motionSwitch
                                    checked: Style.motion
                                    onToggled: {
                                        Theme.setToken("motion", "enabled", checked)
                                        checked = Qt.binding(() => Style.motion)
                                    }
                                    Accessible.name: qsTr("Animations")
                                    indicator: Rectangle {
                                        implicitWidth: Style.px(42); implicitHeight: Style.px(24); radius: height / 2
                                        color: motionSwitch.checked ? Style.accent : Style.line
                                        border.width: motionSwitch.visualFocus ? 2 : 0
                                        border.color: Style.text
                                        Rectangle {
                                            width: Style.px(18); height: width; radius: width / 2
                                            y: (parent.height - height) / 2
                                            x: motionSwitch.checked ? parent.width - width - 3 : 3
                                            color: motionSwitch.checked ? Style.onAccent : Style.text
                                            Behavior on x { NumberAnimation { duration: Style.dur(120) } }
                                        }
                                    }
                                }
                                Txt { text: qsTr("Animations") }
                            }

                            Heading { text: qsTr("All colors") }
                            ColorRow { key: "bg"; label: qsTr("Background") }
                            ColorRow { key: "surface"; label: qsTr("Panels") }
                            ColorRow { key: "surfaceHi"; label: qsTr("Raised panels") }
                            ColorRow { key: "line"; label: qsTr("Borders") }
                            ColorRow { key: "text"; label: qsTr("Text") }
                            ColorRow { key: "textMuted"; label: qsTr("Secondary text") }
                            ColorRow { key: "accent"; label: qsTr("Accent") }
                            ColorRow { key: "onAccent"; label: qsTr("Text on accent") }
                            ColorRow { key: "danger"; label: qsTr("Danger") }
                            ColorRow { key: "success"; label: qsTr("Success") }
                            ColorRow { key: "scrim"; label: qsTr("Background shade") }

                            RowLayout {
                                Layout.topMargin: Style.px(8)
                                spacing: Style.px(10)
                                QuietButton { iconName: "copy"; text: qsTr("Duplicate theme"); onClicked: Theme.duplicate(qsTr("%1 copy").arg(Theme.name)) }
                                QuietButton {
                                    visible: !Theme.builtin
                                    iconName: "trash"; danger: true
                                    text: qsTr("Delete theme")
                                    onClicked: {
                                        const victimId = Theme.themeId
                                        confirmDeleteTheme.ask(
                                            { title: qsTr("Delete “%1”?").arg(Theme.name),
                                              text: qsTr("Deletes this custom theme file."),
                                              buttons: [qsTr("Delete"), qsTr("Cancel")], tone: "danger" },
                                            i => { if (i === 0) Theme.remove(victimId) }
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
                Item { Layout.preferredHeight: Style.px(24) }
            }
        }
    }

    ConfirmDialog { id: confirmDeleteTheme }
}
