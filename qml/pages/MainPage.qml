import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Db.js" as Db

Page {
    id: page
    allowedOrientations: Orientation.All

    property var summary: ({ total: 0, due: 0, fresh: 0 })
    property int freshToday: 0

    function refresh() {
        summary = Db.countAll()
        var room = Math.max(0, parseInt(Db.setting("new_per_day", Db.NEW_PER_DAY), 10) - Db.newSeenToday())
        freshToday = Math.min(summary.fresh, room)
        labelModel.clear()
        var list = Db.labelSummary()
        for (var i = 0; i < list.length; i++) labelModel.append(list[i])
    }

    function startReview(label) {
        pageStack.push(Qt.resolvedUrl("ReviewPage.qml"), { label: label })
    }

    onStatusChanged: if (status === PageStatus.Activating) refresh()
    Component.onCompleted: refresh()

    ListModel { id: labelModel }

    SilicaListView {
        id: list
        anchors.fill: parent
        model: labelModel

        PullDownMenu {
            MenuItem { text: "Ajustes"; onClicked: pageStack.push(Qt.resolvedUrl("SettingsPage.qml")) }
            MenuItem { text: "Todas las tarjetas"; onClicked: pageStack.push(Qt.resolvedUrl("CardsPage.qml"), { label: "" }) }
            MenuItem { text: "Nueva tarjeta"; onClicked: pageStack.push(Qt.resolvedUrl("EditCardDialog.qml"), { cardId: 0 }) }
        }

        header: Column {
            width: page.width
            spacing: Theme.paddingMedium

            PageHeader { title: "Frases" }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeLarge
                text: summary.total === 0 ? "Aún no tienes tarjetas"
                    : (summary.due + freshToday === 0 ? "Todo repasado por hoy"
                    : (summary.due + freshToday) + " para hoy")
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                visible: summary.total > 0
                text: summary.due + " pendientes · " + freshToday + " nuevas · " + summary.total + " tarjetas en total"
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Repasar todo"
                enabled: summary.due + freshToday > 0
                onClicked: startReview("")
            }

            SectionHeader {
                text: "Etiquetas"
                visible: labelModel.count > 0
            }
        }

        delegate: ListItem {
            id: item
            contentHeight: Theme.itemSizeMedium
            onClicked: {
                if (model.due + model.fresh > 0) startReview(model.label)
                else pageStack.push(Qt.resolvedUrl("CardsPage.qml"), { label: model.label })
            }
            menu: ContextMenu {
                MenuItem { text: "Repasar"; onClicked: startReview(model.label) }
                MenuItem { text: "Ver tarjetas"; onClicked: pageStack.push(Qt.resolvedUrl("CardsPage.qml"), { label: model.label }) }
                MenuItem { text: "Nueva tarjeta con esta etiqueta"
                    onClicked: pageStack.push(Qt.resolvedUrl("EditCardDialog.qml"), { cardId: 0, presetLabels: model.label }) }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                Label {
                    width: parent.width
                    truncationMode: TruncationMode.Fade
                    text: model.label
                    color: item.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: item.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                    text: model.total + (model.total === 1 ? " tarjeta" : " tarjetas")
                        + (model.due > 0 ? " · " + model.due + " pendientes" : "")
                        + (model.fresh > 0 ? " · " + model.fresh + " sin estudiar" : "")
                }
            }
        }

        ViewPlaceholder {
            enabled: summary.total === 0
            text: "Crea tu primera tarjeta"
            hintText: "Desliza hacia abajo y elige «Nueva tarjeta»"
        }

        VerticalScrollDecorator { }
    }
}
