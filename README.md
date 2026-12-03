# Gothic Remake VR 0.3.359

[Русская версия](README.ru.md)

Play the Steam version of Gothic 1 Remake in first person with tracked hands and the hero's body. Draw the bow by hand, climb and swim, cook at the fire, play the lute and write on the colony map. The mod uses UEVR and Gothic's own scripting runtime. Its primary test headset is the Meta Quest 3 with Touch controllers on Windows.

## Play

1. Install **Gothic 1 Remake** on Steam. This release targets **Build106_CL176207**.
2. From the [0.3.359 release](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.359), download **GothicVR-0.3.359-Setup-Win64.zip**, extract it to a folder, and run **Setup.exe**. Select the game folder, then **Install**.
3. Connect the headset to PCVR. Choose **Play in VR** in Setup. For later sessions use **GothicVR.exe** or the installed shortcut.
4. Load a save. Press **Y** to pause, then **click the right stick** for VR Settings. Adjust eye height, recenter the view or compare optimization presets in the same scene.

Setup downloads the verified UEVR build from its author. To enable prepared body parts, the wind fix and palm-contact sounds on a fresh installation, run **Prepare-PlayerAssets.cmd** from **GothicVR-0.3.359-AssetTools.zip** and select its output in Setup.

Read the [player README](installer/release-guides/README.md), [installation and launch instructions](installer/release-guides/Install.md) and [full controller guide](installer/release-guides/Controls.md).

## Develop

The versioned folder contains the editable Lua scripts, AngelScript game bridge, native finger plugin, tools and gameplay tests. The installer folder contains the Windows launcher, Setup, cursor plugin, player documentation and packaging code. To build or test the same version, follow the [developer instructions](DEVELOPMENT.md).

Original code by Anunnak & Codex is licensed under **GPL-3.0-only**. Preserve the separate notices for the engine integrations, runtimes and game resources. [License](COPYING) · [Credits and third-party terms](THIRD_PARTY.md)
