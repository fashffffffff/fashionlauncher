import QtQuick
import QtQuick.Layouts

// Resource packs and shaders combined into one tab, with a segmented switcher.
Item {
    id: root
    property string instanceId
    property var instance
    property string kind: "resourcepacks"
    property string subKind: kind === "shaderpacks" ? "shaderpacks" : "resourcepacks"
    signal subKindPicked(string k)

    onKindChanged: if (kind === "resourcepacks" || kind === "shaderpacks") subKind = kind

    ColumnLayout {
        anchors.fill: parent
        spacing: Style.px(12)

        SettingsSegmented {
            options: [
                { value: "resourcepacks", label: qsTr("Resource packs") },
                { value: "shaderpacks", label: qsTr("Shaders") }
            ]
            value: root.subKind
            onPicked: (v) => {
                root.subKind = v
                root.subKindPicked(v)
            }
        }

        ResInstalledView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            instanceId: root.instanceId
            kind: root.subKind
            onFindRequested: Router.open("browse", { instanceId: root.instanceId, kind: root.subKind, fromInstance: true })
        }
    }
}
