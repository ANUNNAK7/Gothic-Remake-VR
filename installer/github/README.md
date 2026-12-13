# Gothic Remake VR 0.3.4

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md)

Tracked hands and the hero’s body in Gothic 1 Remake. Aim at inventory items with the right controller, draw a bow by hand, climb and swim, cook at a fire, or sketch on the colony map.

**[Download for Windows](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.4/GothicVR-0.3.4-Setup-Win64.zip)** · [Source ZIP](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.4/GothicVR-0.3.4-Source.zip)

[Join us on Discord](https://discord.gg/gy4ZkfgCB) · [Watch gameplay on YouTube](https://www.youtube.com/@nibiruplanet/videos)

[Installation](installer/release-guides/Install.md) · [Controls](installer/release-guides/Controls.md) · [Player guide](installer/release-guides/README.md)

## What changed since 0.3.374

Take the easel by the Old Camp bridge, paint a landscape and carry it away on parchment. Open a book in your hands, set up a frying pan at your own camp or adjust your reach before loading a save.

### Painting, maps and books

- **Easels.** There are two wooden stands and a bamboo one by the bridge guards. Empty your hands and tap **A** at the canvas. Equipped weapons are put away automatically. Tap **A** again to leave the picture on display. Hold **A** to pack the stand and receive the painting as a separate parchment. When placed again, the stand keeps its original look and gets a fresh canvas.
- **Brushes and sponge.** Press the right trigger to cycle through medium, wide, fine and sponge. The wide brush has a fuller head. Pressure changes stroke width and paint consumption. Bristles pick up fresh colour as you paint. Hold the sponge in your whole hand. The gold end blends paint on the canvas, the turquoise end wipes it back to bare linen.
- **Palette.** Touch one of 18 pigments on the wooden board, then touch the mixing area. Add more pigment to change the proportions. Save blends in five slots or clear the mixer. Gothic saves your paintings with your game. The old 8,192-segment limit is gone and large pictures load in stages.
- **Reading.** Books rest low in the palm. Your free hand and fingers meet the covers and pages. Original bindings, visible page edges and sharper text and illustrations make books easier to read. Maps, recipes and notes sit between thumb and index finger. Single drawings open as loose sheets. Existing annotations stay in place.
- Choose from 12 inventory maps to open a specific sheet in your free left hand. The centre of the **B** wheel still brings up the colony map. There are matching in-game covers for 44 books. Squeeze the left grip to put a document away. Notes stay on their page. The first stroke separates a blank parchment from the stack. On a painting, ink is stored separately from paint.
- **Turning pages and writing.** Use **A** on a document in your bag. Squeeze the right grip at the outer edge of the cover or page and move towards the spine. Turn from the right to go forward or from the left to go back. Release between turns. Toggle the quill with the right trigger. Pick a colour at the edge, vary pressure to write and reverse the quill to erase. Put it away before turning a page.

### Life in the colony

- **Camp gear.** Alongside the water pipe and bedroll you can now carry a frying pan, an easel and four kinds of small stool. Tap **A** to use one. When the pickup prompt appears, hold **A** for about 0.65 seconds to pack it. Assign an item slot and grip it on the **B** wheel with clear, level ground ahead. The pan comes with a fire. Chairs, benches and occupied or NPC-reserved objects stay put.
- **Cooking.** The hero crouches by the pan. The camera follows the head into position and stays steadier while cooking. Move the pan with your right hand. At the pot, stir with the left and add the right hand to the ladle if you like. The new Gothic-style panel shows ingredients, quantity and progress. The easel prompt is smaller and dimmer.
- **Lute.** Five pieces from the game include the theme from the Rice Lord’s house. Hold the neck in your left hand and sweep your right across the strings. Fingers move along the frets as you play. Damaged tracks are skipped. Vista Point and Herr Mannelig have been removed from the rotation.
- **Items and NPCs.** Forward throws travel farther. An idle NPC who sees discarded ore may pick it up. Grabbing a fallen character by the torso or near the belt is more reliable. Lifting still depends on Strength. Inventory **A** and **B** act on the item under the pointer when pressed, even if the list refreshes. The original equipment wheel no longer pops up during swings.

### Combat and the hero’s body

- Opponents can see a swing coming and try to intercept it. Skilled fighters react faster. Stance and blade position matter, so a high guard can leave the legs and back exposed.
- Blade contacts have a clearer clang, sparks, recoil and haptics. Sliding feels different from thrusting. Resistance increases with depth and the blade follows the hand more quickly on withdrawal.
- The supporting hand sits better on two-handed weapons. Shoulder twisting during archery is reduced. Spell gestures stay in the hands without forcing the legs through the casting animation.
- Detached heads on 251 human models have more detailed faces, eyes and mouths. Teeth no longer stretch between the jaws. Touching the jaw with your free hand moves it and gives a short vibration. Blood splashes leave fading spots and pools on the ground.

### VR settings, graphics and performance

- The main and pause menus now offer standing and seated modes, separate eye heights, automatic arm calibration, crouch height, recentering, torso turn angle and performance metrics. The launcher can check for updates and open GitHub or Discord.
- **Optimizer** keeps your render scale and improves texture filtering and sharpness. It can lift the stock 120 FPS cap when uncapping is enabled in UEVR. Enable DLSS in Gothic for fixed 58% or 50% profiles. Lower scales soften details. **VD / OFXR · 45 FPS** adjusts scale with load. Choose game settings to revert.
- Hand and NPC contacts reuse calculations. Object searches and logging do less work. Combat effects load in stages outside fights. Grass effects, bow sounds, menus and equipment are quicker to access the first time.
- Revised handling of bow sounds after firing, loose and embedded arrows, fatal falls and tracking loss. During teleport flight a temporary ceiling of 30 FPS reduces the risk of a crash. Your previous limit returns after the transition.

## Installation and upgrades

1. Use the Windows x64 Steam edition of Gothic 1 Remake **Build106_CL176207**. Run it once and exit. Back up your saves before upgrading. Keep a separate save for new paintings and portable items.
2. Extract **GothicVR-0.3.4-Setup-Win64.zip** in full to a writable folder. For the new faces, detachable parts, hand sounds and wind fix, run **AssetTools/Prepare-PlayerAssets.cmd** again. Select the game folder containing **G1R**. Note the output folder. You can add these assets later.
3. Open **Setup.exe**, select your language, game folder and prepared assets folder. Click **Install**. Setup downloads and verifies UEVR and extracts five lute pieces from your game. It preserves calibration and bindings.
4. Connect your headset and both controllers. Under **VR runtime…** choose **OpenXR** with your active runtime or **OpenVR** with SteamVR running. Save and click **Play in VR**. Enable **GothicVRBridge** if a mod list appears. Use **GothicVR.exe** or the shortcut for later launches.

## First steps in VR

**Menus.** Click the right stick **R3** in the main menu. In the world, pause with **Y** first. In **VR Settings**, move either stick up or down to select a row and left or right to adjust. **A** applies an action, **X** goes back. The menu follows Gothic’s text language.

Turn on **Performance metrics** for game FPS and p95 frame time. GPU and SteamVR readings need an active data source. A dash means no data. Resetting calibration preserves your graphics profile and metrics setting.

**Calibration.** Choose **Standing** or **Seated**, highlight **Auto-calibrate arms** and press **A**. Look straight ahead and hold both arms out to the sides at shoulder height for a second. The game recentres and saves each arm length. **X** cancels. Fine-tune in 0.5 cm steps. When seated, tilt the right stick down to reach the floor and repeat to stand. Crouched eye height ranges from 45 to 100 cm.

| Action | Quest controls |
| --- | --- |
| Move and jump | Use the left stick to walk and tilt fully to run. Right stick left/right turns, up jumps and down crouches. |
| Pick up and store | Look at the target and press **A**. For a physical grab hold the side grip under your middle finger. Release at your chest or over a shoulder to stow, or during a swing to throw. A red name warns of theft. |
| Inventory and slots | **X** opens your bag. Point with the right hand and press the right trigger. **A** uses, **B** drops one allowed item. To assign a slot, release the trigger and click the slot. Hold the left trigger over the item if the bar is hidden. **X** closes. |
| Wheel and map | Press **B** and grip a highlighted slot with either hand. Grip the centre for the map with your left hand free. Toggle the pencil with the right trigger. Stow it and use the right grip on the paper to pin a point. Left grip folds the map. |
| Dialogue, trade and saves | Navigate with the right stick, confirm with **A**, back out with **X** where available. Shops also accept the right pointer. Save and load from **Y**. |
| Cooking and alchemy | Press **A** at the station. Right stick up/down selects the recipe, left/right sets quantity. Hold **A** for half a second per batch, then release. **X** leaves. |
| Melee and magic | Draw from **B** and meet a blow to parry. Left grip supports a two-handed weapon. **R3** puts it away. With a rune or scroll equipped, aim with the headset reticle and press the right trigger. |
| Bow and crossbow | Hold the right trigger over your right shoulder for an arrow, bring it to the string, draw and release. For a bolt, hold the left trigger over your left shoulder, pull along the rail until it latches, release and fire with the right trigger. |
| Climbing and swimming | Alternate side grips and pull yourself up. Sweep open hands backwards to swim forward or downwards to rise. |

## Screenshots

![Facing an opponent with a sword on a forest road](https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/01-Melee.png)

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/02-Magic.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/02-Magic.png" width="49%" alt="Casting a blue spell from the palm of the hand" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/03-Lute.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/03-Lute.png" width="49%" alt="Playing the lute in camp" /></a>
</p>

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/04-Bow.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/04-Bow.png" width="49%" alt="Drawing a bow on a wooden bridge at night" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/05-Old-Camp.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/main/Nexus-Screenshots/05-Old-Camp.png" width="49%" alt="The gates of the Old Camp" /></a>
</p>

[Development](DEVELOPMENT.md) · [MIT](COPYING) · [Third-party notices](THIRD_PARTY.md)

Anunnak & Codex
