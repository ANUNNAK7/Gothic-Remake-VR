# Gothic Remake VR 0.3.501 · Guide du joueur

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md) · **Français** · [Italiano](README.it.md) · [Português (Brasil)](README.pt-BR.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md)

**[Télécharger pour Windows](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)** · [Code source](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Source.zip) · [Discord](https://discord.gg/gy4ZkfgCB) · [YouTube](https://www.youtube.com/@nibiruplanet/videos)

[Installation](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Install.fr.md) · [Commandes](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.fr.md)

Explorez **Gothic 1 Remake** à la première personne, avec le corps, les bras et les ombres du héros. Levez votre épée pour arrêter un coup, bandez l’arc à la main ou pointez un objet dans votre sac. Vous pouvez aussi grimper, nager, cuisiner, jouer du luth, annoter vos livres et peindre sur un chevalet.

[Télécharger la version Windows](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) · [Discord de la communauté](https://discord.gg/gy4ZkfgCB)

Il vous faut **Windows x64**, l’édition Steam **Build106_CL176207**, un casque relié au PC et deux manettes. Les commandes sont décrites pour le Quest avec manettes Touch Plus, sous **OpenXR** ou **OpenVR (SteamVR)**. Les guides existent en dix langues. Les menus du mod suivent la langue des textes de Gothic et sont disponibles en anglais, russe, allemand, polonais et espagnol. Le doublage se règle séparément. Ce guide reprend les libellés anglais de l’interface.

**0.3.501** · Ouvrir les roues **B** et **Y** ou passer de l’une à l’autre n’interrompt plus la marche, la course ni le sprint.

## Commandes et mécaniques de jeu

- **Deux profils de commandes.** Avec **2 · Acrobatics**, le profil par défaut, le sac, la pause et la carte se trouvent dans une roue au poignet gauche. **B** conserve les objets et les armes à droite. En jeu, **X** dégaine ou rengaine l’arme. Dans les menus, **X** permet de revenir en arrière. Choisissez **1 · Classic** pour retrouver les anciennes commandes.
- **Déplacements.** L’inclinaison du stick gauche distingue mieux la marche de la course. Deux poussées à fond déclenchent un sprint. Une fois l’acrobatie apprise, une double pression sur la poignée gauche avec le stick incliné déclenche une roulade. Après une fouille ou un ramassage, gardez le stick incliné pour repartir.
- **Combat.** Les lames reculent au choc. Les bretteurs expérimentés ripostent plus vite et une garde haute peut laisser les jambes à découvert. Quand vous bandez l’arc, les épaules suivent les mains et le coude droit se plie plus naturellement lors des changements de cible.
- **Repas.** Portez un aliment de la table à votre bouche en un seul geste. La main garde mieux sa position et la première bouchée provoque moins de ralentissements.

## Bien démarrer

1. Depuis la 0.3.500, cliquez sur **Check for updates** et ouvrez le lien GitHub. Quittez le jeu, téléchargez puis extrayez `GothicVR-0.3.501-Setup-Win64.zip` et ouvrez `Setup.exe`. Vous pouvez réutiliser les ressources de la 0.3.500 ou les préparer avec `AssetTools/Prepare-PlayerAssets.cmd` à partir de votre copie du jeu.
2. Connectez les deux manettes, choisissez le mode VR et cliquez sur **Play in VR**. Si Gothic affiche sa liste de mods, activez **GothicVRBridge**. Par la suite, utilisez `GothicVR.exe` ou le raccourci 0.3.501.
3. Au menu principal, enfoncez le stick droit (**R3**) pour ouvrir **VR Settings**. Sélectionnez **Standing** (debout) ou **Seated** (assis). Lancez **Auto-calibrate arms** avec **A**, regardez droit devant vous et tendez les bras sur les côtés à hauteur des épaules pendant une seconde. **X** permet de revenir en arrière.
4. En jeu, appuyez sur **Y**. Approchez une main libre du sac en haut et serrez le bouton latéral de cette manette. Pointez de la main droite et sélectionnez avec la gâchette droite. **A** utilise l’objet, **B** en jette un exemplaire si le jeu le permet et **X** ferme le sac. Pour sauvegarder ou charger une partie, choisissez l’icône en bas à droite de la roue **Y**. La carte est en bas à gauche.

## Image et confort

Le profil **Optimizer** conserve l’échelle de rendu. Les profils **Optimizer + DLSS 58%** et **50%** exigent que le DLSS soit activé avec une résolution fixe. Une échelle plus basse rend l’image moins nette. **VD / OFXR · 45 FPS** adapte l’échelle à la charge. Comparez les profils au même endroit avec **Performance metrics**. **Game settings** rétablit les réglages de Gothic.

Pour garder l’horizon stable pendant les roulades, désactivez **Roll camera (experimental)**. Le seuil de rotation du buste se règle de 30° à 85°. Si vous avez du son sans image, vérifiez le moteur OpenXR actif ou lancez SteamVR selon le mode choisi, puis redémarrez le jeu depuis le lanceur. Si le pointeur se fige, suivez la procédure à la fin du [guide des commandes](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.fr.md).

Mod non officiel créé par **Anunnak & Codex**. Le code original du mod est sous licence MIT. L’archive du code source contient les mentions relatives aux composants tiers. [UEVR de praydog](https://github.com/praydog/UEVR).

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
