# Building the 0.3.359 release

[По-русски](#сборка-и-проверка)

Use 64-bit Windows, CPython 3.12 x64, Windows PowerShell 5.1 and the .NET Framework 4.x C# compiler in `Microsoft.NET/Framework64/v4.0.30319`. For the two optional native plugin builds, use Zig 0.13. The ordinary player build reuses the tested plugin binaries. Run commands at the repository root in an activated Python 3.12 environment. Obtain the matching player ZIP and SHA-256 from the release. The hash argument below is a placeholder for the full published value.

```powershell
python -m pip install -r requirements-dev.txt
python -B tools/prepare_checkout.py "D:/Downloads/GothicVR-0.3.359-Setup-Win64.zip" --sha256 PLAYER_ZIP_SHA256
python -B tools/check.py --core
python -B installer/test_public_menu.py
python -B tools/build_asset_tools.py
python -B installer/build_player_release.py --donor "D:/Downloads/GothicVR-0.3.359-Setup-Win64.zip"
python -B installer/check_player_release.py "D:/Games/Gothic 1 Remake" --donor "D:/Downloads/GothicVR-0.3.359-Setup-Win64.zip"
```

Replace the example paths with your own paths. The first script verifies the player archive and restores the two mod plugin DLLs. The builder reads pinned dependencies from the matching public player ZIP, compiles the Lua player profile and C# programs, and builds **GothicVR-0.3.359-Setup-Win64.zip** in `GothicVR-0.3.359-Public`. Keep your downloaded donor outside the output directory. Setup obtains UEVR nightly 01143 from its author using a pinned SHA-256. A first installation uses the network or a verified copy of uevr.zip beside Setup.exe. For offline validation, pass `--uevr path/to/uevr.zip` to the packaging check. To exercise the optional import as well, pass `--assets path/to/prepared-assets`. The packaging check uses an isolated destination, Build106 and its Music.bank. The test substitutes the Steam/game launch boundary.

`--core` runs the source tests that work on a fresh checkout. For the full suite, run `tools/check.py` without this flag after supplying the three external fixture groups. Use **Prepare-PlayerAssets.cmd** in the versioned tools folder to regenerate the geometry, material textures, wind container and hand sounds from your own Build106. Place its GothicVRPreparedParts and wind folders under the versioned content folder and GothicVRHandAudio under audio. The optional voice fixture test additionally needs the eleven legacy recordings and their original catalogue from a local development installation.

| What to change | Editable source |
| --- | --- |
| Hand poses, inventory, map, cooking, controller input | `GothicVR-0.3.359/scripts/` |
| Settings menu in the headset and optimization presets | `scripts/gothic_pause_vr.lua`, `scripts/gothic_vr_settings.lua`, `scripts/gothic_vr_performance.lua` under the versioned folder |
| Game-side effects, UI, combat, physics and save integration | `GothicVR-0.3.359/native/GothicVRBridge/Script/`, compiled by the game |
| Touch controller finger input, cursor integration | `GothicVR-0.3.359/native/FingerInput/`, `installer/cursor/` |
| Player profile export and desktop settings panel | `installer/public_menu.py`, `installer/public_menu.lua` |
| Setup, launcher, release validation | `installer/ReleaseSetup.cs`, `Launcher.cs`, `setup_core.py`, `play.py`, `build_player_release.py`, `check_player_release.py` in the installer folder |

For plugin development, run the two `build.ps1` scripts in the native FingerInput and installer/cursor directories. Pass `--development-plugins` to the player builder to package locally rebuilt plugin DLLs. Both plugin scripts accept `-Zig <path-to-zig.exe>`. The versioned tools folder also contains geometry processing and map-outline generators for developers working from locally extracted assets. Run the human and creature preparation scripts with `--help` for their input formats. For data-dependent checks you can set `GOTHIC_SCRIPT_ROOT` to an extracted Build106 script directory and `GOTHIC_RETOC` and `GOTHIC_GAME_ROOT` to your own tools and game installation. Lua can be reloaded through UEVR; fully exit Gothic before replacing game-side AngelScript.

## Сборка и проверка

Понадобятся 64-битная Windows, CPython 3.12 x64, Windows PowerShell 5.1 и компилятор C# из .NET Framework 4.x. Для самостоятельной сборки нативных плагинов нужен Zig 0.13. Скачайте архив для игроков той же версии и его контрольную сумму из релиза. Расположите архив за пределами выходного каталога. Выполняйте команды выше из корня репозитория в окружении Python 3.12. Подставьте свои пути и опубликованный SHA-256 вместо `PLAYER_ZIP_SHA256`.

1. `prepare_checkout.py` проверяет хеш архива и восстанавливает в рабочем каталоге два плагина мода. Геометрию, материалы, ветер и звуки ладони можно подготовить из собственной игры с помощью Prepare-PlayerAssets.cmd.
2. `tools/check.py` с флагом `--core` запускает тесты без внешних игровых ресурсов. Для полного набора нужны также подготовленная геометрия, файлы ветра и локальный комплект голосовых записей с исходным каталогом. Остальные проверки выполняются в отдельных процессах Python/Lupa, а `installer/test_public_menu.py` проверяет преобразование меню в публичную версию. Для дополнительных проверок игровых данных можно указать `GOTHIC_SCRIPT_ROOT`, `GOTHIC_RETOC` и `GOTHIC_GAME_ROOT`.
3. `build_player_release.py` компилирует профиль игрока, Setup и лаунчер. Из доверенного архива он берёт зависимости и сверяет их контрольные суммы. Итоговый архив появится в каталоге `GothicVR-0.3.359-Public`.
4. `check_player_release.py` проверяет установку во временной библиотеке, используя локальную Build106 и её банк музыки. Запуск Steam и игры в этой проверке моделируется. Для ручной проверки подключите шлем и откройте настройки через паузу в загруженной игре.

Скрипты Lua и игровые механики лежат в `GothicVR-0.3.359/scripts`, код AngelScript — в `native/GothicVRBridge/Script` внутри версии. В `native/FingerInput` и `installer/cursor` лежат исходники плагинов и скрипты `build.ps1`. Для упаковки своих пересобранных DLL укажите `--development-plugins` сборщику. При замене AngelScript полностью выйдите из игры. Инструкции для игрока и схема управления находятся в `installer/release-guides`.
