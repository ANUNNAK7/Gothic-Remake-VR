# Gothic Remake VR 0.3.501 · Instalacja i aktualizacja

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · **Polski** · [Español](Install.es.md) · [Français](Install.fr.md) · [Italiano](Install.it.md) · [Português (Brasil)](Install.pt-BR.md) · [简体中文](Install.zh-CN.md) · [日本語](Install.ja.md)

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> Zrób kopię zapisów gry. Jeśli przy wczytywaniu zapisu jedyną zmianą jest wersja **GothicVRBridge**, wybierz **Continue anyway** (kontynuuj mimo to), by zachować aktualizację. Jeśli brakuje innych modów, sprawdź je przed kontynuacją. Zapisz grę w nowym slocie.

[O modyfikacji](README.pl.md) · [Sterowanie na goglach Quest](Controls.pl.md)

## Aktualizacja z 0.3.500

W starym launcherze kliknij **Sprawdź aktualizacje**. Gdy pojawi się nowa wersja, wybierz **Otwórz wersję 0.3.501 w serwisie GitHub**. Przycisk otwiera stronę wydania. W sekcji **Assets** pobierz `GothicVR-0.3.501-Setup-Win64.zip` i zainstaluj aktualizację z nowego archiwum za pomocą **Setup.exe**.

Zrób kopię zapisów stanu gry i całkowicie zamknij Gothic. Możesz ponownie wybrać folder opcjonalnych zasobów przygotowany dla wersji 0.3.500. Po aktualizacji uruchamiaj grę skrótem z numerem **0.3.501**.

## Przygotowanie plików

1. Na komputerze z systemem Windows x64 zainstaluj Gothic 1 Remake ze Steam w wersji **Build106_CL176207**. Włącz grę raz w zwykłym trybie i zamknij ją. W bibliotece Steam kliknij grę prawym przyciskiem myszy i wybierz **Zarządzaj → Przeglądaj pliki lokalne**. Instalatorowi podaj ścieżkę do otwartego folderu, który zawiera podfolder `G1R`.
2. Pobierz [GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) i rozpakuj całość do nowego folderu z prawem zapisu. Zachowaj układ plików **Setup.exe**, **GothicVR.exe**, folderu **AssetTools/** i poradników.
3. **Jeśli po raz pierwszy przygotowujesz opcjonalne zasoby**, uruchom `AssetTools/Prepare-PlayerAssets.cmd` i wskaż swoją instalację gry. Skrypt pobierze i sprawdzi potrzebne narzędzia, a następnie odczyta dane z lokalnej kopii gry. Zapisz ścieżkę wyświetloną po zakończeniu. Domyślnie jest to folder `GothicVR-0.3.501-Assets` w Dokumentach. Modele twarzy i odłączanych części ciała, przybory malarskie, dźwięki kontaktu dłoni i poprawkę wiatru możesz też dodać później przez ponowne uruchomienie instalatora.

## Instalacja i pierwsze uruchomienie

1. Uruchom **Setup.exe**. U góry wybierz język interfejsu i sprawdź ścieżkę do gry. Jeśli masz już przygotowane zasoby, wskaż je w polu **Folder opcjonalnych zasobów**. Kliknij **Zainstaluj**. Instalator sprawdza pakiet UEVR z oficjalnego wydania praydoga i wyodrębnia z gry pięć utworów na lutnię. Dodatkowe kwestie głosowe wymagają odpowiednich plików na dysku. Ponowna instalacja zachowuje kalibrację i przypisania przycisków.
2. Podłącz gogle Quest do komputera i włącz oba kontrolery. Otwórz **Tryb VR…**, wybierz **OpenXR** z aktywnym na komputerze środowiskiem lub **OpenVR (SteamVR)** i zapisz wybór. W przypadku OpenVR najpierw uruchom SteamVR.
3. Kliknij **Graj w VR**. Jeżeli Gothic wyświetli listę modyfikacji, włącz **GothicVRBridge**. Następnym razem użyj **GothicVR.exe** lub skrótu w wersji 0.3.501.
4. W menu głównym wciśnij prawy drążek (**R3**). W **Ustawienia VR → Tryb gry** wybierz grę na stojąco lub na siedząco. W wierszu **Autokalibracja rąk** naciśnij **A**, popatrz przed siebie i przez sekundę trzymaj ręce rozłożone na boki na wysokości barków. Wczytaj zapis. W domyślnym schemacie **2 · Akrobatyka** naciśnij **Y** i chwyć torbę u góry lewego koła. Wskaż przedmiot prawą ręką, wybierz go prawym spustem i wróć przez **X**.

Wybór środowiska VR dotyczy tylko Gothic. Obowiązuje od kolejnego uruchomienia gry i pozostaje zapisany przy ponownej instalacji. Okno wyboru możesz otworzyć też z menu Start w Windows. Aby przywrócić ustawienie z UEVR, wybierz opcję użycia bieżącego wyboru UEVR.

## Jeśli coś nie działa

- Gdy pobieranie UEVR się nie powiedzie, pobierz oryginalny plik `uevr.zip` z [oficjalnego wydania UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d). Umieść archiwum bez rozpakowywania obok **Setup.exe** i ponownie kliknij **Zainstaluj**. Instalator sprawdzi sumę SHA-256.
- Jeśli w goglach jest dźwięk bez obrazu, sprawdź połączenie z komputerem, wybrany tryb VR i stan OpenXR albo SteamVR. Ponownie uruchom grę przez launcher. Aby naprawić pliki lub różnice w cieniach między oczami, całkowicie zamknij Gothic i powtórz instalację.
- Zmianę schematu, ustawianie widoku i przywracanie kursora opisuje [poradnik sterowania](Controls.pl.md).

Anunnak & Codex
