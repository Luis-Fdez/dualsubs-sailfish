import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Db.js" as Db

CoverBackground {
    id: cover
    property int pending: 0

    function refresh() {
        var n = Db.countAll()
        var room = Math.max(0, parseInt(Db.setting("new_per_day", Db.NEW_PER_DAY), 10) - Db.newSeenToday())
        pending = n.due + Math.min(n.fresh, room)
    }

    onStatusChanged: if (status === Cover.Activating) refresh()
    Component.onCompleted: refresh()

    Column {
        anchors.centerIn: parent
        width: parent.width - 2 * Theme.paddingLarge
        spacing: Theme.paddingSmall

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: cover.pending
            font.pixelSize: Theme.fontSizeHuge
            color: Theme.highlightColor
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: cover.pending === 0 ? "Todo repasado" : "para repasar"
            color: Theme.secondaryHighlightColor
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Frases"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.secondaryColor
        }
    }
}
