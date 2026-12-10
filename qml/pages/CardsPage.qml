import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Db.js" as Db

Page {
    id: page
    allowedOrientations: Orientation.All

    property string label: ""          // vacío = todas
    property string search: ""

    function reload() {
        cards.clear()
        var list = Db.listCards(label, search)
        for (var i = 0; i < list.length; i++) {
            var c = list[i]
            cards.append({ id: c.id, front: c.front, back: c.back, labels: c.labels.join(" · "),
                           fresh: c.reps === 0, due: c.due })
        }
    }

    function when(c) {
        if (c.fresh) return "sin estudiar"
        var d = Math.round((c.due - new Date().getTime()) / Db.DAY)
        if (d <= 0) return "pendiente"
        return d === 1 ? "mañana" : "en " + d + " días"
    }

    onStatusChanged: if (status === PageStatus.Activating) reload()
    onSearchChanged: reload()

    ListModel { id: cards }

    SilicaListView {
        id: view
        anchors.fill: parent
        model: cards

        PullDownMenu {
            MenuItem {
                text: "Nueva tarjeta"
                onClicked: pageStack.push(Qt.resolvedUrl("EditCardDialog.qml"), { cardId: 0, presetLabels: page.label })
            }
        }

        header: Column {
            width: page.width
            PageHeader {
                title: page.label.length ? page.label : "Todas las tarjetas"
                description: cards.count + (cards.count === 1 ? " tarjeta" : " tarjetas")
            }
            SearchField {
                width: parent.width
                placeholderText: "Buscar en las frases"
                onTextChanged: page.search = text
                EnterKey.iconSource: "image://theme/icon-m-enter-close"
                EnterKey.onClicked: focus = false
            }
        }

        delegate: ListItem {
            id: item
            contentHeight: col.height + 2 * Theme.paddingMedium
            onClicked: pageStack.push(Qt.resolvedUrl("EditCardDialog.qml"), { cardId: model.id })

            function remove() {
                var id = model.id
                remorseDelete(function () { Db.deleteCard(id); page.reload() })
            }

            menu: ContextMenu {
                MenuItem { text: "Editar"; onClicked: pageStack.push(Qt.resolvedUrl("EditCardDialog.qml"), { cardId: model.id }) }
                MenuItem { text: "Borrar"; onClicked: item.remove() }
            }

            Column {
                id: col
                anchors.verticalCenter: parent.verticalCenter
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: model.front
                    color: item.highlighted ? Theme.highlightColor : Theme.primaryColor
                }
                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    visible: model.back.length > 0
                    text: model.back
                    font.pixelSize: Theme.fontSizeSmall
                    color: item.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                }
                Label {
                    width: parent.width
                    truncationMode: TruncationMode.Fade
                    text: page.when(model) + (model.labels.length ? "  ·  " + model.labels : "")
                    font.pixelSize: Theme.fontSizeExtraSmall
                    color: Theme.secondaryHighlightColor
                }
            }
        }

        ViewPlaceholder {
            enabled: cards.count === 0
            text: page.search.length ? "Nada coincide con la búsqueda" : "No hay tarjetas"
            hintText: page.search.length ? "" : "Desliza hacia abajo para crear una"
        }

        VerticalScrollDecorator { }
    }
}
