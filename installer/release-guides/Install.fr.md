# Gothic Remake VR 0.3.501 · Installation et mise à jour

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md) · **Français** · [Italiano](Install.it.md) · [Português (Brasil)](Install.pt-BR.md) · [简体中文](Install.zh-CN.md) · [日本語](Install.ja.md)

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> Sauvegardez vos parties. Si seule la version de **GothicVRBridge** a changé au chargement, choisissez **Continue anyway** (continuer quand même) pour conserver la mise à jour. Si d’autres mods manquent, vérifiez-les avant de continuer. Utilisez ensuite un nouvel emplacement de sauvegarde.

[Commandes](Controls.fr.md) · [Guide du joueur](README.fr.md)

Il vous faut **Gothic 1 Remake** sur Steam pour Windows x64, version **Build106_CL176207**, un casque relié au PC et deux manettes. Les deux mains fonctionnent sous OpenXR et OpenVR (SteamVR). Les intitulés anglais ci-dessous correspondent aux options du logiciel en anglais.

## Mise à jour depuis la version 0.3.500

Dans l’ancien lanceur, cliquez sur **Check for updates** puis sur **Open release 0.3.501 on GitHub**. Le lien ouvre la page de téléchargement. Faites une copie de vos sauvegardes et quittez complètement Gothic. Suivez les étapes ci-dessous. Vous pouvez réutiliser les ressources préparées pour la 0.3.500. La réinstallation conserve l’étalonnage, les affectations des manettes et le choix d’OpenXR ou d’OpenVR pour Gothic.

## Installation

1. Lors d’une première installation, lancez le jeu une fois depuis Steam et quittez-le. Dans la bibliothèque, choisissez **Gérer → Parcourir les fichiers locaux**. Copiez le chemin du dossier qui contient `G1R`.
2. Téléchargez [GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) et extrayez **toute l’archive** dans un dossier accessible en écriture. Gardez `Setup.exe`, `GothicVR.exe`, `AssetTools` et les guides ensemble.
3. **Ressources facultatives.** Pour ajouter les visages détaillés, les parties détachables, les matériaux de peinture, les sons d’impact des mains et le correctif du vent, lancez `AssetTools/Prepare-PlayerAssets.cmd`. Collez le chemin de l’étape 1. L’outil télécharge et vérifie ses dépendances, puis lit votre copie du jeu. Le dossier produit par défaut est `Documents/GothicVR-0.3.501-Assets`. Vous pourrez aussi l’ajouter en relançant l’installation plus tard.
4. Ouvrez `Setup.exe`. Choisissez la langue en haut, vérifiez le dossier du jeu et sélectionnez, le cas échéant, le dossier préparé sous **Optional assets folder**. Cliquez sur **Install**. Le programme télécharge et vérifie UEVR de praydog et extrait cinq morceaux de luth du jeu. Les répliques facultatives nécessitent des fichiers compatibles provenant d’une installation locale antérieure.
5. Connectez le casque et les deux manettes. Sous **VR runtime…**, sélectionnez **OpenXR** pour utiliser le moteur OpenXR actif du PC ou **OpenVR** pour utiliser SteamVR. Dans ce dernier cas, lancez SteamVR avant de jouer. Enregistrez votre choix. Il prendra effet au prochain démarrage de Gothic. Pour laisser UEVR choisir, sélectionnez sa configuration existante.
6. Cliquez sur **Play in VR**. Si Gothic affiche sa liste de mods, activez **GothicVRBridge**. Par la suite, utilisez `GothicVR.exe` ou le raccourci de la version **0.3.501**.

## Première partie

Au menu principal, enfoncez le stick droit (**R3**). Choisissez **Standing** (debout) ou **Seated** (assis), puis **Auto-calibrate arms** avec **A**. Regardez droit devant vous et tendez les bras de chaque côté à hauteur des épaules pendant une seconde. Avec **2 · Acrobatics**, ouvrez la roue **Y** et serrez la poignée sur le sac en haut. **X** ferme l’inventaire. La pause se trouve en bas à droite de cette roue.

Si le téléchargement d’UEVR échoue, placez l’archive originale `uevr.zip` de [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d) à côté de `Setup.exe`, sans l’extraire. Relancez l’installation. Le programme vérifie la somme SHA-256.
