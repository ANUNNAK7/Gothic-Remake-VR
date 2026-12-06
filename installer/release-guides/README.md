# Gothic Remake VR 0.3.374

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md)

Gothic Remake VR is a seated or standing PCVR mod for the Steam game. The hero keeps a tracked body, hands, sleeves and shadows. You can play with Quest 3 Touch Plus through OpenXR or OpenVR (SteamVR). The menus follow Gothic’s **text language** in English, Russian, German, Polish or Spanish, independently of the voice language.

Install on Windows x64 with Steam **Build106_CL176207**. Extract the complete player ZIP. For optional model parts, contact sounds and the wind fix, first run **AssetTools/Prepare-PlayerAssets.cmd** against your own game files. Open **Setup.exe**, select the output folder if prepared, then install. Connect the headset and controllers, choose a VR runtime and play. On later launches use **GothicVR.exe** or the installed shortcut. [Installation](Install.md)

## First steps

Aim the right controller in your own inventory (**X**). The visible ray and selection now follow the same direction. Right trigger selects, **A** uses, **B** drops one permitted item, **X** goes back. The headset player confirmed the ray and inventory in 374. The quick-slot editor restores missing icons when reopened. A lute, water pipe or bedroll can replace an occupied item slot even with all eight full.

Grip world objects, throw and catch them, stow them at your chest, climb and swim. Meet melee attacks with your guard, draw a bow or cock a crossbow by hand and cast from your palm. Pull the map from the centre of the B wheel to draw or erase on it. Cook and brew from the recipe panel, play the lute and talk to characters. A red name marks another person’s property; taking it by hand can alert witnesses. [Controller guide](Controls.md)

## Settings and recovery

Press **Y**, then click the right stick. Adjust eye level in centimetres, recenter the view, change body-turn threshold or reset calibration. Graphics choices are **Game settings**, **Optimizer**, **Optimizer + DLSS 58%** and **Optimizer + DLSS 50%**. The last two need DLSS with fixed resolution. A mixed manual configuration displays as Custom. SteamVR resolution and Cheeky are controlled separately. Compare the same scene on your own hardware.

If the headset has audio but no image, check the selected runtime, headset connection and active OpenXR provider or SteamVR, then restart via the launcher. If the inventory cursor freezes, open **Insert → LuaLoader → Script UI**, restart the menu cursor, wait for the ready message, close the overlay and focus the Gothic window. If Setup cannot find the game, choose the Steam folder containing G1R. To repair files or stereo shadows, exit Gothic completely and run Setup again.

Unofficial fan mod by **Anunnak & Codex**. Original mod code: GPL-3.0-only. The release includes the corresponding source archive and third-party notices. [UEVR](https://github.com/praydog/UEVR)
