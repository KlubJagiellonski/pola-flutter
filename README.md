# Aplikacja Pola 🇵🇱

[![Build Status](https://github.com/KlubJagiellonski/pola-android/workflows/Tests/badge.svg)](https://github.com/KlubJagiellonski/pola-flutter/actions)

Pola pomoże Ci odnaleźć polskie wyroby. Zabierając Polę na zakupy odnajdujesz produkty “z duszą” i wspierasz polską gospodarkę.  
Aplikacja jest dostępna w sklepie Google Play oraz na stronie [pola-app.pl](https://www.pola-app.pl/)


Pola will help you find polish products. Taking Pola on shopping will let you find products with soul and support Polish economy.  
Currently available on Play store and [pola-app.pl](https://www.pola-app.pl/)


# Uruchomienie

Część plików jest generowana, dlatego przed pierwszym uruchomieniem aplikacji czy też po zmianie brancha warto uruchomić build_runnera i [slanga](https://github.com/slang-i18n/slang):

```bash
dart run build_runner build
dart run slang
```

Teksty interfejsu znajdują się w [polskim](lib/i18n/pl.i18n.json) i [angielskim](lib/i18n/en.i18n.json) pliku JSON. Nowe klucze dodaj do obu plików, a następnie uruchom `dart run slang`.

W menu **Język** można wybrać polski, angielski lub **Jak w systemie**. Aplikacja zapamiętuje wybór. Domyślnie korzysta z pierwszego obsługiwanego języka w ustawieniach systemu. Jeśli żaden nie pasuje, używa języka polskiego.

W trakcie prac nad plikami, które powodują konieczność ponownego uruchomienia build_runnera warto użyc:

```bash
dart run build_runner watch
```

Domyślny flavor to `dev`, który pozwala uruchomić aplikację lokalnie bez konfiguracji Firebase:

```bash
flutter run
```

Flavor'y `qa` i `prod` wymagają konfiguracji Firebase oraz jawnego włączenia Firebase w warstwie Dart:

```bash
flutter run --flavor qa --dart-define=FIREBASE_ENABLED=true
flutter run --flavor prod --dart-define=FIREBASE_ENABLED=true
```

Plik `ios/Runner/GoogleService-Info.plist` nie jest trzymany w repozytorium. Do lokalnego uruchamiania `qa` lub `prod` trzeba dodać go ręcznie. Workflow iOS odtwarza ten plik z sekretu GitHub `IOS_GOOGLE_SERVICE_INFO_PLIST_BASE64`.

```bash
base64 -i ios/Runner/GoogleService-Info.plist | tr -d '[:space:]'
```

## Powiadomienia o artykułach

W Firebase Console utwórz powiadomienie z tytułem i treścią. W sekcji **Custom data** dodaj dwa pola tekstowe.

| Klucz | Przykładowa wartość |
| --- | --- |
| `type` | `article` |
| `slug` | `wzor-lokalnosci-wojewodztwo-slaskie` |

Skopiuj ostatni fragment [adresu artykułu](https://www.pola-app.pl/wzor-lokalnosci-wojewodztwo-slaskie) bez ukośników, parametrów i znaków `#`. Aplikacja przyjmuje litery, cyfry i pojedyncze łączniki między wyrazami. Sama buduje adres w domenie `https://www.pola-app.pl`. Pomija pole `url` i nie przekierowuje użytkownika, jeśli brakuje poprawnego typu lub identyfikatora.

Do testów użyj wersji `qa` z włączonym Firebase i konfiguracją dla identyfikatora aplikacji. Na iOS skonfiguruj również APNs w Firebase. Otwórz zakładkę **Aktualności** i zezwól na powiadomienia, jeśli system o to poprosi. Wyślij wiadomość testową na urządzenie testowe.

- Przy zamkniętej aplikacji lub gdy działa ona w tle, stuknięcie w powiadomienie otwiera wskazany artykuł. Przycisk Wstecz prowadzi do Aktualności.
- Gdy aplikacja jest na ekranie, artykuł otwiera się po wybraniu **Czytaj**. Skanowanie może trwać bez przerwy.
- Na iOS artykuły otwarte z powiadomienia korzystają z trybu czytania bez skryptów witryny. Przycisk **Otwórz w przeglądarce** pozwala skorzystać z interaktywnych elementów strony.

# Screenshoty

TODO

# Kontrybucja

Odwiedź zakładkę [Issues](https://github.com/KlubJagiellonski/pola-flutter/issues) aby znaleźć pomysły na nowe funkcjonalności.
