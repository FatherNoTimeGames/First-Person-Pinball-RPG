# Hyperbounce

**Working title · Prototype 01 · Phase 3.2**

Skate through a 200 × 200 m arena in first person. Charge one grapple, hop in any direction and feel the difference between towing a light enemy and carving around a heavy one.

## Play in Godot 4.8

**[Hyperbounce-3.2-update.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Hyperbounce-3.2-update.zip)** · Update an existing **3.1** install. Close Godot, back up customized scripts, extract into the folder containing `project.godot` and replace matching files. Older installs need the intervening updates below first. No scene or project settings are replaced in 3.2.

**First throw** · Pass LIGHT above 20 m/s and tap either trigger. Release the trigger to pause the reel, let LIGHT draw alongside, then sweep the right stick. The dashed path shows its release direction. Cut with **B** during the gold **ON TARGET** cue. [Playtest and tuning](docs/handling.md).

**[Hyperbounce-3.1-update.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Hyperbounce-3.1-update.zip)** · Merge into **Phase 3**. Close Godot, back up any customized scripts and scene settings, extract next to `project.godot` and overwrite matching files. Reopen and press Play. This updates the main scene and adds [throw timing, lock indicators, camera resistance and run speed readings](docs/handling.md). For 2.4, install the 3 update below first.

**[Hyperbounce-3-update.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Hyperbounce-3-update.zip)** · For an existing Hyperbounce 2.4 project. Close Godot, extract into the folder containing `project.godot`, merge the folders and replace matching files. This single update includes both phases. The main scene, project settings and unrelated files stay in place. Keep a copy of any scripts you customized.

**[Hyperbounce-3.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Hyperbounce-3.zip)** · Phase 3 base project. Apply 3.1 and then 3.2 after extraction. Extract into an empty folder and import [project.godot](project.godot). Press **Play Project**. A checkout of main is also ready to play.

## First pass

1. Aim at a red bumper. Hold **RT** to load the cable. Hold **LT** and move the left stick to adjust the green line. Center the stick and let go of LT. A flick now hops. Release RT briefly to watch the charge drop, squeeze it again and press **A** to launch. Swap LT and RT to try the other hand. **B** cuts or cancels.
2. Press **Y** to reset. Aim at the green **LIGHT** target and try a full launch. Repeat with the purple **HEAVY** target. Watch how far each moves toward you.
3. For a moving catch, aim down at the floor in the center lane, about three-quarters of the way to the targets. Charge and press **A**. Look at one target as you pass and squeeze a trigger. Release to pause the winch, then press **B** to coast. Repeat on the other side.

On touch, hold **GRAPPLE**, tap **LEAN L/R** to aim, swipe the hop pad to move, and tap **LAUNCH** to fire. Tap the top-left panel to reset.

[Controls](docs/single-grapple.md) · [Mass playtest](docs/moving-anchors.md) · [Status](docs/status.md) · [Docs](docs/README.md) · [Prototype archive](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive)
