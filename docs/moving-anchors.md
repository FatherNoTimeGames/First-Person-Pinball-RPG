# Phase 3 · Moving anchors and mass

**Question** · Can you tell which enemy is heavier from how the same grapple changes your route?

**Confirmed scope** · Two passive enemies share a shape and differ in mass. They coast, rebound, collide and serve as moving anchors. Ordinary contact is harmless. The colored shells and labels identify the two test bodies. Attacks, interrupts, damage and melee remain deferred.

## Try the same approach twice

1. From the starting point, aim straight down the center lane at the floor roughly 15 m ahead. Load a full launch and press **A**. Keep the stick centered.
2. Look left while gliding. Catch **LIGHT** as you pass. Release the trigger to stay on the cable. Watch how far the green body follows. Press again to reel it closer, then cut with **B**.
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

**How it works** · A direct hit stores a local point on the moving body. The cable pulls along the route at each end. Damping uses the speed at which the ends approach one another. Passive take-up removes slack without applying force. The winch engages immediately. A loaded launch transfers momentum to the target as the charge releases. The selected launch line remains straight. [Cable routing](../player/cable_route.gd) updates contacts from either end.

[Pair physics](../enemies/pair.gd) uses separate live and predicted bodies. The long green glide guide estimates moving contacts up to the next target rebound and updates as the room changes. The purple swing guide reuses the near future of the current path for a few frames. Very fast impacts and crowded contacts need hands-on review.

**Automated comparison** · In the [matched test](../tests/moving_anchors.gd), the player starts at 20 m/s with a target 20 m to the side. After 0.50 s without reeling, the light catch turns the player about 6° and moves the target 2.11 m. The heavy catch turns the player about 29° and moves the target 0.21 m. These measurements describe the current defaults. The playtest decides whether the difference feels right.
