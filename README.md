# Frases para Sailfish OS

App sencilla de tarjetas para aprender frases en otro idioma, nativa de Sailfish OS (Silica).

- **Creas las tarjetas en el móvil**: la frase en el idioma que aprendes, su traducción y una nota opcional.
- **Etiquetas**: cada tarjeta puede tener varias (película, tema, nivel…). En la pantalla de inicio ves cada etiqueta con sus tarjetas pendientes y puedes repasar solo esa.
- **Repaso con repetición espaciada**: las que fallas vuelven en 10 minutos; las que aciertas, cada vez más tarde (1, 3, 7, 19, 47 días…).
- **Tres modos**: escribir la frase (la app marca palabra a palabra lo que falta, sobra o lleva mal el acento), decirla en voz alta, o entender su significado.
- Todo se guarda en el móvil. Sin cuenta ni conexión.

## Instalar

Cada cambio en `main` genera el paquete en GitHub Actions y lo publica en *Releases* → «Última versión».

1. En el móvil: **Ajustes → Sistema → Sin restricciones (software no fiable) → Permitir**.
2. Descarga `dualsubs-frases.rpm` con el navegador y ábrelo para instalarlo.

Las versiones nuevas se instalan encima sin perder las tarjetas.

## Detalles técnicos

- Solo QML (Silica) y JavaScript, lanzado con `sailfish-qml`: el paquete es `noarch` y sirve para cualquier modelo.
- Datos en SQLite (`QtQuick.LocalStorage`).
- Escrito para el JavaScript de Qt 5.6 (ES5), el que usa Sailfish OS.
