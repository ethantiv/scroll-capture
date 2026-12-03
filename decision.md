# Zapisy decyzji

Nieoczywiste decyzje dotyczące kodu, przeniesione z komentarzy. Wpisy są pogrupowane według plików.

### `Sources/RegionPicker.swift`

- **`RegionPicker`** – Wybór obszaru jest wzorowany na Shottr: przyciemniona nakładka z krzyżykiem na ekranie pod myszą, a przeciągnięcie wybiera część obszaru przewijania.
- **`previousApp`** – Nakładka aktywuje tę aplikację typu agent, żeby odbierać Space i Esc, a po zakończeniu fokus wraca do poprzedniej aplikacji.
- **`pick()`** – Zwracany prostokąt jest w globalnych punktach z początkiem w lewym górnym rogu (przestrzeń CGWindowList), `nil` oznacza Space, a Esc rzuca `CancellationError`.
- **`finish(_:)`** – Krzyżyk jest ustawiany ręcznie, więc nic go nie resetuje, dopóki mysz nie wjedzie nad inną aplikację (po Esc kursor stoi w miejscu), dlatego kursor trzeba przywrócić jawnie.
- **`globalRect(_:)`** – Konwersja prostokąta okna na globalne punkty z początkiem w lewym górnym rogu odwraca oś y wokół górnej krawędzi głównego ekranu.
- **`SelectionView.updateTrackingAreas()`** – Cursor rects działają tylko w oknie key aktywnej aplikacji, a ten tracking area ustawia krzyżyk niezależnie od tego.

### `Sources/ScrollCaptureApp.swift`

- **`ScrollCaptureApp.body`** – Space bierze okno pod kursorem, a kliknięcie menu zostawia kursor nad menu, dlatego zrzut startuje wyłącznie skrótem klawiszowym.
- **`AppDelegate.launchAtLogin`** – Pole odzwierciedla `SMAppService`, który sam nie jest obserwowalny; stan `.requiresApproval` liczy się jako włączony, tak jak w Glosso.
- **`AppDelegate.trigger()`** – Ponowne naciśnięcie skrótu, kliknięcie lub klawisz w trakcie zrzutu zatrzymuje go, a zrzut zachowuje to, co już zszył.
- **`AppDelegate.trigger()` (monitor zdarzeń)** – Monitor działa jak ten w Shottr: gdy użytkownik chwyci mysz, walczyłby z ruchami kursora; własne zdarzenia aplikacji to tylko ruchy i przewijania.
- **`AppDelegate.trigger()` (moment instalacji monitora)** – Monitor jest instalowany po wyborze obszaru, bo gdy aplikacja nakładki nie jest aktywna, monitor widziałby kliknięcie rozpoczynające przeciągnięcie.
- **`AppDelegate.trigger()` (powtórzenia klawisza)** – Odfiltrowywane są powtórzenia Space, który zakończył wybór i jest wciąż wciśnięty; `isARepeat` rzuca wyjątek dla zdarzeń myszy, więc sprawdzenie dotyczy tylko `.keyDown`.
- **`AppDelegate.deliver(_:)`** – Nieudany zapis pliku (np. folder na odłączonym dysku) wraca do schowka zamiast gubić zrzut.
- **`AppDelegate.permissionsGranted()`** – Dostępność (Accessibility) wysyła zdarzenia przewijania, a Nagrywanie ekranu (Screen Recording) robi zrzuty.
- **`GlobalHotkey`** – Skrót Carbon nie wymaga uprawnień i pochłania kombinację, w przeciwieństwie do globalnego monitora NSEvent.
- **`GlobalHotkey.register(keyCode:modifiers:action:)`** – Skrót pozostaje zarejestrowany do zakończenia aplikacji, a funkcja zwraca false, gdy system odrzuci kombinację.

### `Sources/ScrollCapturer.swift`

- **`ScrollCapturer`** – Wzorzec działania jest taki jak w Shottr: `CGEventCreateScrollWheelEvent2` + `CGEventPost`, a potem porównanie kolejnych zrzutów.
- **`maxHeight`** – 20 000 px to domyślna wartość z Shottr; końcowy obraz jest kopiowany kilka razy, więc 40 000 px zajmowało szczytowo ok. 2 GB.
- **`settleDelay`** – Opóźnienie pozwala aplikacjom z płynnym przewijaniem dokończyć ruch i odmalowanie przed następnym zrzutem.
- **`capture(region:)`** – `region` jest w globalnych punktach z początkiem w lewym górnym rogu i zawęża zrzut do wskazanej części obszaru przewijania; `nil` bierze obszar pod kursorem.
- **`capture(region:)` (punkt odniesienia)** – Okno i obszar przewijania są wyszukiwane i przewijane w środku regionu.
- **`capture(region:)` (obszar przewijania)** – Brany jest tylko widok przewijany (strona Safari bez paska narzędzi i kart), w pikselach zrzuconego obrazu.
- **`capture(region:)` (obszar AX poza oknem)** – Obszar AX poza wybranym oknem (pływający panel na wierzchu) daje po przecięciu null, wtedy następuje powrót do okna.
- **`capture(region:)` (krok `step`)** – Krok to jedna trzecia wysokości zrzutu, tak jak limit w Shottr: dwie trzecie każdej klatki pokrywa się z poprzednią.
- **`capture(region:)` (parkowanie kursora)** – Jak w Shottr kursor stoi nad oknem tylko w czasie przewijania, a przy każdym zrzucie jest odstawiany gdzie indziej, żeby efekty hover (podświetlone wiersze, podpowiedzi, poszerzony suwak) nie różniły się między klatkami.
- **`capture(region:)` (przycięcie `trim`)** – Zaokrąglone dolne rogi okna są przezroczyste, więc każdy doklejany pasek miałby wcięcie po obu stronach.
- **`capture(region:)` (przycięcie `trim`, suwak)** – Przycięcie o promień rogu usuwa też nakładkowy suwak przy prawej krawędzi.
- **`capture(region:)` (przycięcie `trim`, limit)** – Wartość jest ograniczona, bo okno półprzezroczyste (np. przezroczysty terminal) nie ma żadnego nieprzezroczystego piksela w dolnym wierszu.
- **`capture(region:)` (anulowanie)** – Anulowanie (skrót, kliknięcie, klawisz) kończy zrzut jak przerwanie w Shottr i zachowuje to, co zszyte.
- **`capture(region:)` (pauza przed przewinięciem)** – Shottr też czeka między ruchem kursora a przewijaniem, bo zaraz po ruchu zdarzenia były gubione (stąd 80 ms).
- **`capture(region:)` (ponowne próby `retries`)** – Shottr też toleruje nieudane dopasowania (jego `nilShifts`): wideo, spinner lub doczytywany blok mogą się jeszcze zmieniać, więc przed poddaniem się trzeba spojrzeć ponownie.
- **`capture(region:)` (`stillSteps`)** – Strona, która się ładuje lub odmalowuje, może stać nieruchomo przez jeden krok; dwa z rzędu oznaczają koniec.
- **`capture(region:)` (blok `catch`)** – Przerwanie albo błąd zrzutu w trakcie (okno zamknięte lub poza ekranem) zachowuje to, co zszyte.
- **`capture(region:)` (nic nie zszyto)** – Gdy nic jeszcze nie zszyto, samo zdjęcie okna nie jest warte nadpisania schowka, więc błąd jest rzucany dalej.
- **`capture(region:)` (`notScrolled`)** – Odpowiada komunikatowi Shottr „wasn't able to scroll”: zwykły zrzut okna z dźwiękiem sukcesu ukryłby problem.
- **`waitForModifierRelease()`** – ⌃⌥⌘ skrótu przyczepiłyby się do pierwszych zdarzeń przewijania i zamieniły je w zoom lub inne gesty.
- **`moveCursor(to:)`** – Trzeba wysłać prawdziwe zdarzenie mouse-moved, a nie `CGWarpMouseCursorPosition`: warp nie wysyła aplikacjom ruchu, więc Safari zachowywał stan hover i ignorował kolejne zdarzenia przewijania.
- **`parkingSpot(outside:)`** – Shottr parkuje kursor przy prawej krawędzi głównego ekranu, 100 pt w dół; gdy okno zakrywa to miejsce, używana jest lewa krawędź.
- **`windowFilter(at:)`** – Brane jest najwyższe zwykłe okno pod `point` (globalnie, początek w lewym górnym rogu) i jego granice. CGWindowList jest uporządkowana od przodu do tyłu, a SCShareableContent nie.
- **`scroll(by:at:)`** – Strumień małych zdarzeń w pikselach naśladuje mysz z płynnym przewijaniem, bo aplikacje nie stosują wiarygodnie jednej ogromnej syntetycznej delty.
- **`scroll(by:at:)` (jednostki)** – Delty pikselowe są w punktach, więc oczekiwane przesunięcie jest znane; wartość ujemna oznacza przewijanie w dół, a zdarzenia syntetyczne pomijają odwrócenie „natural scrolling”.
- **`scroll(by:at:)` (źródło zdarzeń)** – Źródło ze stanem prywatnym trzyma stan modyfikatorów klawiatury poza zdarzeniami.

### `Sources/Stitcher.swift`

- **`Frame`** – Surowe piksele RGBA, wiersz 0 jest na górze.
- **`Stitcher`** – Shottr robi inaczej: układa paski według zleconego kroku i wyrównuje tylko ostatnią klatkę, a ten zszywacz szuka przesunięcia między każdą parą klatek.
- **`Stitcher.strips`** – Każdy wiersz jest dopasowywany jako tyle pionowych pasków, żeby treść nieprzewijana ze stroną (przyklejony pasek boczny, nakładkowy suwak, animowana reklama) psuła tylko własne paski, a nie całe wiersze.
- **`Stitcher.band`** – Wiersze, które się przewijają (wszystko między statycznym nagłówkiem a stopką); puste do pierwszego ruchu.
- **`Stitcher.columns`** – Kolumny, które się przewijają (między statycznymi paskami bocznymi), wyznaczane razem z `band`. Paski dzielą tylko te kolumny: pasek obejmujący kolumnę x.com i jej pasek boczny nigdy się nie dopasowywał, bo pasek boczny się nie rusza, a wybrany region nie miał takich pasków.
- **`Stitcher.unmatched`** – Ostatnia klatka, która się nie dopasowała. Ponowna próba łapie tę samą pozycję przewijania, więc paski różniące się między dwiema klatkami to odtwarzane wideo lub animacja i są pomijane w dopasowaniu.
- **`Stitcher.stillColumns`** – Kolumny, których żaden krok nie zmienił: przyklejony pasek boczny (menu x.com). Doklejane wiersze dostają tam jednolite wypełnienie zamiast powtarzania dołu paska bocznego przy każdym kawałku.
- **`Stitcher.lastMatch`** – Diagnostyka ostatniego `append`: udział zmienionych pasków pasujących przy najlepszym przesunięciu oraz udział pasków, które się zmieniły.
- **`Stitcher.append(_:expectedShift:)`** – Zwraca przesunięcie w pikselach, 0 gdy nic się nie ruszyło (koniec strony), a `nil`, gdy klatki się nie dopasowują; `nil` zostawia zszyty obraz bez zmian.
- **`Stitcher.append(_:expectedShift:)` (ignorowanie animowanych)** – Dopasowanie z pominięciem animowanych pasków jest tylko rezerwą, bo klatka zrobiona, gdy strona jeszcze się ruszała, oznaczyłaby każdy pasek jako animowany.
- **`Stitcher.append(_:expectedShift:)` (wybór `band`)** – Pasmo jest zachowywane tylko z pary, która naprawdę się przesunęła: pasmo ustalone przez spinner lub zgubione przewinięcie zepsułoby każdy późniejszy krok.
- **`Stitcher.image()`** – Wypełnienie to najczęstszy kolor kolumny: tło paska bocznego albo linia obramowania biegnąca przez całą wysokość.
- **`Stitcher.hashes(_:)`** – Jeden hash na parę (wiersz pasma, pasek), w kolejności wierszami.
- **`Stitcher.columnChanged(_:_:x:width:rows:)`** – Kolumna jest zmieniona, gdy różni się co najmniej 5 wierszy z `rows`; mniej to szum antyaliasingu (ikony menu x.com różnią się między klatkami pojedynczymi pikselami).
- **`Stitcher.findShift(_:_:expected:ignoring:)`** – Szukane jest przesunięcie `dy` takie, że next[r] == prev[r + dy], oceniane udziałem pasujących pasków.
- **`Stitcher.findShift(_:_:expected:ignoring:)` (remisy)** – Pusta lub powtarzalna treść pasuje do wielu przesunięć równie dobrze, więc spośród najlepszych wybierane jest najbliższe temu, o ile przewinięto; strona nie rusza się dalej niż to (na końcu zatrzymuje się wcześniej).
- **`Stitcher.findShift(_:_:expected:ignoring:)` (oceniane paski)** – Oceniane są tylko paski zmienione między klatkami: statyczna tapeta, utknięta przyklejona kolumna lub puste marginesy pasują przy każdym przesunięciu i zagłuszyłyby treść, która faktycznie się przewinęła (strona, której kolumna treści zajmuje mniej niż pół szerokości, nigdy nie osiągała progu dla całej klatki). Paski oznaczone w `animated` też nie są oceniane.
- **`Frame.cornerRadius`** – Przezroczyste piksele na początku dolnego wiersza to promień zaokrąglonego rogu okna w pikselach.

### `Tests/StitcherTests.swift`

- **`StitcherTests.pageRow(_:_:)`** – Każdy wiersz strony jest unikalny jak prawdziwa treść, a nagłówek i stopka zostają w miejscu.
- **`StitcherTests.frame(offset:sidebarWidth:scroller:fixedBox:videoTime:)`** – Okno przewinięte do `offset`; opcje dodają rzeczy, które nie przewijają się ze stroną: statyczny pasek boczny (`sidebarWidth` kolumn po lewej), nakładkowy suwak (ostatnie 2 kolumny), którego kciuk podąża za offsetem, oraz stałe pole unoszące się nad środkiem treści. `videoTime` dodaje wideo przewijane ze stroną (wiersze strony 28..<70), które pokazuje inny obraz w każdej chwili.
- **`StitcherTests.offsets`** – Ostatni rzeczywisty offset jest obcięty do `pageHeight - viewport`.
- **`StitcherTests.ignoresContentThatDoesNotScroll`** – Przypadek x.com: przyklejony pasek boczny pokazuje się raz, potem jest jego tło zamiast jego dołu przy każdym kawałku.
- **`StitcherTests.narrowScrollingColumnStillMatches`** – Przypadek gry-online.pl: stała tapeta i przyklejona kolumna po lewej, a przewija się mniej niż połowa szerokości.
- **`StitcherTests.changedColumnsSkipStaticSidebar`** – Przypadek x.com: paski dzielą tylko kolumny, które się przewijają, a pasek boczny jest pominięty; zbyt wąski zakres wraca do całej szerokości.
- **`StitcherTests.frameSurvivesCGImageRoundTrip`** – `Frame(CGImage)` i `cgImage` muszą zgadzać się co do kolejności bajtów, a `cornerRadius` co do położenia kanału alfa.
- **`StitcherTests.playingVideoIsLeftOutOnRetry`** – Przypadek x.com: odtwarzane w nakładce wideo psuje większość pasków przy każdym przesunięciu, a samo ponawianie nigdy nie pomaga; każdy nieudany krok jest łapany ponownie w tym samym miejscu.
- **`StitcherTests.repetitiveContentPicksExpectedShift`** – Paski lub tabela równych wierszy pasują do wielu przesunięć równie dobrze, więc wybierane jest to najbliższe przewinięciu.

### `scripts/build.sh`

- **nagłówek skryptu** – Projekt jest generowany od nowa (`xcodegen generate`) przed budowaniem, żeby uwzględnić nowe pliki.

### `scripts/cert.sh`

- **nagłówek skryptu** – Uprawnienia TCC (Dostępność, Nagrywanie ekranu) są przypięte do tożsamości „Local Self-Signed”, więc przetrwają przebudowy.
- **tworzenie PKCS#12** – `/usr/bin/openssl` to LibreSSL: jego wyjście PKCS#12 przyjmuje `security import` (Homebrew OpenSSL 3 wymaga `-legacy`).

### `scripts/run.sh`

- **nagłówek skryptu** – Aplikacja żyje wyłącznie w pasku menu.

### `scripts/test.sh`

- **nagłówek skryptu** – `--adhoc` podpisuje ad hoc, więc certyfikat „Local Self-Signed” nie jest potrzebny; testy są offline.
