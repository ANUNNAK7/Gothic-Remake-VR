# Install Gothic Remake VR 0.3.359 on Windows

[Русская инструкция](Install.ru.md) · [Features and troubleshooting](README.md) · [Quest controls](Controls.md)

1. **Prepare the game.** Install the Steam version of Gothic 1 Remake, build **Build106_CL176207**, on 64-bit Windows. Launch it once and exit. Make sure the headset and both controllers work in your PCVR software. The mod was tested on Quest 3.
2. **Extract the player download.** Choose **Extract All** on **GothicVR-0.3.359-Setup-Win64.zip**. Keep Setup.exe, GothicVR.exe and the guides together. On the first installation, leave the PC online so Setup can fetch the pinned UEVR build.
3. **Install or update.** Open **Setup.exe** from the new archive. If the detected path is empty or incorrect, press **Browse**. In Steam you can find the folder via **Manage → Browse local files**. Select that folder and click **Install**. Setup verifies the files, configures stereo shadows and prepares the lute tracks. To upgrade from an earlier GothicVR release, follow these same steps. Your controller bindings and player calibration are kept.
4. **Start in VR.** Connect your headset and both controllers to the PC. For Touch Plus finger tracking, start SteamVR and select **OpenVR** if UEVR asks for a runtime. Once you can see your PCVR home, click **Play in VR** in Setup. For later sessions use **GothicVR.exe** from the new folder or the **GothicVR 0.3.359** desktop or Start menu shortcut. The launcher opens the Steam game, UEVR and the cursor helper. If Gothic opens a mod list, enable **GothicVRBridge** and continue.
5. **Check the first session.** Load a save. Look at your hands, open the inventory with **X** and select an item with the right trigger. Close the inventory. Press **Y** to pause, then click the right stick for VR Settings. Stand normally, select the eye-height row and move the right stick left or right to adjust it by 1 cm. Select **Recenter view** and press **A** to set forward. **X** takes you back to pause.

If the launch stopped at the desktop, the headset has audio only, or the pointer needs a restart, follow the [troubleshooting table](README.md). Running Setup again keeps existing calibration.

## Optional game assets

1. Download **GothicVR-0.3.359-AssetTools.zip** from the same GitHub release and extract it. Run **Prepare-PlayerAssets.cmd** and select your installed Build106 game or follow the prompts for its path. Keep the output folder when preparation finishes.
2. Run **Setup.exe**. Select the preparation output under **Optional assets folder**, then choose **Install**. This adds the prepared body-part meshes and their materials, the wind fix and three palm-contact sounds from your own copy of Gothic. You can run Setup again after the base installation. An existing installation can supply matching files.
3. Two extra lute recordings and the optional hero voice lines can be reused from a local installation that already contains them. A fresh base installation prepares four lute tracks directly from the game.

If the UEVR download is unavailable, obtain **uevr.zip** from [praydog’s pinned nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d) using another connection. Place the original archive beside Setup.exe and run Install. Setup checks its SHA-256.
