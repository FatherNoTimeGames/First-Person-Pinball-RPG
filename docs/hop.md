# Phase 2.4 · Directional hop

**Playtest question** · Can you hop out of a collision or widen a turn without losing the direction or the cable you meant to keep?

**Confirmed** · The hop replaces the short sideways dash. It works in every direction from rest, in a glide, while charging, during the powered launch, while swinging or reeling, and during a quick pull. See [project status](status.md) for the promotion to main.

## Inputs to try

- Flick the left stick and center it for another hop. Up goes along your glide, down goes against it and diagonals combine the two axes. At rest, forward follows your view across the floor.
- When charging, keep using left and right to adjust the launch line. Click the stick in the desired direction to hop, or hold the click first and then tilt. This keeps ordinary heading adjustments from triggering a hop.
- On a keyboard, tap the arrow keys, combining two for a diagonal. While charging, hold Space with the arrows to hop. On touch, swipe from the **HOP** pad. The two **LEAN** buttons still aim a charged launch.

## Behavior and tuning

**Provisional** · Keep the floor constraint and steady view. A short push, glide and settling sound suggest a hop. A hop covers 1.65 m in 0.20 s. Set **Hop Distance** and **Hop Seconds** on [Glide](../player/glide.gd). A sweep clips the displacement at the first obstacle. Normal glide, impacts and cable forces continue independently.

Only the extra route length caused by moving outward during a hop pays out more cable. The attached line can extend beyond 56 m. Passing around a bumper counts its wrap. Moving closer takes the extension back up. Releasing the cable clears it and new shots still have the normal reach. The HUD shows the live limit. An ordinary overrun still cuts without a kick.

## Hands-on checks

1. Hop diagonally from rest, then glide with your view turned sideways. Check that the same up input follows travel once moving. Compare a sideways hop to a bumper pull that turns you.
2. Charge on a bumper and adjust the launch heading. Let the stick center, hold the stick click and hop away. Check the charge, then release and try another hop during the pull.
3. Hook a wall near maximum reach. Hop away, check the length readout, then reel back. Repeat with the cable wrapped around a post. Try a hop across a wall or pillar at speed.

**Playtest feedback** · The movement feels good. Replace the L3 gesture in the [next launch control trial](launch-controls.md). Keep the rest of the 2.4 hop behavior as the baseline.
