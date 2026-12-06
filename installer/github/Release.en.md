## Changes since 0.3.359

### Inventory, trading and quick slots

Open your bag with **X** and point the right controller at an item. The visible ray and the selection now meet at the same spot, even when you tilt your wrist or turn your head. The right trigger selects, **A** uses the highlighted item, **B** drops one where Gothic allows it, and **X** goes back. Trading supports the ray and trigger as well as right-stick navigation with **A**. A small card beside the bag or between the trade panels shows the controls in your language.

You can replace any occupied item slot when all eight are full. Select a lute, water pipe or bedroll, then choose its destination. The displaced stack returns to the bag and the other seven assignments stay in place. The slot editor restores missing icons when reopened. The **B** wheel also reuses loaded icons while it is open, including the icons for portable camp items.

### Bows, crossbows and melee

- **Archery training affects the draw.** The right hand follows the bowstring and arrow. On the crossbow, the left hand follows the bolt to the latch. A novice needs more time, a trained hero draws faster, and a master can draw as fast as the controller moves. An early bow release uses the draw actually reached for arrow speed and damage. A deliberate sideways pull cancels the draw.
- **Blocks follow weapon contact.** Sliding blade contact from either side can stop a swing. A valid interception blocks the hit regardless of Strength and produces a clash sound, recoil and a short controller vibration. Bare-hand blocks retain their own rules.
- **Thrusts and hit feedback.** On a strong thrust, the blade tip can catch at the point of contact and follow the moving body. Pulling back releases it with a smoother return to the hand, and loose parts can catch on the tip. Hit sounds and smaller blood bursts originate at the impact point. Creature effects use the species’ blood colour.
- **Grabs and detachable models.** A hero below 100 Strength can tug a standing character’s arm or leg. Lifting the whole character still uses the Strength rules. Prepared human and creature parts use revised materials and cut surfaces fitted to the model and joint. Detached heads with jaw data respond to movement.

### Out in the colony

- Hold **A** at a free water pipe or bedroll to pack it. Assign it to an item slot and grip that slot in the **B** wheel to place it on clear ground. It stays there across saves until you pack it again. A short press uses it for smoking or sleeping. Each draw on the water pipe applies Gothic’s swampweed effect.
- Red item names mark someone else’s property. Pick these objects up by hand. Witnesses can react at the moment you take one, before you put it away. Food and drink now register as the item passes your mouth, including rice schnapps and healing potions.
- When the hero sits or lies down, the camera follows the head through the animation while you can still look around. VR-controlled forearms follow the hands during actions. Dialogue lighting and visibility have been adjusted to keep speakers and their weapons in view through camera changes.

### Runtimes, languages and installation

Choose **OpenXR** or **OpenVR (SteamVR)** for Gothic. VR settings, cooking, map labels and control hints follow Gothic’s text language. The installer and the player guides are available in English, Russian, German, Polish and Spanish.

Download **GothicVR-0.3.374-Setup-Win64.zip**, extract it and run **Setup.exe** with the Windows x64 Steam edition **Build106_CL176207**. To prepare optional models, palm sounds and the wind fix, run **AssetTools/Prepare-PlayerAssets.cmd** against your own installation and select its output in Setup. Launch with **GothicVR.exe** after installation. [Installation guide](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.374/installer/release-guides/Install.md) · [Full controls](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.374/installer/release-guides/Controls.md)

Fan mod by **Anunnak & Codex**. The corresponding source is in **GothicVR-0.3.374-Source.zip**. Original mod code is licensed under GPL-3.0-only.
