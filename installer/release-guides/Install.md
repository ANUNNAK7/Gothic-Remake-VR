# Gothic Remake VR 0.3.501 · Installation

**English** · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md) · [Français](Install.fr.md) · [Italiano](Install.it.md) · [Português (Brasil)](Install.pt-BR.md) · [简体中文](Install.zh-CN.md) · [日本語](Install.ja.md)

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> Back up your saves. When loading an older save, if the only change listed is the **GothicVRBridge** version, choose **Continue anyway** to keep the update. If other mods are missing, check them before continuing. Save in a new slot.

**Update from 0.3.500** · In the launcher choose **Check for updates → Open release 0.3.501 on GitHub**. Close Gothic, extract the full Windows ZIP into a fresh folder and run **Setup.exe**. Use the new **GothicVR 0.3.501** shortcut.

Close the previous launcher. You can reuse the optional assets prepared for 0.3.500. Your calibration, bindings and choice of VR runtime are preserved. Setup and the in-game menus support English, Russian, German, Polish and Spanish.

1. Install the Steam edition of Gothic 1 Remake on Windows x64, **Build106_CL176207**. Start it once and exit. In Steam, **Manage → Browse local files** opens the folder containing **G1R**.

2. Extract the entire **GothicVR-0.3.501-Setup-Win64.zip** into a writable folder. Keep **Setup.exe**, **GothicVR.exe**, **AssetTools/** and the guides together.

3. For detachable model parts, materials, easels, painting textures, the wind fix and palm-contact sounds, first run **AssetTools/Prepare-PlayerAssets.cmd**. Select your installed game. The tool reads your local game data and downloads its pinned tools and dependencies. Keep the output folder shown at the end. You can add these optional resources later by running Setup again.

4. Open **Setup.exe**. Choose the interface language at the top. Check the game path and select the preparation output under **Optional assets folder**. Click **Install**. Setup verifies the UEVR download from praydog’s official release and extracts five lute tracks from the game. Optional voice clips require matching files already present locally. Reinstalling keeps calibration and controller bindings.

5. Connect your headset and both controllers. Click **VR runtime…** to choose **OpenXR** (the active PC provider) or **OpenVR (SteamVR)** and save. Start SteamVR for OpenVR. The selection applies to Gothic on its next launch and survives reinstalls. **Use existing UEVR selection** returns control to UEVR. You can reopen this selector from the Start menu.

6. Choose **Play in VR**. Enable **GothicVRBridge** if the game lists mods. At the main menu, click the right stick for VR Settings and calibrate your arms. In the world, press **Y** and grip the backpack at the top. **X** goes back in menus. In the default scheme it draws or puts away your weapon in the world.

If the UEVR download fails, place the original **uevr.zip** from the pinned official release beside Setup.exe and run Install again. Setup checks its SHA-256. [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d)

[Controls](Controls.md) · [README](README.md)

Anunnak & Codex
