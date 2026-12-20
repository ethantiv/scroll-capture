# Repository Guidelines

## Struktura projektu

Aplikacja paska menu macOS 27 na Apple Silicon (Swift 6, `LSUIElement`). Po **⌃⌥⌘S** przeciągnięcie wyznacza kadr, Spacja wybiera cały obszar przewijania pod kursorem, a Esc anuluje wybór. Aplikacja sama przewija okno i składa klatki w PNG. Kolejne naciśnięcie skrótu, kliknięcie lub klawisz przerywa przewijanie i zachowuje już sklejony obraz.

W `Sources/` plik `ScrollCaptureApp.swift` obsługuje skrót, `RegionPicker.swift` wybór kadru, `ScrollCapturer.swift` przewijanie, a `Stitcher.swift` łączenie klatek.

## Uruchamianie i testy

Na Macu z Xcode i XcodeGen uruchamiaj skrypty z katalogu repozytorium. Edytuj `project.yml`. Skrypty odtwarzają ignorowany przez Git projekt `ScrollCapture.xcodeproj`.

| Polecenie | Działanie |
|---|---|
| `scripts/test.sh --adhoc` | Testy offline bez lokalnego certyfikatu. Z certyfikatem wystarczy `scripts/test.sh`. |
| `scripts/build.sh` | Buduje Debug. |
| `scripts/run.sh` | Buduje Debug, zamyka poprzednią instancję Debug i uruchamia nową. |
| `scripts/install.sh` | Buduje Release, zastępuje `/Applications/ScrollCapture.app` i ją uruchamia. |

- Zachowaj podpis `Local Self-Signed`. Od niego zależą zgody macOS na Dostępność (wysyłanie zdarzeń) i Nagrywanie ekranu. Budowanie i instalacja wywołują `scripts/cert.sh`, który w razie potrzeby tworzy certyfikat w pęku kluczy. Zostaw `/usr/bin/openssl` ze względu na zgodność PKCS#12 z `security import`.
- Algorytm sprawdzaj na syntetycznych klatkach w `Tests/StitcherTests.swift` (Swift Testing). Po zmianie dopasowania dodaj przypadek regresji.
- Interfejs sprawdza ręcznie użytkownik. Nie steruj aplikacją przez Computer Use. Wskaż, które scenariusze wymagają sprawdzenia na Macu. Autostart sprawdzaj na kopii w `/Applications`, bo `SMAppService.mainApp` rejestruje uruchomioną kopię.

## Konwencje i ochrona danych

W Swift stosuj cztery spacje, nazwy typów w `UpperCamelCase` i metod w `lowerCamelCase`. Zachowaj przeliczenie punktów na piksele, marginesy i czasy oczekiwania dobrane dla Safari. Po anulowaniu przywróć fokus i kursor.

Przy braku przewinięcia zachowaj schowek. Przy błędzie zapisu zachowaj wynik w schowku. Pliki diagnostyczne `previous.png` i `failed.png` zawierają pełne okna, także poza kadrem. Traktuj je jako prywatne.

## Commity i pull requesty

W historii przeważają angielskie opisy z prefiksem, np. `fix: match past autoplaying videos`. W PR podaj wynik testów i scenariusze wymagające sprawdzenia na Macu. Nie dołączaj prywatnych zrzutów.
