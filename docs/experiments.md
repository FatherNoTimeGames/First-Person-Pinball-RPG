# Experiments and tuning

[Prototype 01](prototype-01.md) · [Design direction](design.md)

**Phase 1** implements the first standstill trial. Tuning is provisional. See the [launch guide](phase-1.md) for the controls and test setup. Phase 2 adds the [carve trial](phase-2.md). Later tests remain proposals.

## First decision to test · How does the player let go?

At rest, dropping two cables before they have done any work leaves the player at rest. Separate releasing the brace from ordinary detachment. The same rule must work in open space and at the starting end.

**Confirmed for the first playable test with two fixed surfaces.**

1. Set each line independently. For this trial a held firing press only fires. Let it up and hold again to reel. This leaves time to aim the second shot.
2. At rest with both lines set, brace automatically. Hold either trigger to reel against the brace and load that side. Release it to stop reeling and keep the line attached. Loading the other side changes the forecast. Show the two loads separately.
3. With both lines loaded, try tapping both triggers together. Release the brace and let the two lines accelerate the player before they detach together. The laser shows that same result before the taps. A weak pull previews a short glide. If the pulls almost cancel, keep the brace until the player adjusts. Never substitute camera forward.
4. Outside this loaded state, ordinary taps stay independent. During loading, try a lone tap to drop that line and cancel the brace safely. Check that the other stays attached and a slightly staggered pair of taps does not spoil a launch.

**Why start here?** Both trigger releases still stop reeling. The player can pause to read the laser. The cost is distinguishing a paired tap from two separate actions. Keep any timing allowance local to the braced state so an ordinary swing exit stays responsive.

**Alternative if it fails**

- If paired taps are awkward, try releasing both triggers after a deliberate two-line hold. This is one continuous gesture but risks launching when the player meant to stop reeling. Test asymmetric loading and partial release before adopting it.

## How the launch works

**Confirmed direction** · Distance and tension both matter. **Provisional model** · Each line behaves like an elastic cable. The [launch simulation](../player/elastic_launch.gd) measures the full three-dimensional distance from the player to each anchor. Loading shortens the unstretched length. At equal tension a longer cable stretches farther, stores more energy and can pull over a longer distance.

For a stretched length `d`, loaded force `F` and axial rigidity `EA`, the unstretched length is `L = d / (1 + F / EA)`. The initial stored energy is `F × (d − L) / 2`. During the pull the current tension is `max(0, EA × (current length / L − 1))`. The two forces point toward their individual anchors. Only their horizontal sum accelerates the player. Equal opposing pulls can cancel even with substantial energy stored.

The launch preview and the release use the same sampled path. Drop both lines when they stop adding speed or on first contact with a wall or bumper, with a two-second simulation limit. A cable that goes slack contributes zero force. The player coasts from the release point and drag then applies. This first test uses ideal massless cables, fixed height and no damping during the pull. Material properties, player mass and the automatic release timing are tuning choices.

## Arena and glide

**Confirmed direction** · The first carve room left too little time to choose another line. Give the player more space and gentler resistance. Keep the elastic launch settings, reel, arc assist and rebound retention. Longer lines can still produce a faster launch at equal load.

**Provisional Phase 2.1 layout** · The floor grows from 42 × 26 m to 108 × 60 m. Height stays at 18 m. Four mirrored pairs of fixed cylinders give close targets even in the wider chamber. Leave the center lane clear. Each accepts a grapple at the visible surface and reflects the player's velocity about the contact normal with the same 85% speed retention as the walls. There is no additional kick or score.

**Provisional glide** · [Glide](../player/glide.gd) applies 3.2 m/s² of drag at and above 24 m/s. Below that speed the braking force eases linearly with speed, approaching 2.56 m/s² near rest. This gives the player longer to choose a grapple and keeps a finite stop. A rebound or a release uses the new speed immediately. The forecast integrates the same curve and sweeps the same body radius against the walls and [bumpers](../room/bumper_field.gd).

- On **Glide**, tune **Drag** for peak deceleration, **Peak Speed** for where the taper begins and **Drag Taper** for the fraction removed near rest. Set the taper to 0 for constant drag. The earlier value was 6 m/s².
- On **Chamber**, change **Bumpers Enabled**, **Bumper Radius**, **Bumper Height** or **Bumper Pairs**. Each pair uses distance down the room and lateral offset in metres. Pairs without room for the player to pass are skipped. Restart the scene after edits.

## Carving and reeling

**Phase 2, provisional tuning.** The [swing model](../player/swing.gd) sets each moving line's rest length to its actual 3D span on attachment. A shortening gap creates slack. As the cable stretches, a spring and radial damping oppose separation. A slack cable cannot push, pull or provide assist. Steep pulls keep only their horizontal force. Physical tension from both lines adds before each motion step. The player stays level. A wall or bumper contact can rebound while the line remains attached.

An ordinary swing has less give than the loaded slingshot. The default strain under the same reference force is 3.5% during a swing and 25% when deliberately loaded. Adjust Swing Strain and Damping Ratio to compare catch and wobble. Reel Speed shortens the rest length at up to 6 m/s. Minimum Radius protects close passes. Reel Stall Load slows the winch under heavy tension, especially between opposing lines.

Arc Push is an explicit powered assist so a wide zero-gravity carve can gain speed. It follows existing tangential travel under tension and fades out near Assist Limit. Two lines share one assist budget. Reeling can also do work. There is no boost on detach. Show Arc toggles the attached preview. Preview Seconds controls its horizon. The forecast simulates copies of the current lines and body with the same motion and collision rules as play.

## Read the motion

- **Horizontal aim projection.** Keep the grapple attached to the point under the reticle. Resolve each force in 3D before projecting it onto the floor. Looking higher or lower to choose a different anchor can change the pull. Looking away after latching leaves the shot unchanged. Phase 1 ignores anchors within 5 cm horizontally of the player, where a nearly straight up or down shot has no clear horizontal direction. This cutoff is provisional.
- **Forecast.** Test the solid attached arc against the dashed immediate exit. With two lines, label this as releasing both. Dropping just one can still leave a curved path. Stop at first contact and try an edge cue when travel leaves the screen. Compare with the travel laser alone.
- **Side tugs.** Try a quarter-turn left or right relative to travel across the floor. Predict the side before pressing, then repeat after a rebound and a view turn. Test a nearby clear surface first. Compare a short tug with a longer, softer reach. Watch for a sharp kick at the start of a hold. Try no tug near zero speed before borrowing the last heading.

## Keep tuning independent

Expose frequent adjustments in the Godot Inspector. Add each group when its checkpoint needs it.

| Responsibility | What to vary independently |
| --- | --- |
| Controller | Tap window, hold threshold, trigger dead zone, turn duration and side selection. Both triggers use identical rules with separate state. |
| Motion and contact | Drag, rest threshold, player mass and rebound retention. Looking cannot write velocity. |
| Cable and launch | Reach, reel rate, stretch and damping, loaded stretch, launch strength and push along the arc. Test the push off and cap its contribution as speed rises. |
| Camera and cues | Look response, optional follow strength, preview length and exit cue. Forecast from the same motion rules as play. |
| Enemy body and behavior | Change mass on the same body. Later vary prediction, warning and recovery without editing the grapple. |
| Combat, later | Keep hit response and interrupt timing separate from movement and harmless collisions. Build no combat system for this test. |

For comparisons, briefly display speed at catch and just before and after detachment. Keep approach, anchor and release landmark fixed when changing one setting. Use the difference between catch and exit to judge acceleration, and the difference across detachment to catch a hidden boost or speed loss.

## Reference checks

- [Pinball Panic](https://akuparajams.itch.io/pinball-panic) puts a first-person grapple in a score arena. The useful test here is whether a player can repeat a chosen exit with no bumper reward.
- A [developer's grapple notes](https://coolasjake.github.io/projects/grappling-hooks.html) describe bounce during retraction. Check that the line settles after reeling stops before increasing launch stretch.
- One [A Story About My Uncle player review](https://steamcommunity.com/app/278360/negativereviews/?browsefilter=toprated) describes difficulty judging reach. Ask the player to call a near miss before firing.
- [Frogbeerr's Godot demo](https://github.com/Frogbeerr/godot-rigidbody2d-grappling-hook-demo) uses a single grappling hook with automatic pulling and a separate stop input. Its GPL-3.0 code is a reference only. It does not establish compatibility with the independent triggers and two-body pulls here. No dependency added.
