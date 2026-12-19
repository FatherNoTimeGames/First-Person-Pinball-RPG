# HyperTension

**Working title · Prototype 01 · Phase 3.4**

Skate through a 200 × 200 m arena in first person. Charge one grapple, hop in any direction and feel the difference between towing a light enemy and carving around a heavy one.

## Download HyperTension 3.4

| Download | How to use it |
| --- | --- |
| [Windows x64 playtest](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/releases/download/v3.4/HyperTension-3.4-Windows-x64.zip) | Extract the ZIP and open **HyperTension.exe**. No Godot installation needed. A controller is recommended. |
| [Full Godot project](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/releases/download/v3.4/HyperTension-3.4.zip) | Extract to a new folder. Import **project.godot** in Godot 4.8 and press **Play Project**. All changes through 3.4 are included. |

Share the [3.4 release page](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/releases/tag/v3.4) with testers. For an existing 3.3 project, use the [smaller update](#update-an-existing-project).

## First playtest

The [in-game tutorial](docs/tutorial.md) starts on first play. Aim down at the cyan floor marker, hold **RT** or **right mouse**, then press **A** or **Space**. Use **Y** or **R** to retry without losing completed steps. Use **Menu/Start** or **T** to skip or replay. There is no score or damage.

## Update an existing project

**[HyperTension-3.4-update.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/HyperTension-3.4-update.zip)** · Merge over **3.3**. Close Godot and back up any custom changes to the main scene, scripts or export presets. Extract beside `project.godot`, replace matching files and reopen the project. The update includes the tutorial and a Windows export preset. It leaves the project settings and arena tuning unchanged.

## Earlier downloads

**[HyperTension-3.3-update.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/HyperTension-3.3-update.zip)** · Merge over **Hyperbounce 3.2**. Close Godot, back up any edits, extract into the folder containing `project.godot`, and replace matching files. Open the same project and press **Play Project**. The only change in `project.godot` is the working title. If you customized that file, keep it and change the application name to HyperTension yourself.

**First pass with two cables** · While gliding, tap **RT** on LIGHT. The magenta line stays on the enemy. Aim at a red bumper and press **RT** again for an amber movement line. Try **LB/RB** while towing. Hold **LT** to reel and steer LIGHT. **X** drops LIGHT and **B** cuts the movement line. [Playtest and tuning](docs/handling.md).

**[Hyperbounce-3.2-update.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Hyperbounce-3.2-update.zip)** · Update an existing **3.1** install. Close Godot, back up customized scripts, extract into the folder containing `project.godot` and replace matching files. Older installs need the intervening updates below first. No scene or project settings are replaced in 3.2.

**[Hyperbounce-3.1-update.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Hyperbounce-3.1-update.zip)** · Merge into **Phase 3**. Close Godot, back up any customized scripts and scene settings, extract next to `project.godot` and overwrite matching files. Reopen and press Play. This updates the main scene and adds [throw timing, lock indicators, camera resistance and run speed readings](docs/handling.md). For 2.4, install the 3 update below first.

**[Hyperbounce-3-update.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Hyperbounce-3-update.zip)** · For an existing Hyperbounce 2.4 project. Close Godot, extract into the folder containing `project.godot`, merge the folders and replace matching files. This single update includes both phases. The main scene, project settings and unrelated files stay in place. Keep a copy of any scripts you customized.

**[Hyperbounce-3.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Hyperbounce-3.zip)** · Phase 3 base project. Apply 3.1, 3.2, 3.3 and 3.4 in order after extraction. Extract into an empty folder and import [project.godot](project.godot). Press **Play Project**. A checkout of main is also ready to play.

## First pass

1. Aim at a red bumper. Hold **RT** to load the cable. Hold **LT** and move the left stick to adjust the green line. Center the stick and let go of LT. A flick now hops. Release RT briefly to watch the charge drop, squeeze it again and press **A** to launch. Swap LT and RT to try the other hand. **B** cuts or cancels.
2. Press **Y** to reset. Aim at the green **LIGHT** target and try a full launch. Repeat with the purple **HEAVY** target. Watch how far each moves toward you.
3. For a moving catch, aim down at the floor in the center lane, about three-quarters of the way to the targets. Charge and press **A**. Tap RT on one target as you pass, then hold LT to pull it closer. Let go of LT to pause the reel. Press **X** to let the target fly. Repeat on the other side.

On touch, hold **GRAPPLE**, tap **LEAN L/R** to aim, swipe the hop pad to move, and tap **LAUNCH** to fire. After a moving catch use **REEL** and **DROP** for the enemy. Tap the top-left panel to reset.

[Controls](docs/single-grapple.md) · [Mass playtest](docs/moving-anchors.md) · [Status](docs/status.md) · [Docs](docs/README.md) · [Prototype archive](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive)
