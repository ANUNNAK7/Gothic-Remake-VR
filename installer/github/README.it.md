# Gothic Remake VR 0.3.501 · Guida al gioco

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md) · [Français](README.fr.md) · **Italiano** · [Português (Brasil)](README.pt-BR.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md)

**[Scarica per Windows](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)** · [Codice sorgente](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Source.zip) · [Discord](https://discord.gg/gy4ZkfgCB) · [YouTube](https://www.youtube.com/@nibiruplanet/videos)

[Installazione](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Install.it.md) · [Comandi](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.it.md)

Esplora **Gothic 1 Remake** in prima persona con il corpo, le braccia e le ombre dell’eroe. Alza la spada per fermare un fendente, tendi l’arco con le mani o indica un oggetto nella borsa. Puoi anche arrampicarti, nuotare, cucinare, suonare il liuto, scrivere sui libri e dipingere al cavalletto.

[Scarica la versione per Windows](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) · [Discord della community](https://discord.gg/gy4ZkfgCB)

Servono **Windows x64**, l’edizione Steam **Build106_CL176207**, un visore collegato al PC e due controller. I comandi sono descritti per Quest con Touch Plus, sia in **OpenXR** sia in **OpenVR (SteamVR)**. Le guide sono disponibili in dieci lingue. I menu della mod seguono la lingua dei testi di Gothic e supportano inglese, russo, tedesco, polacco e spagnolo. Puoi scegliere il doppiaggio a parte. La guida riporta i nomi delle opzioni dell’interfaccia inglese.

**0.3.501** · Aprire le ruote **B** e **Y** o passare dall’una all’altra non interrompe più la camminata, la corsa o lo scatto.

## Comandi e meccaniche di gioco

- **Due schemi di controllo.** Con **2 · Acrobatics**, lo schema predefinito, la borsa, la pausa e la mappa sono sulla ruota al polso sinistro. **B** mantiene gli oggetti e le armi a destra. Durante l’esplorazione, **X** estrae o ripone l’arma. Nei menu, **X** torna indietro. Scegli **1 · Classic** per tornare ai comandi precedenti.
- **Movimento.** L’inclinazione della levetta sinistra distingue meglio il passo dalla corsa. Due spinte a fondo fanno scattare l’eroe. Una volta imparata l’acrobazia, inclina la levetta e premi due volte il pulsante di presa sinistro per fare una capriola. Dopo aver raccolto un oggetto o preso il bottino, tieni la levetta inclinata per ripartire.
- **Combattimento.** Le lame rinculano quando si scontrano. Gli spadaccini esperti contrattaccano più in fretta e la guardia alta può lasciare scoperte le gambe. Con l’arco teso le spalle seguono le mani e il gomito destro si piega in modo più naturale quando cambi bersaglio.
- **Cibo.** Porta il cibo dal tavolo alla bocca con un solo gesto. La mano conserva meglio la presa e si riducono le pause al primo morso.

## Per iniziare

1. Se hai la 0.3.500, fai clic su **Check for updates** e apri il collegamento a GitHub. Chiudi il gioco, scarica ed estrai `GothicVR-0.3.501-Setup-Win64.zip`, poi avvia `Setup.exe`. Puoi riutilizzare le risorse della 0.3.500 oppure prepararle a partire dalla tua copia del gioco con `AssetTools/Prepare-PlayerAssets.cmd`.
2. Collega i controller, scegli il runtime VR e premi **Play in VR**. Se appare l’elenco delle mod, attiva **GothicVRBridge**. In seguito usa `GothicVR.exe` o il collegamento 0.3.501.
3. Nel menu principale premi la levetta destra (**R3**) per aprire **VR Settings**. Scegli **Standing** (in piedi) o **Seated** (da seduto). Avvia **Auto-calibrate arms** con **A**, guarda avanti e allarga le braccia all’altezza delle spalle per un secondo. **X** torna indietro.
4. In gioco premi **Y**. Avvicina una mano libera alla borsa in alto e premi il pulsante laterale di quella mano. Punta con la destra e seleziona con il grilletto destro. **A** usa l’oggetto, **B** ne lascia cadere un’unità se consentito e **X** chiude l’inventario. Per salvare o caricare scegli l’icona in basso a destra sulla ruota **Y**. La mappa è in basso a sinistra.

## Immagine e comfort

Il profilo **Optimizer** conserva la scala di rendering. I profili **Optimizer + DLSS 58%** e **50%** richiedono DLSS attivo e risoluzione fissa. Una scala inferiore riduce la nitidezza. **VD / OFXR · 45 FPS** adatta la scala al carico. Confronta i profili nello stesso luogo con **Performance metrics**. **Game settings** ripristina le impostazioni del gioco.

Per mantenere l’orizzonte stabile durante la capriola, disattiva **Roll camera (experimental)**. Puoi regolare la soglia di rotazione del busto da 30° a 85°. Se senti l’audio ma non vedi l’immagine, controlla il runtime OpenXR attivo o avvia SteamVR in base alla modalità scelta, poi riavvia dal launcher. Se il puntatore si blocca, segui la procedura alla fine della [guida ai comandi](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.it.md).

Mod non ufficiale di **Anunnak & Codex**. Il codice originale della mod è distribuito con licenza MIT. L’archivio dei sorgenti include gli avvisi di terze parti. [UEVR di praydog](https://github.com/praydog/UEVR).

![Facing an opponent with a sword on a forest road](https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/01-Melee.png)

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png" width="49%" alt="Casting a blue spell from the palm of the hand" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png" width="49%" alt="Playing the lute in camp" /></a>
</p>

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png" width="49%" alt="Drawing a bow on a wooden bridge at night" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png" width="49%" alt="The gates of the Old Camp" /></a>
</p>

[MIT](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/COPYING) · [Third-party notices](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/THIRD_PARTY.md) · [Development](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/DEVELOPMENT.md)

Anunnak & Codex
