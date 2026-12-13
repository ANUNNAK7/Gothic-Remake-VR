# Building Gothic Remake VR 0.3.4

[По-русски](#сборка-и-проверка)

Use Windows x64, CPython 3.12 x64 and the C# compiler from .NET Framework 4.x. Run these commands from the repository root. Download the matching Windows player ZIP and keep it outside the build output directory. Substitute its published SHA-256 for PLAYER_ZIP_SHA256.

```powershell
python -m pip install -r requirements-dev.txt
python -B tools/prepare_checkout.py "D:/Downloads/GothicVR-0.3.4-Setup-Win64.zip" --sha256 PLAYER_ZIP_SHA256
python -B tools/check.py --core
python -B installer/test_public_menu.py
python -B installer/build_player_release.py --donor "D:/Downloads/GothicVR-0.3.4-Setup-Win64.zip"
python -B installer/check_player_release.py "D:/Games/Gothic 1 Remake" --donor "D:/Downloads/GothicVR-0.3.4-Setup-Win64.zip"
```

The first script restores three mod DLLs and the tested runtime selection executable from the verified ZIP. The builder checks vendor file digests, compiles the player Lua profile and C# programs, then writes **GothicVR-0.3.4-Setup-Win64.zip** under **GothicVR-0.3.4-Public**. The app version and GothicVRBridge metadata use 0.3.4. This release follows 0.3.374 in the project’s publication order. The previous public 0.3.374 player ZIP also works as the vendor donor. To export the source ZIP from a checkout, run `python -B installer/export_source.py`. The archive and source export directory must be outside one another.

The installation check uses a temporary Steam library and the local game's music bank. It simulates starting the game and its helper processes. For offline validation, supply the pinned official nightly archive with `--uevr path/to/uevr.zip`. Add `--assets path/to/prepared-assets` to exercise optional imports. Setup downloads UEVR from the author on a first installation or accepts the same verified file beside Setup.exe.

## Code and tests

| Component | Source |
| --- | --- |
| Tracked hands, ray, inventory, combat, crafting and map | `GothicVR-0.3.4/scripts/` |
| Game events, physics and save integration | `GothicVR-0.3.4/native/GothicVRBridge/Script/` |
| OpenVR finger input, OpenXR action layer and loader tests | `GothicVR-0.3.4/native/FingerInput/` and `native/OpenXRControllerActions/` under the versioned folder |
| UEVR cursor plugin and desktop input helper | `installer/cursor/` and `GothicVR-0.3.4/mouse_bridge.py` |
| Installer, launcher, language selector and packaging | `installer/` |
| Player instructions in five languages | `installer/release-guides/` |

The 312 core checks run on the public sources. To run all 323 gameplay tests, generate the optional files with `Prepare-PlayerAssets.cmd`, then copy its `GothicVRPreparedParts` and `wind` directories to `GothicVR-0.3.4/content/` and `GothicVRHandAudio` to `GothicVR-0.3.4/audio/`. To exercise the 0.3.374 upgrade path, use that archive as the donor when checking the release. The voice test also requires the local legacy voice folder with its catalogue and eleven matching clips. Run `python -B tools/check.py`. Some tests can additionally inspect locally extracted Build106 scripts via `GOTHIC_SCRIPT_ROOT`. The tests with simulated controllers complement a check in a real headset.

For plugin builds, use the three `build.ps1` scripts in the native FingerInput, native OpenXRControllerActions and installer/cursor directories. Pass `-Zig <path to zig.exe>` for Zig 0.13. Pass `--development-plugins` to package your local plugin builds. The OpenXR loader test accepts the path to the loader DLL in the installed UEVR. Use PowerShell 7 for the native tests. [OpenXR test instructions](GothicVR-0.3.4/native/OpenXRControllerActions/tests/README.md)

Fully exit Gothic before changing AngelScript. UEVR’s Reset scripts reloads Lua. The game uses a modified UE 5.4.3 Shipping runtime, Steam Build106_CL176207.

## Сборка и проверка

Запускайте команды выше из корня репозитория в Windows x64 с Python 3.12 x64 и компилятором C# из .NET Framework 4.x. Скачайте архив для игроков 0.3.4, положите его вне каталога вывода и подставьте его опубликованный SHA-256. Утилита подготовки восстановит три DLL мода и программу выбора OpenXR/OpenVR. Установщик собирается из открытых исходников и проверенных компонентов архива. Результат появится в папке **GothicVR-0.3.4-Public**. The app version and GothicVRBridge metadata use 0.3.4. This release follows 0.3.374 in the project’s publication order.

Флаг `--core` запускает проверки, доступные на открытых исходниках. Для полного прогона положите подготовленные игровые ресурсы в подпапки версии, как указано выше. Голосовая проверка также требует одиннадцать прежних записей и их каталог. Проверку самого установщика можно выполнить на временной библиотеке с локальной Build106. Для офлайн-прогона укажите `--uevr`, для проверки импорта дополнительных ресурсов — `--assets`. Для проверки плагинов обеих рук доступны отдельные стенды OpenVR и OpenXR.

Откройте [руководство игрока](installer/release-guides/README.ru.md), [инструкцию по установке](installer/release-guides/Install.ru.md) или [управление](installer/release-guides/Controls.ru.md).
