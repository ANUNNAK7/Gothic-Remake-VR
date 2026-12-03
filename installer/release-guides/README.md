# Gothic Remake VR 0.3.359

[Русский](README.ru.md) · [Installation](Install.md) · [Quest controller guide](Controls.md)

## Install and play

1. Install Gothic 1 Remake on Steam for 64-bit Windows. Start the game once in desktop mode, then exit it completely. This release supports **Build106_CL176207**.
2. Extract the entire GothicVR ZIP. Open **Setup.exe**. Confirm the game folder or select it with **Browse**, then click **Install**. Setup prepares four lute recordings from your own game files. This part can take a little time.
3. Connect the headset and both controllers. Once your PCVR home is visible in the headset, click **Play in VR**. For later sessions, use the **GothicVR 0.3.359** shortcut or **GothicVR.exe** from the extracted 0.3.359 folder.
4. Load a save and look down to check your hands and body. Press **X** to open the inventory. The right controller moves the inventory cursor and its trigger selects an item. Use the [controller guide](Controls.md) for each menu and activity.

## Changes since 0.3.330

Items have individual grips and can be thrown and caught in mid-air. Strength affects shoves, guards and lifting an opponent. Two-handed grips, melee finishers and the transition from knockout to death by arrow or bolt have been revised. On supported models a strong cut can detach a part that you can pick up or move with a blade. The paper map now has six ink colours, and fires light the surrounding ground from farther away at night.

## What you can do

With Quest 3 Touch Plus controllers using SteamVR (OpenVR), lift your index finger, rest it on the trigger, then squeeze slowly to see the finger curl. The bare right trigger leaves weapon selection to the **B** wheel. Move your palm gently into a wall and slide your hand along it. To light a room, drop a lit torch on dry ground and take the next torch from the wheel. Water and mud extinguish the flame.

The colony map is lit by the scene. With the map in your left hand, take the pencil with the right trigger. Write with the tip, erase with the other end and save your game to keep the drawing. At a pan, cauldron or alchemy table, use the right stick to highlight a recipe and see its ingredients, hold **A** until cooking completes and press **X** to leave the recipe menu.

- Play in first person with tracked hands, sleeves and a visible body. Your torso follows larger head turns. The camera follows the hero while sitting, using furniture and falling. After death it pulls back. Loading a save restores first person.
- Grip, carry, throw and stow items. Bring food, drinks or a smoke to your mouth. Open the **B** wheel for quick slots and the handheld colony map. Turn or walk with the map open to follow your heading and position. Acquired map information and pins appear on the sheet.
- Fight with swords and two-handed weapons, block, strike with your fists and cast from a scroll or rune. Take ammunition from your shoulder. Draw a bow by hand or load a crossbow before firing. NPCs can react to a push, pull or physical contact.
- Climb by alternating handholds and swim with strokes. Work at a pan, cauldron or alchemy station, use a water pipe, or play the lute. Nearby listeners can turn, applaud and cheer.
- Talk to characters, trade, pick locks and search bodies. Loot uses the right stick and **A**. The inventory and journal have their own pointing controls. The release contains the VR mod. The clothing-loot add-on is a separate download.

## VR settings

Press **Y** to pause, then **click the right stick** to open VR Settings. Move the right stick up or down to highlight a row and left or right to change a value. **A** activates the highlighted action. **X** returns to the pause menu. Eye height, calibration, torso turn, distant fire lighting at night, the FPS display and graphics presets are all here.

Opening VR Settings shows your current combination. **Custom** means it differs from the four presets. **Game settings** restores the graphics and render scale values that the mod changed. **Optimizer** applies its graphics adjustments and releases the mod’s manual scale override. **Optimizer + DLSS 58%** and **Optimizer + DLSS 50%** set the game’s internal render scale. These two choices require active DLSS and fixed resolution. SteamVR per-eye resolution and Cheeky are controlled separately. Compare the presets in the same scene by looking at distant detail while turning your head.

For desktop cursor recovery, press **Insert** and open **LuaLoader → Script UI**. Close the overlay before resuming play.

## Troubleshooting

| Symptom | What to do |
| --- | --- |
| The inventory pointer stops or will not click | Press **Insert**, open **LuaLoader → Script UI** and click **Restart menu cursor**. Wait for **Cursor ready**, close the overlay, and click the Gothic window on the PC to give it focus. Reopen the inventory with **X** and test the right trigger. |
| Hands, body or quick wheel are missing | Load a save. Open **LuaLoader → Main → Reset scripts**, then check **Enable GothicVR** under **Script UI**. Close the overlay. Changes to the game module require a full game restart. |
| There is audio but no headset image | Check that you can see your PCVR home. In the UEVR window select **G1R-Win64-Shipping**, choose the runtime used by your PCVR connection, then click **Inject** once. |
| The wrong menu seems to be receiving input | Close the UEVR overlay and focus the game window. The inventory uses a pointer. Search, recipes and the pause menu use the right stick and **A**. Check the [context controls](Controls.md). |
| A shadow shows up in one eye | Save and close Gothic, run the 0.3.359 Setup again and restart the game. Setup configures Native Stereo with **Native Stereo Fix** and **Use Same Stereo Pass**. Check a box's shadow against a wall beside a lit torch. |
| Setup cannot find Gothic or refuses the build | Use **Browse** and select the game folder that contains **G1R**. Check the supported build above and verify installed files in Steam if files are missing. |
| Setup asks you to close the game | Save and exit. Wait until Steam offers **Play** again before retrying. |
| You moved the Steam library or want to repair the mod | Run **Setup.exe** again and select the current game folder. Setup verifies the payload, backs up changed files and preserves existing player calibration. |

On first install, Setup obtains the pinned UEVR runtime from praydog’s official GitHub release. It can reuse a verified local copy. Four in-game lute tracks come from your installed Gothic 1 Remake. For detachable body parts, the wind fix and the three palm-contact sounds on a new PC, follow the [local asset preparation instructions](Install.md).

Created by **Anunnak & Codex**. Unofficial fan mod built with [praydog’s UEVR](https://github.com/praydog/UEVR).

Original mod code is licensed under GPL-3.0-only. Get the corresponding **GothicVR-0.3.359-Source.zip** alongside the player download in GitHub Releases. Third-party notices are included with the installed documentation.
