# Phase 2 · Carve and release

[Project status](status.md) · [Launch controls](phase-1.md) · [Update instructions](updates.md)

**Playtest question** — Can you deliberately choose a wide or tight turn, call your exit and carry speed through the release?

## First run

Use the [launch sequence](phase-1.md) in the 42 m long, 26 m wide room. Look level and put both lines near matching **04** marks on opposite walls for a straight start. Try about three quarters tension for more time to aim. Look right before tapping both triggers to launch. The short initial pull uses both lines. As soon as the HUD reads **COASTING**, either line can catch again.

1. As a number on the right wall comes alongside, tap RT on it. Let the cable catch. Look toward the far end while the turn develops. Before you tap RT again, call where the green ring will land. Check the catch and exit speeds.
2. Reset with Y. Repeat the approach and tap RT again at the same landmark. Release the firing press and **hold RT again** to reel. Let go to pause winding without detaching. Hold again to resume or tap to cut loose.
3. Try a left turn with LT. Try catching a point ahead of you. You should coast until the slack runs out. For a two-line pass, set the other line while turning and tap just one off. The remaining line can still change your heading.

Mouse buttons, Q and E, and the two lower touch pads follow the same rules. Looking never steers the glide. If drag stops you, existing anchors stay set with their load cleared. Set any missing line and use the normal standstill launch.

## Read the guides

- **Solid purple** predicts staying connected with the current reel state for up to 0.85 seconds or the first contact.
- **Dashed green** shows the exit if every attached line were cut now. The green ring marks the next contact or stop. With two lines this means releasing both. Neither line depends on a simultaneous release input in motion.
- The overhead view keeps both paths visible when looking away. Its white pointer follows your view. The meters show actual cable span in metres and moving tension in kilonewtons. The tension bar fills at the reel's stall load. At rest the meters return to launch percentages.

## One adjustment to try

Select **LaunchLab** and expand **Swing** in the Inspector, or open [swing_defaults.tres](../player/swing_defaults.tres) directly. Set **Arc Push** from 10 to 0 and repeat the wide turn. At zero the line redirects you and drag costs speed. Restore 10 to try the assisted turn. [Swing tuning](experiments.md) describes the other controls.

## Verification

Use Godot 4.8 and run both suites from the project root.

```sh
godot --headless --script res://tests/phase_1.gd
godot --headless --script res://tests/phase_2.gd
```

In the default [matched test](../tests/phase_2.gd), both runs start at 22 m/s with a side anchor 13 m away. After 0.60 seconds, the long line turns about 59° at 23.8 m/s. Holding to reel after firing turns about 75° at 27.5 m/s. These are reference outcomes for the provisional settings. They do not establish controller comfort. Record the first point where the result surprised you.
