# HyperTension · Grapple controls

[Launch and tension](launch-controls.md) · [Hop](hop.md) · [Moving anchors](moving-anchors.md)

**Confirmed** · Aim with one sight. RT can grab a surface or an enemy. A moving enemy catch automatically transfers to LT. This leaves RT available for a separate movement cable and keeps side pulls available. See [towing while carving](handling.md) for the playtest.

**Provisional** · With no enemy in tow, LT still mirrors RT and the first squeeze owns the movement reel until released. Catching an enemy directly with LT starts reeling immediately. During a tow, RT and side pulls target scenery only. At rest, an enemy can still serve as a [launch anchor](launch-controls.md).

## Square arena

The original single-line controls and quick pulls felt good in play. Keep the side-pull timing and launch strength. **Provisional** settings follow.

- The straight guide ramps up over 0.14 seconds to 36° per second at full deflection, with a ±30° limit. Center the stick to retain the selected angle. Only the component of cable force along the chosen heading accelerates the skates during launch.
- The room is 200 × 200 m. Six red bumpers stay 5 m across and 3.2 m high. Four blue pillars are 5 m across. Four gold poles are one third that diameter. Both support types reach the 18 m ceiling. All three accept anchors, wrap the cable and block movement.
- [Lock-on](handling.md) uses a second sight for visible lock points. LB/RB retain a 12° side assist.
- Reduce the powered push, reel speed and glide drag. Let a powered carve continue building speed past the former assist cutoff. Ordinary rebounds carry 90% of impact speed. Red bumpers alone send you off at 150% of impact speed. Each red bumper needs 0.20 seconds clear of contact to recharge. A faster repeat hit on that same bumper gets the ordinary rebound. This prevents an exactly aligned shot from multiplying speed indefinitely in a fraction of a second. Other bumpers stay armed.

## Run it

Follow the [installation steps](../README.md). Tap the regular Play button in Godot. The project starts directly in [Single Grapple](../single_grapple/single_grapple.tscn).

| Action | Controller | Keyboard and mouse |
| --- | --- | --- |
| Aim | Right stick | Mouse or WASD |
| At rest, grapple and build tension | Hold LT or RT | Hold right mouse or E |
| Ease tension while staying attached | Release the initiating trigger | Release the initiating input |
| Adjust the heading during windup | Hold the other trigger and steer left/right | Shift and left/right arrows |
| Launch at the current tension | A | Space |
| Fire while gliding, hold to reel scenery | RT | Right mouse or E |
| Reel a caught enemy and steer it with look | Hold LT | Hold Q |
| Release the enemy with its current momentum | X | X |
| Cut the movement line or cancel a launch | B | B |
| Tug left/right or hold for a wider carve while free or towing | LB / RB | Z / C |
| [Hop in any direction](hop.md) | Flick the left stick, then center | Arrow keys |
| Restart the room | Y | R |
| Skip or replay the [tutorial](tutorial.md) | Menu / Start | T |

On touch, hold GRAPPLE to charge and release to ease tension. Use LEAN L/R during windup, swipe from the hop pad to hop, and tap LAUNCH to commit. For a moving catch use GRAPPLE, then REEL and DROP for the enemy. CUT still releases the movement cable. Drag outside the pads to aim. Tap the top-left panel to restart.

## What to try

1. Aim at the first red bumper until the reticle turns green. Charge fully and press A with the stick centered. Reset, hold both triggers and steer to clear its edge. Center the stick before firing. The green guide should hold the same direction and predict your first contact or stop. The cable accelerates you until the stretch runs out or you hit something. Keep the exit velocity.
2. Aim across your glide. Hold RT, release it, coast toward the anchor and squeeze LT. There should be a pull right away even after closing a long gap. Purple shows the attached path. Green shows the free glide with all cables released. Watch the line wrap and unwind. The normal limit is 56 m of routed cable. A [hop](hop.md#behavior-and-tuning) can temporarily extend it. B cuts without adding a kick.
3. While free, look sideways and tap LB. Then try holding it. Compare that heading change to a sideways left-stick flick, which moves you into a parallel lane. Repeat to the right. Check whether either action is easy to trigger by mistake.

**Provisional** · Quick pulls aim to the side of travel, favor a nearby cylinder and fall back to the wall or floor. A tap turns sharply and lets go. A hold reaches farther in open space, then holds a smooth bend until release. Center the stick after steering before flicking to hop.

**Open** · Check how easily you can aim past a pole to the floor and distinguish the two [moving anchors](moving-anchors.md). **Deferred** · Two-bumper reversal, quick turn, enemy attacks and combat.

## Tuning and checks

Change one Inspector setting at a time in the single-grapple scene. To try a slower heading adjustment, select **Grapple** and lower **Steering Rate** from 36 to 24 degrees per second. Neutral launches still follow the anchor.

| Node | Starting values |
| --- | --- |
| [SingleGrapple](../single_grapple/lab.gd) and [Chamber](../room/chamber.gd) | Aim Assist Degrees controls the reticle margin. Chamber holds room dimensions, three sets of obstacle pairs and the pole radius ratio. |
| [Grapple](../single_grapple/grapple.gd) | Charge takes 1.65 s. Unload Seconds defaults to 2 s. Elastic work depends on cable length and tension. Reel Speed is 5 m/s. Reel Acceleration keeps a powered pull while closing quickly until the minimum radius. Arc Push is 8.5 m/s² and Reel Acceleration is 10 m/s². Steering Rate, Steering Ramp and Steering Limit control the straight guide. |
| [Corrections](../single_grapple/corrections.gd) | Tap turns up to 16°. Hold begins at 0.14 s. Side rays aim 8 m or 23 m away. Side Assist Degrees adjusts their margin independently. Quick pulls require 1 m/s. |
| [Controls](../single_grapple/controls.gd) | A flick crosses 78% stick deflection in any direction. Return to the stick dead zone to rearm. |
| [Glide](../player/glide.gd) | Peak drag is 3.0 m/s². Rebound Retention, Bumper Rebound and Bumper Reset Seconds control impacts. |

A normal swing takes up cable as the path shortens. Reeling resumes at the current length. A held bumper uses the same routed swing without the winch. The [hop](hop.md) works during either action. The guide accounts for the remaining hop distance.

Run the [handoff](../tests/handoff.gd), [handling](../tests/handling.gd), [movement](../tests/single_grapple.gd) and [mass](../tests/moving_anchors.gd) checks from the project root.

```sh
godot --headless --script res://tests/single_grapple.gd
godot --headless --script res://tests/moving_anchors.gd
godot --headless --script res://tests/handling.gd
godot --headless --script res://tests/handoff.gd
godot --headless --script res://tests/tutorial.gd
```

Use a physical controller and a tablet for the feel and performance checks.
