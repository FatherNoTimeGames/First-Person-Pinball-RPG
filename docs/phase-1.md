# Phase 1 · Launch and relaunch

[Status](status.md) · [Prototype sequence](prototype-01.md) · [Why these controls](experiments.md)

**Playtest question** — Can you pick a high or low opening, fly it and launch again from wherever you stop?

## Run

Extract the project ZIP or clone the repository. In Godot 4.8 Standard, import [project.godot](../project.godot) and press Play (F5). The [launch room](../room/launch_lab.tscn) is the main scene. Use landscape orientation. No plug-ins, C# tools or asset packs are needed.

| Action | Controller | Keyboard and mouse | Touch |
| --- | --- | --- | --- |
| Aim freely | Right stick | Mouse or WASD | Drag in the room |
| Left / right line | LT / RT | Left / right click or Q / E | Lower left / right pads |
| Reset | Y or top face button | R | Upper left panel |

Esc frees the desktop mouse. Click to capture it again.

## First run

1. Aim at the ceiling halfway down the room. Tap LT. Aim at the floor near the far end and tap RT. The room braces you automatically. Try the opposite trigger order next time.
2. **Press again** and hold both triggers until both meters fill. Let go. The load stays put. Holding either side separately changes its share of the pull. A held firing press only attaches.
3. Look at the far wall. The white reticle aims a grapple. The green ring predicts the next contact or the stopping point of a short launch. The upper-right side view keeps the path visible behind you. It shows your position as a white dot.
4. **Tap both triggers together** to launch. A single tap drops just that line and clears the stored load. If both pulls cancel, replace one anchor or change the balance. A weak shot may stop before reaching a wall.
5. Watch the first rebound without turning. Drag should stop you in the room. Aim back toward the starting end and launch again without resetting.

For the low route, reverse the ceiling and floor distances. The wall bands are paint. The cables can attach anywhere on the room with a usable pull. In this checkpoint, triggers are available at rest. There is no in-flight grapple yet.

## One adjustment to try

Open the launch scene and select **Glide**. Change **Drag** from **6** to **5** in the Inspector, save and replay the same launch. The player should coast farther after the first rebound. Restore 6 before running the reference checks.

| Scene node | Inspector controls |
| --- | --- |
| LaunchLab / Chamber | Start coordinates on the plane and room dimensions in metres |
| Controls | Stick speed, dead zone, mouse and touch sensitivity |
| Slingshot | Hold threshold, paired tap window, load duration, minimums and speed per line |
| Glide | Drag, rebound speed retention, radius and stopping threshold |
| View / Overlay / Instruments / Feedback | Field of view, side view opacity and sound level on their respective nodes |

The initial hold threshold is 0.21 s. Both loaded taps must finish within 0.17 s of each other. These values are provisional. If a launch accidentally detaches one line, try changing **Pair Window** before changing the hold threshold.

## Verification

Run `godot --headless --script res://tests/phase_1.gd` from the root. The [test suite](../tests/phase_1.gd) exercises the scene, input mappings, launch, cancellation, rebound, prediction and relaunch. It compares first hits and stopping points across 150 seeded trajectories at different step sizes.

At default tuning, the reference high shot uses 30° up and 16° down at full load. It exits at about 25.8 m/s, hits about 4 m above the seam and comes to rest about 19.4 m down the room. Mirroring the angles hits the low band. The checks use simulated input. Physical controller feel and tablet performance still need a playtest.
