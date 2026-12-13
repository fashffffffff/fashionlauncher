import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Fmt.js" as Fmt

// Name, icon and everyday actions for one instance.
Item {
    id: tab
    property string instanceId
    property var instance

    component Action: QuietButton { Layout.fillWidth: true; implicitHeight: Style.px(44) }

    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true
        ColumnLayout {
            width: Math.min(parent.width, Style.px(720))
            spacing: Style.px(14)

            Txt { text: qsTr("Name"); font.weight: Font.DemiBold }
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.px(10)
                Field {
                    id: nameField
                    Layout.fillWidth: true
                    text: tab.instance ? tab.instance.name : ""
                    onAccepted: {
                        const t = text.trim()
                        if (t.length > 0 && tab.instance && t !== tab.instance.name) Launcher.renameInstance(tab.instanceId, t)
                    }
                }
                QuietButton {
                    text: qsTr("Rename")
                    enabled: !!tab.instance && nameField.text.trim().length > 0 && nameField.text.trim() !== tab.instance.name
                    onClicked: Launcher.renameInstance(tab.instanceId, nameField.text.trim())
                }
                QuietButton { iconName: "image"; text: qsTr("Change icon"); onClicked: Launcher.changeIcon(tab.instanceId) }
            }

            Txt { text: qsTr("Minecraft version and mod loader"); font.weight: Font.DemiBold; Layout.topMargin: Style.px(8) }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: verCol.implicitHeight + Style.px(24)
                radius: Style.radius
                color: Style.alpha(Style.text, 0.04)
                border.width: 1
                border.color: Style.panelBorder
                ColumnLayout {
                    id: verCol
                    anchors { fill: parent; margins: Style.px(12) }
                    spacing: Style.px(8)
                    Txt { text: Fmt.versionLine(tab.instance) || qsTr("Unknown version"); font.pixelSize: Style.fontLead; font.weight: Font.Medium; Layout.fillWidth: true }
                    Txt {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        muted: true
                        font.pixelSize: Style.fontSmall
                        text: qsTr("Change version updates this instance directly; Upgrade makes a safe copy and updates your mods for a newer Minecraft version.")
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: Style.px(10)
                        QuietButton { text: qsTr("Change version or loader"); onClicked: Router.open("version", { instanceId: tab.instanceId }) }
                        QuietButton { iconName: "cube"; text: qsTr("Upgrade to newer version…"); onClicked: Router.open("upgrade", { instanceId: tab.instanceId }) }
                    }
                }
            }

            Txt { text: qsTr("Actions"); font.weight: Font.DemiBold; Layout.topMargin: Style.px(8) }
            Flow {
                Layout.fillWidth: true
                spacing: Style.px(10)
                QuietButton { implicitHeight: Style.px(42); iconName: "folder"; text: qsTr("Open folder"); onClicked: Launcher.openInstanceFolder(tab.instanceId) }
                QuietButton { implicitHeight: Style.px(42); iconName: "copy"; text: qsTr("Duplicate"); onClicked: Launcher.copyInstance(tab.instanceId) }
                QuietButton {
                    implicitHeight: Style.px(42); iconName: "globe"; text: qsTr("Share")
                    onClicked: Qt.createComponent("ShareDialog.qml").createObject(tab, { instanceId: tab.instanceId, destroyOnClose: true }).open()
                }
                QuietButton {
                    implicitHeight: Style.px(42); iconName: "more"; text: qsTr("More…")
                    onClicked: moreMenu.popup()
                    ThemedMenu {
                        id: moreMenu
                        ThemedMenuItem { iconName: "play"; text: qsTr("Play offline"); onTriggered: Launcher.launch(tab.instanceId, true) }
                        ThemedMenuItem { iconName: "sliders"; text: qsTr("Copy game settings…"); onTriggered: Router.copyGameOptions({ source: tab.instanceId }) }
                        ThemedMenuItem { iconName: "export"; text: qsTr("Export archive…"); onTriggered: Launcher.exportInstance(tab.instanceId) }
                        ThemedMenuItem { iconName: "terminal"; text: qsTr("Open game log window"); onTriggered: Launcher.showConsole(tab.instanceId) }
                        ThemedMenuItem { iconName: "link"; text: qsTr("Share game log…"); onTriggered: shareConfirm.open() }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; Layout.topMargin: Style.px(6); color: Style.alpha(Style.text, 0.08) }
            RowLayout {
                Layout.fillWidth: true
                Txt {
                    Layout.fillWidth: true
                    muted: true
                    font.pixelSize: Style.fontSmall
                    text: qsTr("Removing an instance deletes its worlds, mods, and settings inside this folder.")
                }
                QuietButton { iconName: "trash"; text: qsTr("Delete instance"); danger: true; onClicked: Launcher.deleteInstance(tab.instanceId) }
            }

            Txt {
                visible: !!(tab.instance && tab.instance.notes)
                text: qsTr("Notes"); font.weight: Font.DemiBold; Layout.topMargin: Style.px(8)
            }
            Txt {
                visible: !!(tab.instance && tab.instance.notes)
                text: tab.instance ? tab.instance.notes : ""
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                muted: true
            }
        }
    }

    // Uploading a log is outward-facing, so say where it goes and ask first.
    Popup {
        id: shareConfirm
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Style.px(460)
        modal: true
        focus: true
        padding: Style.px(22)
        readonly property string file: { opened; return Launcher.latestLogFile(tab.instanceId) }
        onAboutToShow: Launcher.resetLogShare()
        background: Rectangle { radius: Style.radius; color: Style.surface; border.width: 1; border.color: Style.line }
        Overlay.modal: Rectangle { color: Style.alpha(Style.scrim, 0.6) }
        contentItem: ColumnLayout {
            spacing: Style.px(12)
            Txt { text: qsTr("Share the game log?"); font.pixelSize: Style.fontLead; font.weight: Font.DemiBold }
            Txt {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                muted: true
                text: shareConfirm.file
                    ? qsTr("“%1” will be uploaded to %2 and the link copied, so you can send it to someone who helps you. Folder paths with your user name and login tokens are hidden.")
                          .arg(shareConfirm.file.split("/").pop()).arg(Launcher.pasteHost())
                    : qsTr("There is no game log yet. Play once first.")
            }
            Txt {
                visible: Launcher.logShare.state === "done" || Launcher.logShare.state === "failed"
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: Launcher.logShare.state === "failed" ? Style.danger : Style.success
                text: Launcher.logShare.state === "done" ? qsTr("Link copied: %1").arg(Launcher.logShare.url) : (Launcher.logShare.error || "")
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: Style.px(8)
                QuietButton { text: Launcher.logShare.state === "done" ? qsTr("Close") : qsTr("Cancel"); onClicked: shareConfirm.close() }
                QuietButton {
                    visible: Launcher.logShare.state === "done"
                    iconName: "link"; text: qsTr("Open link")
                    onClicked: Launcher.openUrl(Launcher.logShare.url)
                }
                PrimaryButton {
                    visible: !!shareConfirm.file && Launcher.logShare.state !== "done"
                    implicitHeight: Style.px(40)
                    text: Launcher.logShare.state === "uploading" ? qsTr("Uploading…") : qsTr("Upload and copy link")
                    enabled: Launcher.logShare.state !== "uploading"
                    onClicked: Launcher.shareLatestLog(tab.instanceId)
                }
            }
        }
    }
}
