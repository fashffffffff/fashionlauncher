import QtQuick
import QtQuick.Layouts

// Game log and launch snapshots combined into one tab, with a single-source Loader.
Item {
    id: root
    property string instanceId
    property var instance
    property string kind: "log"
    property string subKind: kind === "history" ? "history" : "log"
    signal subKindPicked(string k)

    onKindChanged: if (kind === "log" || kind === "history") subKind = kind

    ColumnLayout {
        anchors.fill: parent
        spacing: Style.px(12)

        SettingsSegmented {
            options: [
                { value: "log", label: qsTr("Game log") },
                { value: "history", label: qsTr("Launch snapshots") }
            ]
            value: root.subKind
            onPicked: (v) => {
                root.subKind = v
                root.subKindPicked(v)
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            source: root.subKind === "history" ? "TabHistory.qml" : "TabLog.qml"
            onLoaded: {
                if ("instanceId" in item) item.instanceId = Qt.binding(() => root.instanceId)
                if ("instance" in item) item.instance = Qt.binding(() => root.instance)
            }
        }
    }
}
