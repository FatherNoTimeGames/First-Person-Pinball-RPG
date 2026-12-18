# One grapple · Phase 2.2 comparison

**Playtest question** · Can you choose a launch, carve around a bumper and correct your exit with less effort using one cable? Keep the two-line [Carve Lab](phase-2.md) as the control. Try the same route in each before deciding which to develop further.

**Confirmed for this build** · RT operates the only aimed grapple. LB and RB handle quick side pulls. The second trigger is unused. Aiming still leaves velocity alone. Both scenes share the horizontal room, drag, swept collisions and bumper wrapping.

## Run it

Merge [Single-Grapple.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Single-Grapple.zip) into [Phase 2.2](updates.md). Open [single_grapple/single_grapple.tscn](../single_grapple/single_grapple.tscn) in Godot 4.8 and use **Run Current Scene** (F6). **Run Project** (F5) still opens the original two-grapple room with the stock settings.

| Action | Controller | Keyboard and mouse |
| --- | --- | --- |
| Aim | Right stick | Mouse or WASD |
| At rest, charge and release to launch | Hold RT, then release | Hold right mouse or E, then release |
| Curve while charging or during the powered pull | Left stick left/right | Left/right arrows |
| Catch and reel while moving | Hold RT, release to stay hooked, hold again to resume | Right mouse or E |
| Cut the line or cancel a launch | B | B |
| While free, tug left/right or hold for a wider carve | LB / RB | Z / C |
| While free, shift sideways without turning | Flick left stick sideways, center to rearm | Left/right arrows |
| Restart the room | Y | R |

Touch uses the labeled pads. Drag outside them to aim. Tap the top-left panel to restart.

## What to try

1. Aim at the first red bumper until the reticle turns green. Charge fully and release with the stick centered. Reset and repeat with some sideways lean. The green guide predicts the first contact or stop if you keep that lean. Try steering only after release. The cable accelerates you until the stretch runs out or you hit something. Keep the exit velocity.
2. Aim across your glide. Hold RT once, release it, coast toward the anchor and squeeze again. There should be a pull right away even after closing a long gap. Purple shows the attached path. Green shows where a cut would take you. Watch the line wrap and unwind. The only automatic break in a normal swing is beyond 56 m of total routed cable. B cuts without adding a kick.
3. While free, look sideways and tap LB. Then try holding it. Compare that heading change to a left-stick flick, which moves you into a parallel lane. Repeat to the right. Check whether either action is easy to trigger by mistake.

**Provisional** · A short press at rest that cannot launch keeps the anchor. Quick pulls use the first surface on a travel-relative ray angled down toward the floor. A tap turns sharply and lets go. A hold reaches farther in open space, then holds a smooth bend until release. A dash only offsets a free glide and stops at obstacles. Steering held through launch must return toward center before it can dash.

**Open** · Keep one or two grapples after comparing both rooms. Revisit steering strength, dash gesture, side targeting, timing and minimum speed after a controller playtest. **Deferred** · Two-bumper reversal, quick turn, enemies and combat.

## Tuning and checks

Change one Inspector setting at a time in the comparison scene. To try a gentler launch curve, select **Grapple** and lower **Steering Rate** from 72 to 45 degrees per second. Neutral launches still follow the anchor.

| Node | Starting values |
| --- | --- |
| [Grapple](../single_grapple/grapple.gd) | Charge takes 1.65 s. Elastic work depends on cable length and tension. Reel Speed is 6 m/s. Reel Acceleration keeps a powered pull while closing quickly until the minimum radius. Arc Push assists a wide turn. |
| [Corrections](../single_grapple/corrections.gd) | Tap turns up to 16°. Hold begins at 0.14 s. Side rays aim 8 m or 23 m away. A dash shifts 2.4 m over 0.14 s. Corrections require 1 m/s. |
| [Controls](../single_grapple/controls.gd) | A flick crosses 78% sideways deflection. Return to the stick dead zone to rearm. |
| [Glide](../player/glide.gd) | Shared collision and drag rules. Set overrides on the comparison scene to keep the original room unchanged. |

A normal swing takes up cable as the path shortens. Pressing RT resumes at the current length. A held bumper uses the same routed swing without the winch. RT, a bumper tug and a dash cannot open extra lines. During a dash the green guide shows the current glide and updates as the offset changes.

Run `godot --headless --script res://tests/single_grapple.gd` from the project root for the [comparison checks](../tests/single_grapple.gd). Keep the [original suites](phase-2.md) for regression testing. The physical controller and tablet still need a hands-on test.
