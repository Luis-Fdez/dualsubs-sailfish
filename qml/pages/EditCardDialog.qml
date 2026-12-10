import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Db.js" as Db

Dialog {
    id: dialog
    allowedOrientations: Orientation.All

    property int cardId: 0                // 0 = nueva
    property string presetLabels: ""      // para crear desde una etiqueta

    canAccept: front.text.replace(/^\s+|\s+$/g, "").length > 0

    Component.onCompleted: {
        if (cardId > 0) {
            var c = Db.getCard(cardId)
            if (c) {
                front.text = c.front
                back.text = c.back
                note.text = c.note
                labels.text = c.labels.join(", ")
            }
        } else {
            labels.text = presetLabels
        }
        var all = Db.allLabels()
        for (var i = 0; i < all.length; i++) knownLabels.append({ name: all[i] })
    }

    onAccepted: Db.saveCard(cardId, front.text, back.text, note.text, labels.text)

    // Añadir o quitar una etiqueta del campo al tocar su botón
    function hasLabel(name) {
        var l = Db.cleanLabels(labels.text)
        for (var i = 0; i < l.length; i++) if (l[i].toLowerCase() === name.toLowerCase()) return true
        return false
    }
    function toggleLabel(name) {
        var l = Db.cleanLabels(labels.text), out = [], found = false
        for (var i = 0; i < l.length; i++) {
            if (l[i].toLowerCase() === name.toLowerCase()) found = true
            else out.push(l[i])
        }
        if (!found) out.push(name)
        labels.text = out.join(", ")
    }

    ListModel { id: knownLabels }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingSmall

            DialogHeader {
                acceptText: "Guardar"
                cancelText: "Cancelar"
                title: dialog.cardId > 0 ? "Editar tarjeta" : "Nueva tarjeta"
            }

            TextArea {
                id: front
                width: parent.width
                label: "Frase en el idioma que aprendes"
                placeholderText: "Frase en el idioma que aprendes"
                focus: dialog.cardId === 0
            }

            TextArea {
                id: back
                width: parent.width
                label: "Traducción o significado"
                placeholderText: "Traducción o significado"
            }

            TextField {
                id: note
                width: parent.width
                label: "Nota (opcional): de dónde sale, cuándo se usa…"
                placeholderText: "Nota (opcional)"
                EnterKey.iconSource: "image://theme/icon-m-enter-next"
                EnterKey.onClicked: labels.focus = true
            }

            TextField {
                id: labels
                width: parent.width
                label: "Etiquetas, separadas por comas"
                placeholderText: "Etiquetas: película, tema, nivel…"
                inputMethodHints: Qt.ImhNoPredictiveText
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.onClicked: if (dialog.canAccept) dialog.accept()
            }

            SectionHeader {
                text: "Etiquetas que ya usas"
                visible: knownLabels.count > 0
            }

            Flow {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                spacing: Theme.paddingSmall
                visible: knownLabels.count > 0

                Repeater {
                    model: knownLabels
                    delegate: BackgroundItem {
                        id: chip
                        property bool active: dialog.hasLabel(model.name) && labels.text.length >= 0
                        width: chipText.width + 2 * Theme.paddingMedium
                        height: Theme.itemSizeExtraSmall
                        onClicked: dialog.toggleLabel(model.name)

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: chip.active ? Theme.rgba(Theme.highlightBackgroundColor, 0.35) : "transparent"
                            border.width: 1
                            border.color: chip.active ? Theme.highlightColor : Theme.secondaryColor
                        }
                        Label {
                            id: chipText
                            anchors.centerIn: parent
                            text: (chip.active ? "✓ " : "") + model.name
                            font.pixelSize: Theme.fontSizeSmall
                            color: chip.active ? Theme.highlightColor : Theme.primaryColor
                        }
                    }
                }
            }
        }

        VerticalScrollDecorator { }
    }
}
