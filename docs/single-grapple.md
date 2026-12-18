# Hyperbounce · Single grapple

The [current playtest](hop.md) adds a hop to the square room. The [next launch control trial](launch-controls.md) records a planned change to the current controls described here. The arena test asks whether you can catch the cylinder you intend and control your exit as speed builds.

**Confirmed** · LT and RT share one aimed grapple. The first squeeze owns the action through release. If both overlap, release and press the second one again before it can act. After pausing a reel, either trigger can resume it. LB and RB still pull to the sides of travel. Looking around never steers your glide.

## Phase 2.3 · Square arena trial

The original single-line controls and quick pulls felt good in play. Keep the side-pull timing and launch strength. Open up the arena for longer approaches. **Provisional** settings for this pass follow.

- During charge, nudge the left stick to turn the straight launch guide. Center it to keep that angle. Release to commit. Only the component of cable force along that line accelerates the skates. B cancels the setup. The adjustment ramps up over 0.14 seconds to 36° per second at full deflection. Start with a ±30° range.
- Widen the room to 156 × 156 m. Six red bumpers stay 5 m across and 3.2 m high. Four blue pillars are 5 m across. Four gold poles are one third that diameter. Both support types reach the 18 m ceiling. All three accept anchors, wrap the cable and block movement.
- Give near misses a small correction toward a visible cylinder. Direct hits keep their exact contact. Aim assistance leaves the view alone. A small green ring marks a corrected contact near the reticle. Try 2.25° beyond a visible edge for LT/RT and 12° for LB/RB. A miss still reaches ordinary surfaces within cable range.
- Reduce the powered push, reel speed and glide drag. Let a powered carve continue building speed past the former assist cutoff. Ordinary rebounds carry 90% of impact speed. Red bumpers alone send you off at 150% of impact speed. Each red bumper needs 0.20 seconds clear of contact to recharge. A faster repeat hit on that same bumper gets the ordinary rebound. This prevents an exactly aligned shot from multiplying speed indefinitely in a fraction of a second. Other bumpers stay armed.

## Run it

Follow the [installation steps](../README.md). Tap the regular Play button in Godot. The project starts directly in [Single Grapple](../single_grapple/single_grapple.tscn).

| Action | Controller | Keyboard and mouse |
| --- | --- | --- |
| Aim | Right stick | Mouse or WASD |
| At rest, charge and release to launch | Hold LT or RT, then release | Hold right mouse or E, then release |
| Adjust the straight heading during charge | Left stick left/right | Left/right arrows |
| Catch and reel while moving | Hold LT or RT, release to stay hooked, hold again to resume | Right mouse or E |
| Cut the line or cancel a launch | B | B |
| While free, tug left/right or hold for a wider carve | LB / RB | Z / C |
| [Hop in any direction](hop.md) | Flick the left stick, then center | Arrow keys |
| Hop during charge | Click the stick and tilt | Space with arrow keys |
| Restart the room | Y | R |

On touch, swipe from the hop pad and use the labeled buttons for other actions. Drag outside them to aim. Tap the top-left panel to restart.

## What to try

1. Aim at the first red bumper until the reticle turns green. Charge fully and release with the stick centered. Reset and nudge the left stick to clear its edge. Let the stick center before firing. The green guide should hold the same direction and predict your first contact or stop. The cable accelerates you until the stretch runs out or you hit something. Keep the exit velocity.
2. Aim across your glide. Hold RT, release it, coast toward the anchor and squeeze LT. There should be a pull right away even after closing a long gap. Purple shows the attached path. Green shows where a cut would take you. Watch the line wrap and unwind. The normal limit is 56 m of routed cable. A [hop](hop.md#behavior-and-tuning) can temporarily extend it. B cuts without adding a kick.
3. While free, look sideways and tap LB. Then try holding it. Compare that heading change to a sideways left-stick flick, which moves you into a parallel lane. Repeat to the right. Check whether either action is easy to trigger by mistake.

**Provisional** · A short press at rest that cannot launch keeps the anchor. Quick pulls aim to the side of travel, favor a nearby cylinder and fall back to the wall or floor. A tap turns sharply and lets go. A hold reaches farther in open space, then holds a smooth bend until release. Center the stick after steering before flicking to hop.

**Open** · Check how easily you can aim past a pole to the floor. Revisit steering strength, hop gesture and side targeting after a controller playtest. **Deferred** · Two-bumper reversal, quick turn, enemies and combat.

## Tuning and checks

Change one Inspector setting at a time in the single-grapple scene. To try a slower heading adjustment, select **Grapple** and lower **Steering Rate** from 36 to 24 degrees per second. Neutral launches still follow the anchor.

| Node | Starting values |
| --- | --- |
| [SingleGrapple](../single_grapple/lab.gd) and [Chamber](../room/chamber.gd) | Aim Assist Degrees controls the reticle margin. Chamber holds room dimensions, three sets of obstacle pairs and the pole radius ratio. |
| [Grapple](../single_grapple/grapple.gd) | Charge takes 1.65 s. Elastic work depends on cable length and tension. Reel Speed is 5 m/s. Reel Acceleration keeps a powered pull while closing quickly until the minimum radius. Arc Push drops from 10 to 8.5 m/s² and Reel Acceleration from 12 to 10 m/s². Steering Rate, Steering Ramp and Steering Limit control the straight guide. |
| [Corrections](../single_grapple/corrections.gd) | Tap turns up to 16°. Hold begins at 0.14 s. Side rays aim 8 m or 23 m away. Side Assist Degrees adjusts their margin independently. Quick pulls require 1 m/s. |
| [Controls](../single_grapple/controls.gd) | A flick crosses 78% stick deflection in any direction. Return to the stick dead zone to rearm. |
| [Glide](../player/glide.gd) | Peak drag drops from 3.2 to 3.0 m/s² with the same taper. Rebound Retention, Bumper Rebound and Bumper Reset Seconds control impacts. |

A normal swing takes up cable as the path shortens. Either trigger resumes at the current length. A held bumper uses the same routed swing without the winch. The [hop](hop.md) works during either action. The guide accounts for the remaining hop distance.

Run `godot --headless --script res://tests/single_grapple.gd` from the project root for the [movement checks](../tests/single_grapple.gd). The physical controller and tablet still need a hands-on test.
