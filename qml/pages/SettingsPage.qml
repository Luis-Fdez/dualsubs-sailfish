import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Db.js" as Db

Page {
    id: page
    allowedOrientations: Orientation.All

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingMedium

            PageHeader { title: "Ajustes" }

            ComboBox {
                id: modeBox
                label: "Modo de repaso"
                property var values: ["write", "recall", "understand"]
                currentIndex: Math.max(0, values.indexOf(Db.setting("mode", "write")))
                menu: ContextMenu {
                    MenuItem { text: "Escribir la frase" }
                    MenuItem { text: "Recordarla en voz alta" }
                    MenuItem { text: "Entender su significado" }
                }
                onCurrentIndexChanged: Db.setSetting("mode", values[currentIndex])
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryHighlightColor
                text: ["Ves la traducción y escribes la frase; la app marca palabra a palabra lo que falta o sobra.",
                       "Ves la traducción, dices la frase en voz alta y luego la compruebas.",
                       "Ves la frase y piensas qué significa antes de mirar la traducción."][modeBox.currentIndex]
            }

            Slider {
                width: parent.width
                label: "Tarjetas nuevas al día"
                minimumValue: 0
                maximumValue: 50
                stepSize: 1
                value: parseInt(Db.setting("new_per_day", Db.NEW_PER_DAY), 10)
                valueText: value
                onValueChanged: Db.setSetting("new_per_day", value)
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.secondaryHighlightColor
                text: "Las tarjetas que ya estudias vuelven cuando les toca, sin límite. Este número solo controla cuántas nuevas entran cada día."
            }
        }

        VerticalScrollDecorator { }
    }
}
