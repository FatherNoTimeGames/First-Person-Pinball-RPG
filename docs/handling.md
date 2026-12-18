# Phase 3.1 · Aiming and timing a throw

**Playtest question** · Can you deliberately fling LIGHT into HEAVY at 40–50 m/s while still enjoying the approach? Repeat on different lines before moving on to attacks. Keep this pass if you can see the opportunity, choose the release and still look far enough ahead to plan the next turn.

**Confirmed for this trial** · Keep the physical speed uncapped. Give fast travel and a lined-up throw more real time. Preserve a separate center sight. Let the player influence the enemy through the cable and feel resistance through the view. All numbers below are **provisional**.

## Play

1. From rest aim between the two targets, down at the floor about 12 m away. Sweep past a target. The original sight stays centered. The larger cyan sight holds the visible grapple point until it goes out of reach, is blocked, leaves the cone or you aim directly at a different body. A fresh direct hit uses the exact contact. With no lock, ordinary geometry still works.
2. Launch, cross to the HEAVY side, look back at LIGHT and squeeze either trigger. Let go to pause the reel. Sweep the view sideways to slide the hook along the enemy and redirect its momentum. Try the reverse to feel how mass changes the result. The hook on a wall stays fixed.
3. Cut with **B** when the second sight goes gold and **ON TARGET** appears. That means a cut now predicts contact. The cable can steer the body off course again if you keep holding on. A cut preserves both velocities. There is no automatic release, damage or homing.
4. Compare **MAX** and **AVG** in m/s. They measure horizontal glide speed over simulated moving time, including launches, turns and rebounds. They exclude idle time, preview speeds and the extra positional hop. Restart with Y, R or the top-left touch panel to clear both.

## Inspector settings

| Location | Trial settings and purpose |
| --- | --- |
| [SingleGrapple](../single_grapple/lab.gd) | [Lock](../single_grapple/aim_lock.gd) uses 1.5° beyond visible cylinder edges and twice that for enemies. The reticle uses the normal 56 m reach. LB/RB retain their separate side test. |
| [Pace](../single_grapple/pace.gd) | Full time through 20 m/s. Above it, scale is 0.25 + 0.75 / (1 + excess speed / 25). At 45 m/s that is 0.625×. A projected collision within 1.5 simulated seconds selects 0.24× or the slower travel scale. Set Minimum Scale and Throw Scale to 1 to compare at normal speed. |
| [Look](../single_grapple/look.gd) | Real-time input. Horizontal view pull and limits follow travel (±165°), a cable tangent blended with travel (±120°), or a more strongly weighted enemy anchor (±75°). The reference eases around rebounds. At rest without a cable, aim is free. Enemy catches use 72% sensitivity with a 95°/s cap. |
| [Grapple](../single_grapple/grapple.gd) | On an aimed enemy catch the hook slides at up to 9 m/s over the near face. Sideways force reaches 38% of tension at 32° of aim offset. Both ends receive opposing impulses. Slack gives no steering. Wraps suspend direct steering. Bumper pulls stay automatic. Launch heading commits on A. |

**Known limits** · The cue tests both coasting enemies and the skater under drag until a blocking contact. It does not predict ricochets or remaining hop displacement. The swing preview assumes steady aim. Lock can still favor an enemy over a nearby floor shot. Aim lower to clear the cone.

**Scripted trial** · In one controlled pass the approach used a 24° heading, a paused winch and a speed set to 45 m/s immediately before the catch. Sampled every 1/60 s after catching LIGHT, the clean releases spanned 0.05–0.317 s with both slowdowns disabled and 0.067–1.167 s with them enabled. The approach before the catch was identical. Other routes missed or caught a different surface. This measures a release window on a selected line. Controller feel and tablet performance remain open.

## Hands-on feedback and next test

**Playtest (2026-12-18)** · Tanner could not feel a distinct slowdown or much camera pull, noticed a wide view limit during free glide, and could not deliberately swing LIGHT into HEAVY. Looking across the tether did not feel like directing the enemy. Whether the gold alignment state triggered during that attempt is unknown.

**Confirmed direction for the next pass** · Restore free look whenever unhooked, including at speed. Make slowdown perceptible as an event. Phase 3.1 above still uses the original travel settings.

**Diagnostic** · In the scripted 45 m/s approach above, start a full left, neutral or full right look command at the catch. After 0.50 real seconds with the winch paused, LIGHT traveled at 21.3, 21.0 and 20.6 m/s while the skater was near 44 m/s. The three enemy headings were 88.0°, 83.3° and 80.8°. Neutral and right had both reached the positive steering limit. The changing bearing alone consumed the available adjustment. This is one aligned approach. It cannot establish the cause of a missed catch in play.

**Proposed, pending discussion** · Start a brief, clearly signaled slowdown on an enemy catch so the player has time to steer before alignment. Preserve the gold release cue. Give deliberate look movement immediate steering authority in either direction, separate from automatic camera pull. Test that first. Then compare with gradual, mass-weighted sharing of forward speed after sustained tension. Keep sideways relative motion for the swing, leave slack free and preserve momentum on cut. Full velocity matching would remove the relative motion needed for an orbit.

**Open** · Should sustained tension automatically bring LIGHT up to speed or should holding the reel request that help? Judge by whether the player can aim left and right from the same approach and choose when to throw.
