# Phase 2.5 · Launch control trial

**Status** · Approved for the next implementation pass. Phase 2.4 remains the playable build.

**Playtest feedback (2026-12-18)** · The directional hop and other 2.4 changes feel good. The L3 hop gesture during launch preparation is awkward.

**Confirmed next-pass arena** · Expand the 156 × 156 m room to 200 × 200 m. Keep the current height, bumper types, movement tuning and standard cable reach. Review obstacle spacing to keep useful anchors within reach, preserve multiple opening lines and check the larger room on the tablet.

**Question** · Can the player hop, aim the launch and choose when to launch without awkward stick clicks or accidental launches?

| Input | Next trial during launch windup |
| --- | --- |
| Press either LT or RT first | Set the single aimed grapple and begin building tension. |
| Hold the initiating trigger | Raise tension, retaining resistance near maximum. |
| Release the initiating trigger | Gradually reduce tension. The cable stays attached and the player can charge again. |
| Left stick alone | Directional hop, including while charging. |
| Hold the opposite trigger | Use the left stick to adjust the straight launch direction. Both triggers operate the same cable. |
| A | Launch with the currently selected heading and tension. |
| B | Break the line and cancel the windup. |

**Provisional implementation details** · Keep the initiating trigger's role for the whole windup, even if it is released and pressed again. The opposite trigger acts as the steering modifier during that windup. Release the modifier to return the stick to hopping. Retain the selected heading when the stick centers or the modifier is released. Require a fresh flick after steering to prevent unintended hops. Keep the existing in-motion grapple/reel controls, bumper quick pulls, floor constraint, hop payout and smooth cable cuts.

**Open** · Tune tension decay, the minimum useful launch tension, and equivalent keyboard and touch controls. There is no established reason yet to choose less than maximum launch speed, but variable tension may become useful in future combat or precision routing.

**Pass when** · Either trigger order works, the player can hop during windup without L3, the opposite trigger enables smooth heading adjustment, neither trigger release launches the player, and A launches reliably at the tension shown in the trajectory preview. Confirm launch after partial charge or decay, cancel with B, and repeat from rest anywhere in the arena. Check reachability and routes in the larger room. Regression-test hopping with a cable attached, normal reeling and bumper corrections before publishing an incremental update.

See [Phase 2.4 controls](single-grapple.md) for the current build and [project status](status.md) for the next task.
