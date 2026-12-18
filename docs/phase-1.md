# Phase 1 · Launch and relaunch

[Status](status.md) · [Prototype sequence](prototype-01.md) · [Why these controls](experiments.md)

**Playtest question** — Can you choose a left or right opening, skate across the room and launch again from wherever you stop?

## Run

Extract the project ZIP or clone the repository. In Godot 4.8 Standard, import [project.godot](../project.godot) and press Play (F5). The [launch room](../room/launch_lab.tscn) is the main scene. Use landscape orientation. No plug-ins, C# tools or asset packs are needed.

| Action | Controller | Keyboard and mouse | Touch |
| --- | --- | --- | --- |
| Aim freely | Right stick | Mouse or WASD | Drag in the room |
| Left / right line | LT / RT | Left / right click or Q / E | Lower left / right pads |
| Clear both at rest | B | B | Clear Both |
| Cut the left line | X | X | Cut Left |
| Cut the right line in motion | B | B | Cut Right |
| Restart the room | Y or top face button | R | Upper left panel |

Esc frees the desktop mouse. Click to capture it again.

## First run

1. Aim level at **03** on the left wall. The green circle means the visible point is usable. A red X means it is out of reach or too nearly vertical. Tap LT, then aim at **07** on the right wall and tap RT. The room braces you automatically.
2. Hold both triggers. The last part of the charge takes longer. You can also keep both firing presses held after setting the second point. To cancel, press B before letting go. Both lines retract and you stay where you are.
3. While holding, look at the green trajectory ring and check EXIT for the predicted speed. The white arrow on the map follows your view. Release one trigger early to freeze that side while the other continues to load.
4. **Release both to launch.** The final release starts the pull if both lines have enough tension. There is no second tap. Weak or opposing loads can keep you braced. Clear and try a different balance.
5. Watch the first rebound without turning. Wait for the glide to stop, aim back toward the starting end and use the same launch again.

For the right route, mirror the two anchor distances. The numbers and wall bands are landmarks. You can still attach to the ceiling and floor. Only the horizontal component of the pull sets your heading. Your height never changes. For this launch test, leave the lines free during the glide. The [Phase 2 test](phase-2.md) adds in-flight grapples.

## Compare distance and tension

Aim level and set both anchors beside matching numbers on opposite walls. Try **03** on both sides, then **05**. Use full tension each time and compare EXIT. The longer pair should give a faster straight launch. Repeat the second setup at half tension. The speed should drop. Try aiming steeply upward or downward to see how the [angle and distance interact](experiments.md).

## One adjustment to try

Open the launch scene and select **Glide**. Change **Drag** from **3.2** to **2.8** in the Inspector, save and replay the same launch. The player should coast farther after the first rebound. Restore 3.2 for the [current playtest](phase-2.md).

| Scene node | Inspector controls |
| --- | --- |
| LaunchLab / Chamber | Start distance, lateral offset, fixed eye height (default 1.65 m) and [room and bumper settings](experiments.md#arena-and-glide) |
| Controls | Cut buttons, stick speed, dead zone, mouse and touch sensitivity |
| Slingshot | Hold threshold, load duration, resistance, maximum reach, player mass, full tension per line and strain at full load |
| Glide | Drag, drag taper, peak speed, rebound speed retention, radius and stopping threshold |
| View / Overlay / Instruments / Feedback | Field of view, overhead map opacity and sound level on their respective nodes |

Tune the [loading curve and cable reach](experiments.md#loading-and-release) on Slingshot. Use the green reticle to check reach even while gliding.

## Verification

Run `godot --headless --script res://tests/phase_1.gd` from the root. The [test suite](../tests/phase_1.gd) exercises the scene, input mappings, launch, cancellation, rebound, prediction and relaunch. It compares first hits and stopping points across 150 seeded trajectories at different step sizes.

In the original 42 × 26 m regression room with constant drag, the reference shot uses 55° left and 20° right at full load. It exits at about 25.4 m/s, hits about 5.5 m left of the seam and stops about 24.1 m down the room. Mirroring the angles hits the right band. The suite also checks steep floor and ceiling grabs, fixed eye height, sideways rebounds, cable energy and predicted exit speed. The checks use simulated input. Physical controller feel and tablet performance still need a playtest.
