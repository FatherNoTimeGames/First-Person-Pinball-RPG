# Phase 3 · Moving anchors and mass

**Question** · Can you tell which enemy is heavier from how the same grapple changes your route?

**Confirmed scope** · Two passive enemies share a shape and differ in mass. They coast, rebound, collide and serve as moving anchors. Ordinary contact is harmless. The colored shells and labels identify the two test bodies. Attacks, interrupts, damage and melee remain deferred.

## Try the same approach twice

1. From the starting point, aim straight down the center lane at the floor roughly 15 m ahead. Load a full launch and press **A**. Keep the stick centered.
2. Look left while gliding. Tap **RT** on **LIGHT** as you pass. Watch how far the green body follows. Hold **LT** to reel it closer, then drop it with **X**.
3. Reset with **Y** and repeat to the right with **HEAVY**. Look for a stronger bend and less movement from the purple body. Try both passes with and without reeling. A direct shot into a body from rest also works as a launch.
4. To rule out layout bias, open [targets.tscn](../enemies/targets.tscn), enable **Swap Sides** on the root, save and run the project. Repeat from the same side.

**Pass when** · You can recognize weight by motion on either side. The light body follows without taking over your line, the heavy body changes your heading more, and a cut leaves both bodies coasting. Verify a wrapped catch and an outward hop near the range limit.

## Tuning

| Inspector location | Provisional defaults |
| --- | --- |
| [Targets](../enemies/targets.gd) | Light 16 kg, heavy 640 kg. Start 23 m down the room and 4.25 m either side of center. Both have a 1 m radius and 2.25 m height. |
| Targets | Coasting drag 0.85 m/s² at peak. Contact rebound 0.50. Start positions, side swap and dimensions are editable. |
| [Grapple](../single_grapple/grapple.gd) | Player 80 kg. Shared tension, reel and carve settings apply to both catches. |
| [Instruments](../single_grapple/instruments.gd) | Swing preview refreshes at 20 Hz by default. Reel and hop transitions refresh it immediately. |

**How it works** · A direct hit stores a local point on the moving body. [Phase 3.3](handling.md) lets that point slide with aim while reeling the enemy. The cable pulls along the route at each end. Damping uses the speed at which the ends approach one another. Passive take-up removes slack without applying force. The winch engages immediately. A loaded launch transfers momentum to the target as the charge releases. The selected launch line remains straight. [Cable routing](../player/cable_route.gd) updates contacts from either end.

[Pair physics](../enemies/pair.gd) uses separate live and predicted bodies. The long green glide guide estimates moving contacts up to the next target rebound and updates as the room changes. The purple swing guide reuses the near future of the current path for a few frames. Very fast impacts and crowded contacts need hands-on review.

**Phase 3 baseline before steering** · In the [matched test](../tests/moving_anchors.gd), the player starts at 20 m/s with a target 20 m to the side. After 0.50 s without reeling, the light catch turns the player about 6° and moves the target 2.11 m. The heavy catch turns the player about 29° and moves the target 0.21 m. With Phase 3.1 handling on the same half-second real-time pass, the values are about 4.6° and 1.58 m for LIGHT and 23.3° and 0.14 m for HEAVY. The playtest decides whether the difference feels right.

## Light-enemy throw experiment

The following records the Phase 3 baseline. See [towing while carving](handling.md) for the latest controls. B in the original test corresponds to X for a moving enemy today.

**Playtest question** · Can the player use the light body as a projectile against the heavy body at current speeds?

**Result (2026-12-18)** · Scripted Godot playtest using the shipped arena, masses, movement and launch controls. No gameplay changes. Both bodies start in their regular positions. Launch toward the floor and cross the space between the bodies toward the heavy side, aim back toward LIGHT, grapple it and cut with B so its momentum carries it into HEAVY. A broad search varied starting floor anchor, launch angle, catch timing, reel state and cut timing. Of 2,352 candidate sequences, 2,000 obtained the intended catch and 86 produced an enemy-to-enemy hit after release without the player touching either enemy. This is a search count, not a measured human success rate.

Three selected routes were repeated with aiming limited to the controller's 145°/s look speed. Timing was sampled at 60 Hz. Here the cut window is a contiguous range of tested elapsed times since the grapple catch yielding a clean throw with at least 5 m/s closing speed at impact.

| Player speed at catch | Cut window after catch | Light speed at sample release | Sample time from release to impact |
| --- | --- | --- | --- |
| 9.1 m/s | 0.68–0.95 s (267 ms) | 14.1 m/s | 217 ms |
| 15.9 m/s | 0.42–0.65 s (233 ms) | 16.2 m/s | 258 ms |
| 25.0 m/s | 0.10–0.45 s (350 ms) | 16.4 m/s | 233 ms |

The first two routes use reeling. The fast route uses a paused winch. For the middle successful release of each route, acceptable catch times at fixed launch angle and cut delay spanned roughly 0.30, 0.23 and 0.20 s respectively in the primary contiguous groups sampled at 30 Hz. Angle precision was also important. The result demonstrates that a momentum throw is feasible even at higher speed, but is based on selected routes and accurate scripted aim. Physical controller timing and readability remain unmeasured.

**Readability finding** · Holding the view after casting at LIGHT left HEAVY around 172° and 178° away from camera aim at the first two representative releases. The bodies themselves were separated by about 108° and 102° as seen by the player. The fast route had both bodies separated by only 17° at release. Hits followed the cut too quickly for much mid-flight correction.

**Proposed** · Before reducing global speed, test a second short release-trajectory guide for a grappled moving enemy, with distinct color and a potential contact marker if useful. Show that path in the existing overhead view when the relevant bodies are off-screen. Preserve ordinary grapple behavior. Compare assisted readability and unassisted throws during a hands-on test. If that is still too difficult, consider bomb-specific tuning or a deliberate throw assist. Bomb damage, release assistance and combat design remain open.
