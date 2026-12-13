# Gothic Remake VR 0.3.4 · Instalacja

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md)

To wydanie następuje po **0.3.374**. Rozpakuj całe archiwum ZIP i ponownie uruchom **AssetTools/Prepare-PlayerAssets.cmd** dla własnej instalacji Steam Build106. Wybierz nowy folder wynikowy w **Setup.exe**. Przed aktualizacją zrób kopię zapisów gry.

1. Zainstaluj Gothic 1 Remake ze Steam na Windows x64, **Build106_CL176207**. Uruchom grę raz i zamknij ją. W Steam opcja **Zarządzaj → Przeglądaj pliki lokalne** otwiera folder zawierający **G1R**.

2. Rozpakuj całe **GothicVR-0.3.4-Setup-Win64.zip** do folderu z prawem zapisu. Zostaw razem **Setup.exe**, **GothicVR.exe**, **AssetTools/** i poradniki.

3. Aby przygotować odłączane części modeli, materiały, poprawkę wiatru i odgłosy kontaktu dłoni, uruchom najpierw **AssetTools/Prepare-PlayerAssets.cmd**. Wskaż zainstalowaną grę. Narzędzie czyta jej pliki i pobiera wymagane wersje narzędzi oraz zależności. Zachowaj folder wynikowy podany na końcu. Te zasoby można dodać później, ponownie uruchamiając instalator.

4. Uruchom **Setup.exe**. U góry wybierz język, sprawdź ścieżkę gry i wskaż przygotowany folder jako źródło dodatkowych zasobów. Kliknij **Zainstaluj**. Instalator sprawdza pobrane oficjalne wydanie UEVR autora praydog i wyodrębnia pięć nagrań lutni z gry. Dodatkowe kwestie głosowe wymagają zgodnych plików z wcześniejszej instalacji lokalnej. Ponowna instalacja zachowuje kalibrację i przypisania kontrolerów.

5. Podłącz gogle i oba kontrolery. Otwórz **Tryb VR…**, wybierz **OpenXR** (aktywny dostawca na komputerze) lub **OpenVR (SteamVR)** i zapisz. Dla OpenVR uruchom SteamVR. Wybór obowiązuje od następnego uruchomienia Gothic i przetrwa ponowną instalację. Opcja zachowania dotychczasowego wyboru UEVR oddaje sterowanie UEVR. Selektor znajdziesz również w menu Start.

6. Kliknij **Graj w VR**. Przy kolejnych uruchomieniach używaj **GothicVR.exe** lub skrótu GothicVR. Jeśli gra pokaże listę modów, włącz **GothicVRBridge**. Wczytaj zapis, otwórz torbę przyciskiem **X**, wskaż przedmiot i naciśnij prawy spust. Zamknij przyciskiem **X**. Naciśnij **Y**, a potem prawy drążek, aby ustawić wysokość oczu i wycentrować widok.

Jeśli pobranie UEVR się nie uda, umieść oryginalny plik **uevr.zip** ze wskazanego oficjalnego wydania obok Setup.exe i ponów instalację. Instalator sprawdzi SHA-256. [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d)

[Sterowanie](Controls.pl.md) · [README](README.pl.md)

Anunnak & Codex
