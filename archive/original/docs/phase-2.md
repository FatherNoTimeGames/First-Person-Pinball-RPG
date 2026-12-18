# Phase 2.2 · Carve and release

[Project status](status.md) · [Launch controls](phase-1.md) · [Update instructions](updates.md)

**Playtest question** — Can you deliberately choose a wide or tight turn, call your exit and carry speed through the release?

## First run

The [expanded arena](experiments.md#arena-and-glide) has twelve red bumpers. You can grapple anywhere on their exposed surfaces. The red circles on the map show their positions. The center lane is open.

1. Stand at the start and aim level at the middle of the nearest left and right bumpers. Tap LT on the left, then RT on the right. [Load both lines](phase-1.md) fully and release both triggers. Coast straight through the middle. Notice how long you have to pick the next anchor.
2. Reset with Y and repeat. Look right before releasing the brace. When the first right bumper comes alongside, tap RT to catch it. Leave the line long for a wide carve. Call your exit, press B to cut the line and compare the catch and exit speeds.
3. Repeat that catch, let the firing press up and **hold RT again** to reel. Release to pause winding, hold again to resume or press B to cut loose. Compare the turn at the same point in time.
4. Try the left side with LT and cut with X. For a two-line pass, cut one while reeling the other. For a straight wall-to-wall launch use the matching **05** marks at full load.

Mouse buttons, Q and E, and the two lower touch pads follow the same rules. Looking never steers the glide. If drag stops you, existing anchors stay set with their load cleared. Set any missing line and use the normal standstill launch.

## Check wrapping and range

Catch the near side of a bumper, keep the line long and pass around its edge. Follow the moving contact point. Turn back across the same path or rebound and watch the line straighten. Try a wall catch that takes the cable across a bumper. Check the map for the bend and compare the tension while reeling.

Try aiming down the center at the distant end wall, then at the first bumper. Expect a red X, then a green circle. For a range test, catch a wall close to the reach limit as you move away. Only the overextended cable should drop. [Reach and geometry](experiments.md#wrapping-and-reach)

## Read the guides

- **Solid purple** predicts staying connected with the current reel state for up to 0.85 seconds or the first contact.
- **Dashed green** shows the exit if every attached line were cut now. The green ring marks the next contact or stop. With two lines this means releasing both. Neither line depends on a simultaneous release input in motion.
- The overhead view keeps both paths visible when looking away. Its white pointer follows your view. The meters show actual cable span in metres and moving tension in kilonewtons. The tension bar fills at the reel's stall load. At rest the meters return to launch percentages.

## One adjustment to try

Select **LaunchLab** and expand **Swing** in the Inspector, or open [swing_defaults.tres](../player/swing_defaults.tres) directly. Set **Arc Push** from 10 to 0 and repeat the wide turn. At zero the line redirects you and drag costs speed. Restore 10 to try the assisted turn. [Swing tuning](experiments.md) describes the other controls.

## Verification

Use Godot 4.8 and run all four original suites from the project root. The [single-grapple scene](single-grapple.md) has its own controls and test suite.

```sh
godot --headless --script res://tests/phase_1.gd
godot --headless --script res://tests/phase_2.gd
godot --headless --script res://tests/phase_2_1.gd
godot --headless --script res://tests/phase_2_2.gd
```

The [live arena checks](../tests/phase_2_2.gd) cover the new controls, both opening directions, the range cutoff, two simultaneous bends and a rebound that clears a temporary anchor.

The [Phase 2.1 reference test](../tests/phase_2_1.gd) measures 104.34 m in 8.66 s from a 25 m/s coast in the center lane. The same starting speed with the former constant drag would take 52.08 m on open floor. The first bumper pair at full load gives about 23.1 m/s. Catch the right bumper one second after triggering the launch and compare after half a second.

| Trial | Catch | Exit | Turn |
| --- | --- | --- | --- |
| Hold the radius | 21.1 m/s | 22.7 m/s | 50° |
| Reel after latching | 21.1 m/s | 25.6 m/s | 65° |

The two earlier suites keep the 42 × 26 m room and original constant drag for comparisons. In the original [matched test](../tests/phase_2.gd), both runs start at 22 m/s with a side anchor 13 m away. After 0.60 seconds, the long line turns about 59° at 23.8 m/s. Holding to reel after firing turns about 75° at 27.5 m/s. These are reference outcomes for the provisional settings. They do not establish controller comfort. Record the first point where the result surprised you.
