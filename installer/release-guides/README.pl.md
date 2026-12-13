# Gothic Remake VR 0.3.4

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md)

**Ustawienia VR, malowanie i interakcje**

W menu głównym lub podczas pauzy naciśnij **R3**. Wybierz grę na stojąco lub siedząco. Uruchom automatyczną kalibrację przyciskiem **A**, patrz przed siebie i przez sekundę trzymaj ręce rozłożone na wysokości barków. Gra zapisze oszacowaną długość każdej ręki. Przed zakończeniem możesz anulować przyciskiem **X**. Każdy tryb ma osobną wysokość oczu. Siedząc, wychyl prawy drążek w dół, żeby kucnąć i sięgnąć podłogi. Powtórz, aby wstać. To samo menu zawiera statystyki wydajności i profile grafiki.

Menu gotowania pokazuje składniki, ilość i postęp. Przy patelni i kotle samodzielnie sterujesz rękami. Ulepszono walkę wręcz, twarze i zęby oraz ograniczono powtarzanie obliczeń kolizji. W programie startowym można sprawdzić aktualizacje i otworzyć GitHub lub Discord.

Gothic Remake VR pozwala grać w wersję Steam za pomocą gogli PCVR. Widzisz ciało, dłonie, rękawy i cienie bohatera. Quest 3 z kontrolerami Touch Plus działa przez OpenXR i OpenVR (SteamVR). Menu automatycznie używa **języka tekstu Gothic**: polskiego, angielskiego, rosyjskiego, niemieckiego lub hiszpańskiego. Dubbing wybiera się osobno.

Potrzebujesz Windows x64 oraz Steam **Build106_CL176207**. Rozpakuj całe archiwum gracza. Aby przygotować części modeli, odgłosy kontaktu i poprawkę wiatru, uruchom najpierw **AssetTools/Prepare-PlayerAssets.cmd** i wskaż swoją grę. Otwórz **Setup.exe**, wybierz przygotowany folder, jeśli go utworzono, i zainstaluj mod. Podłącz gogle i kontrolery, wybierz tryb VR i uruchom grę. Następnym razem użyj **GothicVR.exe** lub zainstalowanego skrótu. [Instalacja](Install.pl.md)

## Pierwsze kroki

Otwórz torbę przyciskiem **X** i wskaż przedmiot prawym kontrolerem. Promień i wybór mają wspólny kierunek. Prawy spust wybiera, **A** używa, **B** wyrzuca jedną dozwoloną sztukę, **X** cofa. Przy ponownym otwarciu szybkich pól brakujące ikony są przywracane. Lutnię, fajkę wodną lub śpiwór można przypisać nawet przy ośmiu zajętych polach.

Chwytaj przedmioty, rzucaj nimi, łap je i chowaj przy piersi. Wspinaj się, pływaj, blokuj ciosy, naciągaj łuk i kuszę oraz rzucaj zaklęcia z dłoni. Ze środka koła B wyjmiesz mapę do rysowania i wymazywania. Gotuj, przyrządzaj mikstury, graj na lutni i rozmawiaj. Czerwona nazwa oznacza cudzą własność; świadek może dostrzec kradzież już przy chwyceniu. [Sterowanie](Controls.pl.md)

## Ustawienia i rozwiązywanie problemów

Naciśnij **Y**, a potem prawy drążek. Ustaw wysokość oczu w centymetrach, wycentruj widok, zmień próg obrotu tułowia lub przywróć kalibrację. Profile grafiki obejmują ustawienia gry, Optimizer, Optimizer + DLSS 58% i Optimizer + DLSS 50%. Dwa ostatnie wymagają aktywnego DLSS i stałej rozdzielczości. Ręczna kombinacja jest wyświetlana jako własna. Rozdzielczość SteamVR i Cheeky ustawia się osobno. Porównuj tę samą scenę na swoim komputerze.

Jeśli w goglach jest dźwięk bez obrazu, sprawdź połączenie, wybrany tryb i aktywnego dostawcę OpenXR lub SteamVR. Następnie uruchom grę ponownie przez program startowy. Jeśli kursor stanie, otwórz **Insert → LuaLoader → Script UI**, zrestartuj kursor menu, poczekaj na gotowość, zamknij nakładkę i kliknij okno Gothic. Jeśli instalator nie znajduje gry, wybierz folder Steam zawierający G1R. Aby naprawić pliki lub cienie stereo, zamknij Gothic i uruchom instalator ponownie.

Nieoficjalny mod fanowski autorstwa **Anunnak & Codex**. Oryginalny kod ma licencję MIT. Wydanie zawiera archiwum źródeł i informacje o komponentach zewnętrznych. [UEVR](https://github.com/praydog/UEVR)
