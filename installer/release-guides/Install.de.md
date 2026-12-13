# Gothic Remake VR 0.3.4 · Installation

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md)

Diese Version folgt auf **0.3.374**. Entpacke die ganze ZIP-Datei und starte **AssetTools/Prepare-PlayerAssets.cmd** für deine Steam-Installation von Build106 erneut. Wähle den neuen Ausgabeordner in **Setup.exe**. Sichere vor dem Update die Spielstände.

1. Installiere die Steam-Version von Gothic 1 Remake für Windows x64, **Build106_CL176207**. Starte das Spiel einmal und beende es. Unter **Verwalten → Lokale Dateien durchsuchen** öffnet Steam den Ordner mit **G1R**.

2. Entpacke **GothicVR-0.3.4-Setup-Win64.zip** vollständig in einen beschreibbaren Ordner. Lass **Setup.exe**, **GothicVR.exe**, **AssetTools/** und die Anleitungen beieinander.

3. Für abtrennbare Modellteile, Materialien, die Windkorrektur und Berührungsgeräusche der Hände starte zuerst **AssetTools/Prepare-PlayerAssets.cmd**. Wähle deine installierte Spielkopie. Das Werkzeug liest deren Dateien und lädt die vorgesehenen Versionen seiner Werkzeuge und Abhängigkeiten herunter. Merke dir den ausgegebenen Zielordner. Über Setup kannst du diese Inhalte auch später ergänzen.

4. Starte **Setup.exe**. Wähle oben die Sprache, prüfe den Spielpfad und gib bei den optionalen Ressourcen den erzeugten Ausgabeordner an. Klicke auf **Installieren**. Setup prüft den UEVR-Download aus praydogs offizieller Veröffentlichung und gewinnt fünf Lautenstücke aus dem Spiel. Zusätzliche Sprachaufnahmen erfordern passende vorhandene lokale Dateien. Bei erneuter Installation bleiben Kalibrierung und Tastenbelegung erhalten.

5. Verbinde Headset und beide Controller. Wähle unter **VR-Laufzeit…** entweder **OpenXR** (aktiver Anbieter auf dem PC) oder **OpenVR (SteamVR)** und speichere. Starte für OpenVR zuerst SteamVR. Die Wahl gilt ab dem nächsten Gothic-Start und bleibt bei Neuinstallation erhalten. Mit der Option für die bestehende UEVR-Auswahl übernimmt wieder UEVR. Die Auswahl ist auch im Startmenü erreichbar.

6. Klicke auf **In VR spielen**. Nutze später **GothicVR.exe** oder die GothicVR-Verknüpfung. Aktiviere **GothicVRBridge**, falls Gothic die Modliste öffnet. Lade einen Spielstand, öffne mit **X** die Tasche und wähle mit dem rechten Abzug einen Gegenstand. Schließe mit **X**. Über **Y** und einen Druck auf den rechten Stick erreichst du Augenhöhe und Zentrierung.

Wenn der UEVR-Download fehlschlägt, lege die originale **uevr.zip** aus der angegebenen offiziellen Veröffentlichung neben Setup.exe und wiederhole die Installation. Setup prüft die SHA-256-Summe. [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d)

[Steuerung](Controls.de.md) · [README](README.de.md)

Anunnak & Codex
