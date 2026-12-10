import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Db.js" as Db

Page {
    id: page
    allowedOrientations: Orientation.All

    property string label: ""          // vacío = todas
    property var queue: []
    property var card: null
    property bool revealed: false
    property var result: null          // corrección de lo escrito
    property int done: 0
    property int failed: 0
    // write: traducción → escribir la frase · recall: traducción → recordarla · understand: frase → significado
    property string mode: Db.setting("mode", "write")

    function esc(s) {
        return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    function next() {
        revealed = false
        result = null
        answerField.text = ""
        var q = queue.slice()
        card = q.length ? q.shift() : null
        queue = q                         // copia nueva para que se actualice la cabecera
        if (card && mode === "write") answerField.forceActiveFocus()
    }

    function reveal() {
        if (mode === "write" && card.back) result = Db.compare(answerField.text, card.front)
        revealed = true
        answerField.focus = false
    }

    function grade(g) {
        var again = Db.answer(card, g)
        done++
        if (g === 0) failed++
        if (again) { var q = queue.slice(); q.push(card); queue = q }
        next()
    }

    // Frase correcta coloreada según lo escrito
    function marked() {
        if (!result) return esc(card.front)
        var colors = { ok: "#3ba55c", accent: "#e0a100", missing: "#e5484d", wrong: "#e5484d" }
        var out = []
        for (var i = 0; i < result.parts.length; i++) {
            var p = result.parts[i]
            var w = esc(p.w)
            out.push(p.st === "missing" ? "<font color='" + colors.missing + "'><u>" + w + "</u></font>"
                                        : "<font color='" + colors[p.st] + "'>" + w + "</font>")
        }
        return out.join(" ")
    }

    function verdict() {
        if (!result) return ""
        if (result.score >= 0.999) return "¡Perfecto!"
        if (result.score >= 0.8) return "Casi: revisa lo marcado"
        if (result.score >= 0.5) return "A medias"
        return "Todavía no"
    }

    Component.onCompleted: { queue = Db.sessionQueue(label); next() }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge * 2

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingLarge

            PageHeader {
                title: page.label.length ? page.label : "Repaso"
                description: page.card ? (page.queue.length + 1) + " por repasar" : ""
            }

            // ---------------------------------------------------- fin de sesión
            Column {
                visible: !page.card
                width: parent.width
                spacing: Theme.paddingLarge
                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeExtraLarge
                    color: Theme.highlightColor
                    text: page.done ? "¡Hecho por hoy!" : "Nada que repasar"
                }
                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: Theme.secondaryHighlightColor
                    text: page.done ? page.done + " repasos · " + page.failed + " para volver a ver"
                                    : "Vuelve mañana, o crea tarjetas nuevas"
                }
                Button {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Volver"
                    onClicked: pageStack.pop()
                }
            }

            // ---------------------------------------------------- pregunta
            Label {
                visible: !!page.card
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeSmall
                text: page.mode === "understand" ? "¿Qué significa?"
                    : (page.mode === "write" ? "Escribe la frase" : "¿Cómo se dice? Dilo en voz alta")
            }

            Label {
                visible: !!page.card
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeLarge
                color: Theme.highlightColor
                // Si la tarjeta no tiene traducción, se pregunta por la frase
                text: !page.card ? "" : ((page.mode === "understand" || !page.card.back) ? page.card.front : page.card.back)
            }

            TextField {
                id: answerField
                visible: !!page.card && page.mode === "write" && !!page.card.back && !page.revealed
                width: parent.width
                placeholderText: "Tu respuesta"
                label: "Tu respuesta"
                inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                EnterKey.iconSource: "image://theme/icon-m-enter-accept"
                EnterKey.onClicked: page.reveal()
            }

            Button {
                visible: !!page.card && !page.revealed
                anchors.horizontalCenter: parent.horizontalCenter
                text: page.mode === "write" && page.card && page.card.back ? "Comprobar" : "Mostrar"
                onClicked: page.reveal()
            }

            // ---------------------------------------------------- respuesta
            Column {
                visible: !!page.card && page.revealed
                width: parent.width
                spacing: Theme.paddingMedium

                Separator {
                    width: parent.width
                    color: Theme.primaryColor
                    horizontalAlignment: Qt.AlignHCenter
                }

                Label {
                    visible: !!page.result
                    x: Theme.horizontalPageMargin
                    color: Theme.highlightColor
                    text: page.verdict()
                }

                Label {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    wrapMode: Text.Wrap
                    textFormat: Text.StyledText
                    font.pixelSize: Theme.fontSizeLarge
                    color: Theme.primaryColor
                    text: !page.card ? "" : (page.mode === "understand" ? page.esc(page.card.back || "—") : page.marked())
                }

                Label {
                    visible: !!page.result && page.result.extra.length > 0
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.secondaryColor
                    text: page.result ? "Sobra: " + page.result.extra.join(" ") : ""
                }

                Label {
                    visible: !!page.card && page.card.note.length > 0
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeSmall
                    font.italic: true
                    color: Theme.secondaryHighlightColor
                    text: page.card ? page.card.note : ""
                }

                // Cuatro botones con cuándo vuelve la tarjeta
                Grid {
                    x: Theme.horizontalPageMargin
                    width: parent.width - 2 * x
                    columns: page.isLandscape ? 4 : 2
                    spacing: Theme.paddingMedium
                    Repeater {
                        model: [
                            { g: 0, t: "Otra vez" }, { g: 1, t: "Difícil" },
                            { g: 2, t: "Bien" }, { g: 3, t: "Fácil" }
                        ]
                        delegate: Button {
                            width: (parent.width - (parent.columns - 1) * parent.spacing) / parent.columns
                            text: modelData.t + (page.card ? " · " + Db.previewInterval(page.card, modelData.g) : "")
                            onClicked: page.grade(modelData.g)
                        }
                    }
                }
            }
        }

        VerticalScrollDecorator { }
    }
}
