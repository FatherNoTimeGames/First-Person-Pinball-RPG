# First-Person Pinball RPG

Working title · Design direction

Look across the room while drifting past a wall. Catch it a little behind you. Feel the line take up the slack, bend your glide and let you cut loose toward the gap you picked. The player should know which part of that turn they caused.

## Movement and launch

**Confirmed** for the original two-line prototype. The [single-grapple comparison](single-grapple.md) tests whether a single steerable launch is easier to control.

- Play in first person in a 3D room. Skate on the floor. Movement, launch velocity and rebounds stay horizontal so the player can drift forward, backward and sideways without gaining or losing height. Eye height stays fixed even while looking up or down. Gentle drag brings an unpowered glide to rest anywhere.
- Start still at one end. Choose two points, load the lines, see where they will send you and release. Offer multiple viable openings. Use the very same standstill slingshot after coming to rest elsewhere. No rail, cinematic or preset direction.
- Every reachable surface accepts a grapple. A cable can bend around fixed bumpers and straighten on the way back. Excess length releases that line. See [wrapping and reach](experiments.md#wrapping-and-reach). Geometry stays fixed. Enemies are the only moving anchors. The grapple steers movement. There are no traditional flippers or player firearms.
- Latch distance, incoming speed and approach angle shape the turn. Give a normal catch a little stretch, with more available for a deliberate launch. The catch should settle quickly enough to plan the exit.
- A wide swing must be able to build speed without reeling. Reeling tightens the turn and can build more speed. A normal detach preserves current velocity. Release timing should decide where you go.

**Confirmed for Phase 2** · Catch and reel with either line during a glide. Both can be attached. Cutting a line preserves current velocity. The loaded pair gesture is exclusive to rest. See the [carve guide](phase-2.md).

**Provisional** · A passive fixed cable can bend a glide in zero gravity but supplies no sustained speed gain. Test a tunable push along the existing arc while the line is taut. Compare with the push off. Check for endless acceleration and unwanted wobble.

**Confirmed for Phase 1** · Use the [two-trigger standstill trial](experiments.md) so both hands keep their existing line controls. The same launch must work anywhere. Anchor distance and tension both affect speed. The lines pull at their actual angles so a steep tether contributes less horizontal force at the same tension. The release timing, wall rebound, amount of stretch and source of extra swing speed need playtesting.

## Controller and view

**Confirmed for the original room** · Controller first. LT and RT each own an identical, independent line. Aim the second while the first stays attached. Either line can be first.

**Phase 2.2 control trial** · Set the two anchors, build tension and release the held pair to launch. Let the triggers handle reeling in motion and give each cable a separate cut button. [Controls and test sequence](phase-1.md) · [Rationale and tuning](experiments.md).

Manual look has priority. Keep the horizon steady. Looking, including a quick 180° turn, never redirects momentum. A rebound must leave aim stable. Show a trajectory laser distinct from the aiming reticle, including the launch direction before release. The reticle reports whether the visible point is reachable.

**Provisional** · Try a short attached arc alongside the immediate exit path. Try a gentle bias toward travel only when the player is neither looking manually nor lining up a shot. Drop the bias if it pulls aim off a surface.

**Confirmed direction** · When both lines are free and the player is moving, LB and RB tug to opposite sides without requiring a look at the anchor. A tap makes a short, sharp correction. A hold reaches farther and curves more smoothly.

**Open** · Test sides relative to travel. Decide how the controller communicates left and right after a rebound, how each tug finds a surface, when a tap becomes a hold, and what happens near rest. Test a quick turn followed by an ordinary grapple before considering a dedicated backward grapple.

## Enemies and combat

**Confirmed** · Ordinary contact causes no damage to the player. Both bodies have mass. Slack lines exert no pull. A taut line pulls on both ends. A light enemy trails behind with little change to the player's path and comes closer when reeled in. A heavy enemy bends the player's route much more. Use the same grapple so the player can learn to judge weight from the catch.

**Confirmed direction** · Combat centers on melee impact. Keep physical contact, an intentional strike and an enemy attack distinguishable.

**Provisional, deferred until corrections work**

- Try one interceptor. It predicts a route, telegraphs long enough for one deliberate correction, then commits to a lunge without further tracking. A player who reads it should be able to dodge without guessing.
- Try a short interrupt from a sharp tug. The enemy must recover and act while still tethered. Sustained tension alone cannot keep it disabled.

**Deferred** · A moving two-bumper reversal could catch two surfaces, stretch both lines as the player coasts ahead and spring them backward. Test it separately from launching at rest.

**Open** · Aimed enemy gunfire, weapon-specific changes to the player's exit trajectory, RPG progression and the complete 1.0 scope. None is needed to judge the movement.
