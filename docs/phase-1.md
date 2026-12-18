# Phase 1 · Launch and relaunch

[Status](status.md) · [Prototype sequence](prototype-01.md) · [Why these controls](experiments.md)

**Playtest question** — Can you choose a left or right opening, skate across the room and launch again from wherever you stop?

## Run

Extract the project ZIP or clone the repository. In Godot 4.8 Standard, import [project.godot](../project.godot) and press Play (F5). The [launch room](../room/launch_lab.tscn) is the main scene. Use landscape orientation. No plug-ins, C# tools or asset packs are needed.

| Action | Controller | Keyboard and mouse | Touch |
| --- | --- | --- | --- |
| Aim freely | Right stick | Mouse or WASD | Drag in the room |
| Left / right line | LT / RT | Left / right click or Q / E | Lower left / right pads |
| Reset | Y or top face button | R | Upper left panel |

Esc frees the desktop mouse. Click to capture it again.

## First run

1. Aim at the left wall near **03**. Tap LT. Aim at the right wall near **06** and tap RT. The room braces you automatically. Try the opposite trigger order next time.
2. **Press again** and hold both triggers until both meters fill. Let go. The load stays put. Each meter shows the actual cable length in metres and the fraction of full tension. Holding either side separately changes its share of the pull. A held firing press only attaches.
3. Look at the far wall. The white reticle aims a grapple. The green ring predicts the next contact or the stopping point of a short launch. EXIT shows the forecast speed when the cables let go. The overhead map keeps the start at the bottom. The white arrow shows your view direction and the green line shows your route.
4. **Tap both triggers together** to release the brace. The cables pull briefly and drop automatically. A single tap drops just that line and clears the stored load. If both pulls cancel, replace one anchor or change the balance. A weak shot may stop before reaching a wall.
5. Watch the first rebound without turning. Drag should stop you in the room. Aim back toward the starting end and launch again without resetting.

For the right route, mirror the two anchor distances. The numbers and wall bands are landmarks. You can still attach to the ceiling and floor. Only the horizontal component of the pull sets your heading. Your height never changes. For this launch test, leave the lines free during the glide. The [Phase 2 test](phase-2.md) adds in-flight grapples.

## Compare distance and tension

Aim level and set both anchors beside matching numbers on opposite walls. Try **03** on both sides, then **05**. Use full tension each time and compare EXIT. The longer pair should give a faster straight launch. Repeat the second setup at half tension. The speed should drop. Try aiming steeply upward or downward to see how the [angle and distance interact](experiments.md).

## One adjustment to try

Open the launch scene and select **Glide**. Change **Drag** from **3.2** to **2.8** in the Inspector, save and replay the same launch. The player should coast farther after the first rebound. Restore 3.2 for the [current playtest](phase-2.md).

| Scene node | Inspector controls |
| --- | --- |
| LaunchLab / Chamber | Start distance, lateral offset, fixed eye height (default 1.65 m) and [room and bumper settings](experiments.md#arena-and-glide) |
| Controls | Stick speed, dead zone, mouse and touch sensitivity |
| Slingshot | Tap timing, load duration, thresholds, player mass, full tension per line and strain at full load |
| Glide | Drag, drag taper, peak speed, rebound speed retention, radius and stopping threshold |
| View / Overlay / Instruments / Feedback | Field of view, overhead map opacity and sound level on their respective nodes |

The initial hold threshold is 0.21 s. Both loaded taps must finish within 0.17 s of each other. These values are provisional. If a launch accidentally detaches one line, try changing **Pair Window** before changing the hold threshold.

## Verification

Run `godot --headless --script res://tests/phase_1.gd` from the root. The [test suite](../tests/phase_1.gd) exercises the scene, input mappings, launch, cancellation, rebound, prediction and relaunch. It compares first hits and stopping points across 150 seeded trajectories at different step sizes.

In the original 42 × 26 m regression room with constant drag, the reference shot uses 55° left and 20° right at full load. It exits at about 25.4 m/s, hits about 5.5 m left of the seam and stops about 24.1 m down the room. Mirroring the angles hits the right band. The suite also checks steep floor and ceiling grabs, fixed eye height, sideways rebounds, cable energy and predicted exit speed. The checks use simulated input. Physical controller feel and tablet performance still need a playtest.
