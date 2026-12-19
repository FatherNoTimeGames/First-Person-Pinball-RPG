# Phase 2.5 · Launch control trial

**Status** · Implemented in the combined Phase 2.5 and 3 build. Controller feel remains under review.

**Phase 3.3** · If you stop with an [enemy in tow](handling.md), use RT to start a new windup. LT temporarily steers the launch, and the tow resumes after the powered pull. X can still drop the enemy. The table below covers a fresh launch.

**Playtest feedback (2026-12-18)** · The directional hop and other 2.4 changes feel good. The L3 hop gesture during launch preparation is awkward.

**Confirmed arena** · The room is now 200 × 200 m with an 18 m ceiling. The first pair of red bumpers stays in place and the later pairs spread into the larger room. Standard grapple reach stays 56 m. Check anchor spacing and tablet performance in play.

**Question** · Can the player hop, aim the launch and choose when to launch without awkward stick clicks or accidental launches?

| Input | During launch windup |
| --- | --- |
| Press either LT or RT first | Set the single aimed grapple and begin building tension. |
| Hold the initiating trigger | Raise tension, retaining resistance near maximum. |
| Release the initiating trigger | Gradually reduce tension. The cable stays attached and the player can charge again. |
| Left stick alone | Directional hop, including while charging. |
| Hold the opposite trigger | Use the left stick to adjust the straight launch direction. Both triggers operate the same cable. |
| A | Launch with the currently selected heading and tension. |
| B | Break the line and cancel the windup. |

**Provisional implementation details** · Keep the initiating trigger's role for the whole windup, even if it is released and pressed again. The opposite trigger acts as the steering modifier during that windup. Release the modifier to return the stick to hopping. Retain the selected heading when the stick centers or the modifier is released. Require a fresh flick after steering to prevent unintended hops. Keep the existing in-motion grapple/reel controls, bumper quick pulls, floor constraint, hop payout and smooth cable cuts.

**Provisional** · The original resistance curve takes 1.65 s to load and runs backward over 2 s to unload. The line stays attached at zero. A launch requires at least 6% tension and a predicted speed of 1 m/s. Pressing A too early leaves the windup active. Tune these on Grapple in the main scene.

**Open** · Check tension decay, the minimum useful launch tension, and [keyboard and touch controls](single-grapple.md). There is no established reason yet to choose less than maximum launch speed, but variable tension may become useful in future combat or precision routing.

**Pass when** · Either trigger order works, the player can hop during windup without L3, the opposite trigger enables smooth heading adjustment, neither trigger release launches the player, and A launches reliably at the tension shown in the trajectory preview. Confirm launch after partial charge or decay, cancel with B, and repeat from rest anywhere in the arena. Check reachability and routes in the larger room. Regression-test hopping with a cable attached, normal reeling and bumper corrections after each tuning pass.

See [all controls](single-grapple.md) for the current build and [project status](status.md) for the next task.
