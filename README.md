# ScrollCapture

ScrollCapture działa na pasku menu macOS. Aplikacja przewija zawartość okna i łączy kolejne zrzuty w jeden obraz PNG.

1. Naciśnij **⌃⌥⌘S**.
2. Zaznacz obszar myszą. Aby objąć cały przewijany obszar pod kursorem, naciśnij **Spację**. Aby anulować wybór, naciśnij **Esc**.
3. Poczekaj na zakończenie przewijania. Aby zakończyć wcześniej i zachować już połączony fragment, ponownie naciśnij **⌃⌥⌘S**.

Domyślnie ScrollCapture kopiuje obraz do schowka. Po włączeniu opcji **Zapisuj do pliku** w menu aplikacji ScrollCapture zapisuje obraz w folderze zrzutów ekranu macOS (domyślnie na biurku). Jeśli zapis się nie powiedzie, aplikacja kopiuje obraz do schowka.

**Prywatność.** Jeśli aplikacja nie może dopasować klatek, zapisuje obrazy diagnostyczne `previous.png` i `failed.png` w `~/Library/Caches/com.mirek.scrollcapture/`. Mogą zawierać całe okno, także poza zaznaczonym obszarem.

## Wymagania

- macOS 27 na Macu z procesorem Apple
- Xcode
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (instalacja przez Homebrew poleceniem `brew install xcodegen`)

## Budowanie i instalacja

1. Sklonuj repozytorium i przejdź do jego katalogu.

   ```bash
   git clone https://github.com/ethantiv/scroll-capture.git
   cd scroll-capture
   ```

2. Zbuduj wersję Release i zainstaluj ją w `/Applications`. Skrypt zastępuje poprzednią kopię `/Applications/ScrollCapture.app` i uruchamia aplikację.

   ```bash
   scripts/install.sh
   ```

   Jeśli w pęku kluczy logowania brakuje certyfikatu `Local Self-Signed`, skrypt go tworzy. macOS może poprosić o hasło, aby oznaczyć certyfikat jako zaufany. Dzięki podpisywaniu kolejnych wersji tym samym certyfikatem system zachowuje uprawnienia aplikacji.

3. Przy pierwszym zrzucie wybierz **Ustawienia systemowe > Prywatność i ochrona**. Przyznaj aplikacji oba uprawnienia.

   - **Dostępność** umożliwia przewijanie okna.
   - **Nagrywanie ekranu** umożliwia wykonywanie zrzutów okna.

## Inne skrypty

| Skrypt | Działanie |
|---|---|
| `scripts/build.sh` | Buduje wersję Debug |
| `scripts/run.sh` | Buduje wersję Debug i uruchamia ją zamiast poprzedniej |
| `scripts/test.sh` | Uruchamia testy. Jeśli nie masz certyfikatu, użyj opcji `--adhoc`. |
