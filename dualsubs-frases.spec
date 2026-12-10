Name:       dualsubs-frases
Version:    0.1
Release:    1
Summary:    Frases: tarjetas con etiquetas y repaso espaciado
License:    MIT
BuildArch:  noarch
URL:        https://github.com/Luis-Fdez/dualsubs-sailfish
Requires:   sailfishsilica-qt5 >= 0.10.9
Requires:   libsailfishapp-launcher
Requires:   qt5-qtdeclarative-import-localstorage

# Compresión que entiende el rpm de Sailfish
%define _binary_payload w9.gzdio
%define _source_payload w9.gzdio

%description
Aplicación sencilla para Sailfish OS: creas tarjetas con una frase en el
idioma que aprendes y su traducción, las organizas con etiquetas y las
repasas con repetición espaciada (escribiendo la frase, diciéndola en voz
alta o entendiendo su significado).

%prep
%build

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}%{_datadir}/%{name}
cp -r %{_sourcedir}/qml %{buildroot}%{_datadir}/%{name}/
install -D -m 644 %{_sourcedir}/%{name}.desktop %{buildroot}%{_datadir}/applications/%{name}.desktop
for s in 86 108 128 172; do
  install -D -m 644 %{_sourcedir}/icons/${s}x${s}/%{name}.png \
    %{buildroot}%{_datadir}/icons/hicolor/${s}x${s}/apps/%{name}.png
done

%files
%defattr(-,root,root,-)
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png
