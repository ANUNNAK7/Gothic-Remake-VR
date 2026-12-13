# Gothic Remake VR 0.3.4 · Installation

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md)

This build follows **0.3.374**. For the full set of assets, run **AssetTools/Prepare-PlayerAssets.cmd** again on your own Steam Build106 installation before opening **Setup.exe**. Select the new output folder in Setup. Keep the entire ZIP together when extracting. Back up your saves before upgrading.

1. Install the Steam edition of Gothic 1 Remake on Windows x64, **Build106_CL176207**. Start it once and exit. In Steam, **Manage → Browse local files** opens the folder containing **G1R**.

2. Extract the entire **GothicVR-0.3.4-Setup-Win64.zip** into a writable folder. Keep **Setup.exe**, **GothicVR.exe**, **AssetTools/** and the guides together.

3. For detachable model parts, materials, the wind fix and palm-contact sounds, first run **AssetTools/Prepare-PlayerAssets.cmd**. Select your installed game. The tool reads your local game data and downloads its pinned tools and dependencies. Keep the output folder shown at the end. You can add these optional resources later by running Setup again.

4. Open **Setup.exe**. Choose the interface language at the top. Check the game path and select the preparation output under **Optional assets folder**. Click **Install**. Setup verifies the UEVR download from praydog’s official release and extracts five lute tracks from the game. Optional voice clips require matching files already present locally. Reinstalling keeps calibration and controller bindings.

5. Connect your headset and both controllers. Click **VR runtime…** to choose **OpenXR** (the active PC provider) or **OpenVR (SteamVR)** and save. Start SteamVR for OpenVR. The selection applies to Gothic on its next launch and survives reinstalls. **Use existing UEVR selection** returns control to UEVR. You can reopen this selector from the Start menu.

6. Click **Play in VR**. Afterwards use **GothicVR.exe** or the GothicVR shortcut. If Gothic shows its mod list, enable **GothicVRBridge**. Load a save, open **X**, point at your bag and select with the right trigger. Close with **X**. Press **Y**, then click the right stick for eye height and recentering.

If the UEVR download fails, place the original **uevr.zip** from the pinned official release beside Setup.exe and run Install again. Setup checks its SHA-256. [UEVR nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d)

[Controls](Controls.md) · [README](README.md)

Anunnak & Codex
