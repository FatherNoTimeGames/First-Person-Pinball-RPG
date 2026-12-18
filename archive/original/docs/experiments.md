# Experiments and tuning

[Prototype 01](prototype-01.md) · [Design direction](design.md)

**Phase 1** implements the first standstill trial. Tuning is provisional. See the [launch guide](phase-1.md) for the controls and test setup. Phase 2 adds the [carve trial](phase-2.md). A [separate one-line trial](single-grapple.md) tests a simpler launch, immediate reeling, side pulls and a dash. The two-line settings below still apply to the original room.

## Loading and release

**Phase 2.2 trial** · The earlier paired tap let the player inspect a stored charge. Releasing a held pair now fires the slingshot directly, removing the extra tap and the timing window. Both lines must have enough tension. Release one first to freeze that line while the other keeps charging. Launch on the last release. Focus loss, a controller disconnect or clearing the brace disarms the launch. Opposing pulls that cancel leave the player braced. [Input guide](phase-1.md)

**Provisional tuning** · Each winch tracks its own time under load. On **Slingshot**, **Hold Seconds** is the 0.21 s hold threshold and **Full Load Seconds** adds 1.65 s from empty to full. With normalized time `t` and **Load Resistance** `r`, tension is `t × (1 + r × (1 − t))`. At 0.65 resistance, equal quarters of the hold reach roughly 37%, 66%, 87% and 100%. Set resistance to zero for a linear comparison. The launch still uses the displayed tension. The full-force rating stays unchanged.

**Why separate cuts?** X and B let the player cut a swinging cable immediately, including mid-reel. B at rest clears a bad setup without sending the player back to the start. Check accidental launches and whether B changes jobs predictably as the player coasts to rest.

## Wrapping and reach

**Confirmed direction** · A bumper temporarily redirects the pull without replacing the original anchor. As the player passes the bumper, the last point of contact becomes the effective anchor. As the player swings back, each cleared contact falls away. The original latch stays put unless the player cuts it or the cable runs out.

**Provisional model** · [Cable routing](../player/cable_route.gd) measures the straight sections and circular arcs. It remembers which side of each bumper the cable took and updates the tangent to the player. Height contributes to the length. A high line can clear the cylinders or pass over a top rim. Guides have no friction. Slack exerts zero force. The launch, swing and both previews use the same geometry. The map shows the whole route and the first-person cable points toward its nearest contact.

**Provisional reach** · **Slingshot → Max Anchor Distance** starts at 56 m. This keeps both side walls and the first pair available from the start while ruling out shots straight to the far end. An initial hit must be within range. When the full path exceeds the limit, only that line drops. Test whether the extra length around a cylinder makes the cutoff feel too abrupt.

## How the launch works

**Confirmed direction** · Distance and tension both matter. **Provisional model** · Each line behaves like an elastic cable. The [launch simulation](../player/elastic_launch.gd) measures the full three-dimensional distance from the player to each anchor. Loading shortens the unstretched length. At equal tension a longer cable stretches farther, stores more energy and can pull over a longer distance.

For a stretched length `d`, loaded force `F` and axial rigidity `EA`, the unstretched length is `L = d / (1 + F / EA)`. The initial stored energy is `F × (d − L) / 2`. During the pull the current tension is `max(0, EA × (current length / L − 1))`. Each force points toward the nearest contact on that cable. Only their horizontal sum accelerates the player. Equal opposing pulls can cancel even with substantial energy stored.

The launch preview and the release use the same sampled path. Drop both lines when they stop adding speed or on first contact with a wall or bumper, with a two-second simulation limit. A cable that goes slack contributes zero force. The player coasts from the release point and drag then applies. This first test uses ideal massless cables, fixed height and no damping during the pull. Material properties, player mass and the automatic release timing are tuning choices.

## Arena and glide

**Confirmed direction** · The first carve room left too little time to choose another line. Give the player more space and gentler resistance. Keep the elastic launch settings, reel, arc assist and rebound retention. Longer lines can still produce a faster launch at equal load.

**Provisional Phase 2.2 layout** · The floor grows from 108 × 60 m to 156 × 84 m. Height stays at 18 m. Six mirrored pairs of fixed cylinders give close targets even in the wider chamber. Leave the center lane clear. Each accepts a grapple at the visible surface and reflects the player's velocity about the contact normal with the same 85% speed retention as the walls. There is no additional kick or score.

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
| Controller | Cut buttons, hold threshold, trigger dead zone, turn duration and side selection. Both triggers use identical rules with separate state. |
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
