# Gothic Remake VR 0.3.501 · Installazione e aggiornamento

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md) · [Français](Install.fr.md) · **Italiano** · [Português (Brasil)](Install.pt-BR.md) · [简体中文](Install.zh-CN.md) · [日本語](Install.ja.md)

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> Fai una copia dei salvataggi. Se al caricamento è cambiata solo la versione di **GothicVRBridge**, scegli **Continue anyway** (continua comunque) per mantenere l’aggiornamento. Se mancano altre mod, controllale prima di continuare. Salva in un nuovo slot.

[Comandi](Controls.it.md) · [Guida al gioco](README.it.md)

Servono **Gothic 1 Remake** per Windows x64 su Steam, versione **Build106_CL176207**, un visore collegato al PC e due controller. OpenXR e OpenVR (SteamVR) supportano entrambe le mani. I nomi inglesi riportati qui corrispondono alle opzioni dell’interfaccia in inglese.

## Aggiornamento dalla versione 0.3.500

Nel vecchio launcher fai clic su **Check for updates** e poi su **Open release 0.3.501 on GitHub**. Il collegamento apre la pagina da cui scaricare l’aggiornamento. Fai una copia dei salvataggi e chiudi del tutto Gothic. Segui i passaggi qui sotto. Puoi riutilizzare le risorse preparate per la 0.3.500. La reinstallazione conserva calibrazione, assegnazioni dei controller e scelta del runtime VR per Gothic.

## Installazione

1. Alla prima installazione, avvia Gothic una volta da Steam e chiudilo. Nella libreria scegli **Gestisci → Sfoglia i file locali**. Copia il percorso della cartella che contiene `G1R`.
2. Scarica [GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) ed estrai **tutto l’archivio** in una cartella con permessi di scrittura. Lascia insieme `Setup.exe`, `GothicVR.exe`, la cartella `AssetTools` e le guide.
3. **Risorse facoltative.** Per aggiungere volti dettagliati, parti separabili, materiali per la pittura, suoni degli impatti delle mani e correzione del vento, esegui `AssetTools/Prepare-PlayerAssets.cmd`. Incolla il percorso del punto 1. Lo strumento scarica e verifica le dipendenze, poi legge i file della tua copia del gioco. La cartella di destinazione predefinita è `Documenti/GothicVR-0.3.501-Assets`. Puoi aggiungere le risorse anche in un secondo momento ripetendo l’installazione.
4. Avvia `Setup.exe`. Scegli la lingua in alto, controlla il percorso del gioco e, se disponibile, indica la cartella preparata in **Optional assets folder**. Fai clic su **Install**. Il programma scarica e verifica UEVR di praydog ed estrae cinque brani per liuto dal gioco. Le battute vocali facoltative richiedono file compatibili di una precedente installazione locale.
5. Collega il visore e i due controller. In **VR runtime…** scegli **OpenXR** per usare il runtime OpenXR attivo sul PC oppure **OpenVR** per SteamVR. In quest’ultimo caso avvia SteamVR prima di giocare. Salva la scelta. Avrà effetto al prossimo avvio di Gothic. Per lasciare la scelta a UEVR, seleziona la configurazione esistente di UEVR.
6. Premi **Play in VR**. Se Gothic mostra l’elenco delle mod, attiva **GothicVRBridge**. Per gli avvii successivi usa `GothicVR.exe` o il collegamento della versione **0.3.501**.

## Prima partita

Nel menu principale premi la levetta destra (**R3**). Scegli **Standing** (in piedi) o **Seated** (da seduto), poi avvia **Auto-calibrate arms** con **A**. Guarda avanti e allarga le braccia all’altezza delle spalle per un secondo. Con **2 · Acrobatics** apri la ruota **Y** e premi il pulsante di presa sulla borsa in alto. **X** chiude l’inventario. La pausa si trova in basso a destra sulla stessa ruota.

Se il download di UEVR non riesce, metti l’archivio originale `uevr.zip` di [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d) accanto a `Setup.exe` senza estrarlo. Ripeti l’installazione. Il programma verifica l’hash SHA-256.
