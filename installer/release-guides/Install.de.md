# Gothic Remake VR 0.3.501 · Installation

[English](Install.md) · [Русский](Install.ru.md) · **Deutsch** · [Polski](Install.pl.md) · [Español](Install.es.md) · [Français](Install.fr.md) · [Italiano](Install.it.md) · [Português (Brasil)](Install.pt-BR.md) · [简体中文](Install.zh-CN.md) · [日本語](Install.ja.md)

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> Sichere deine Spielstände. Hat sich beim Laden nur die Version von **GothicVRBridge** geändert, wähle **Continue anyway** (trotzdem fortfahren), um das Update zu behalten. Prüfe fehlende Mods zuerst. Speichere anschließend in einem neuen Slot.

**Update von 0.3.500** · Wähle im Launcher „Nach Updates suchen“ → „Version 0.3.501 auf GitHub öffnen“. Beende Gothic, entpacke das Windows-Archiv vollständig in einen neuen Ordner und starte **Setup.exe**. Verwende danach die Verknüpfung **GothicVR 0.3.501**.

Schließe den alten Launcher. Vorbereitete Ressourcen aus 0.3.500 kannst du erneut auswählen. Kalibrierung, Tastenbelegung und VR-Laufzeit bleiben erhalten. Setup und die Menüs der Mod unterstützen Deutsch, Englisch, Russisch, Polnisch und Spanisch.

1. Installiere die Steam-Version von Gothic 1 Remake für Windows x64, **Build106_CL176207**. Starte das Spiel einmal und beende es. Unter **Verwalten → Lokale Dateien durchsuchen** öffnet Steam den Ordner mit **G1R**.

2. Entpacke **GothicVR-0.3.501-Setup-Win64.zip** vollständig in einen beschreibbaren Ordner. Lass **Setup.exe**, **GothicVR.exe**, **AssetTools/** und die Anleitungen beieinander.

3. Für abtrennbare Modellteile, Materialien, Staffeleien, Maltexturen, die Windkorrektur und Berührungsgeräusche der Hände starte zuerst **AssetTools/Prepare-PlayerAssets.cmd**. Wähle deine installierte Spielkopie. Das Werkzeug liest deren Dateien und lädt die vorgesehenen Versionen seiner Werkzeuge und Abhängigkeiten herunter. Merke dir den ausgegebenen Zielordner. Über Setup kannst du diese Inhalte auch später ergänzen.

4. Starte **Setup.exe**. Wähle oben die Sprache, prüfe den Spielpfad und gib bei den optionalen Ressourcen den erzeugten Ausgabeordner an. Klicke auf **Installieren**. Setup prüft den UEVR-Download aus praydogs offizieller Veröffentlichung und gewinnt fünf Lautenstücke aus dem Spiel. Zusätzliche Sprachaufnahmen erfordern passende vorhandene lokale Dateien. Bei erneuter Installation bleiben Kalibrierung und Tastenbelegung erhalten.

5. Verbinde Headset und beide Controller. Wähle unter **VR-Laufzeit…** entweder **OpenXR** (aktiver Anbieter auf dem PC) oder **OpenVR (SteamVR)** und speichere. Starte für OpenVR zuerst SteamVR. Die Wahl gilt ab dem nächsten Gothic-Start und bleibt bei Neuinstallation erhalten. Mit der Option für die bestehende UEVR-Auswahl übernimmt wieder UEVR. Die Auswahl ist auch im Startmenü erreichbar.

6. Wähle **In VR spielen**. Aktiviere **GothicVRBridge**, falls das Spiel eine Modliste zeigt. Drücke im Hauptmenü den rechten Stick, um in den VR-Einstellungen die Arme zu kalibrieren. Drücke im Spiel **Y** und greife oben nach dem Rucksack. In Menüs führt **X** zurück, in der Spielwelt zieht die Taste standardmäßig die Waffe oder steckt sie weg.

Wenn der UEVR-Download fehlschlägt, lege die originale **uevr.zip** aus der angegebenen offiziellen Veröffentlichung neben Setup.exe und wiederhole die Installation. Setup prüft die SHA-256-Summe. [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d)

[Steuerung](Controls.de.md) · [README](README.de.md)

Anunnak & Codex
