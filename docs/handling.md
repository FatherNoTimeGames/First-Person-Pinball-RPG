# Phase 3.2 · Side-by-side throws

**Question** · Can you keep LIGHT in view, steer it in either direction and deliberately cut into HEAVY from different approaches? Test with a controller before adding attacks.

**Confirmed for this pass** · Unhooked travel has unrestricted horizontal look and normal time. A sustained aimed catch helps the enemy travel beside you so you can read its path. The player chooses when to release. All values below are **provisional**.

## Try it

1. Pass LIGHT at more than 20 m/s. Look at it and squeeze LT or RT. A cyan edge pulse, descending tone and **CATCH** mark the slowdown. Let go to pause reeling. The hook stays attached.
2. Center the right stick and let the cable bring LIGHT alongside. Repeat while holding the trigger for tighter spacing. Try HEAVY to feel more of the speed change yourself.
3. Sweep the right stick left and right. Manual input redirects the enemy even at the camera limit. Automatic camera pull supplies no steering command. Follow the dashed floor guide or check its direction on the overhead map.
4. A higher tone, gold marker and **ON TARGET** indicate that a cut now predicts enemy contact. Press **B** to release both bodies with their current velocities and restore normal time. If the alignment goes away, try another sweep. No automatic hit or damage is applied.
5. Compare MAX and AVG in m/s. They use moving simulation time, excluding idle time, launch previews and positional hop displacement. Y, R or the top-left touch panel resets the run.

## Current Inspector settings

| Node | Starting point |
| --- | --- |
| [Pace](../single_grapple/pace.gd) | An aimed moving enemy catch above 20 m/s plays at 0.22× for 0.35 real seconds, then recovers over 0.55 s. Predicted contact within 1.5 simulated seconds slows to 0.12× even on slower catches. Looking and button timing use real time. Fixed anchors and side pulls skip these events. |
| [Grapple](../single_grapple/grapple.gd) | Tow Delay 0.4 s and Tow Ramp 0.12 s. The clock counts loaded time and slows during a lined-up throw to preserve the cut window. The motor shares velocity changes by mass and damps drift toward the original flank. Side Clearance 5 m is a soft target. Full steering overrides matching. Slack and wraps suspend assistance. |
| [Look](../single_grapple/look.gd) | An enemy catch uses a ±44° horizontal limit around a moving reference, up to 68°/s of pull, 72% sensitivity and a 95°/s turn cap. Fixed lines have a gentler pull and a ±100° limit. Cut for full free look. |
| [SingleGrapple](../single_grapple/lab.gd) | Cyan lock retains the 1.5° visible-edge margin for cylinders and 3° for enemies. Reach stays 56 m. |

**Scripted Godot checks** · On a straight 45 m/s pass with LIGHT initially 15 m to the side, after two real seconds the paused reel left about 11.7 m beside the player and the held reel about 4.1 m. Forward speeds nearly matched. Both mirrored passes kept LIGHT within the horizontal view. On the selected 24° approach with speed set to 45 m/s at the catch, a neutral stick and paused reel gave clean releases at all 123 samples from 0.167 to 2.20 s at 60 Hz. This result is specific to that route. It does not measure acquisition or human success.

**Limits** · The short guide indicates initial coast direction. The gold cue considers drag and a first obstruction, and omits future rebounds and remaining hop displacement. The camera and cable can still lose sight of LIGHT during a close crossing. Controller feel and tablet performance are open.

---

## Phase 3.1 history

The following records the previous build, its test results and the rationale for changing it.

**Playtest question** · Can you deliberately fling LIGHT into HEAVY at 40–50 m/s while still enjoying the approach? Repeat on different lines before moving on to attacks. Keep this pass if you can see the opportunity, choose the release and still look far enough ahead to plan the next turn.

**Confirmed for this trial** · Keep the physical speed uncapped. Give fast travel and a lined-up throw more real time. Preserve a separate center sight. Let the player influence the enemy through the cable and feel resistance through the view. All numbers below are **provisional**.

### Previous playtest

1. From rest aim between the two targets, down at the floor about 12 m away. Sweep past a target. The original sight stays centered. The larger cyan sight holds the visible grapple point until it goes out of reach, is blocked, leaves the cone or you aim directly at a different body. A fresh direct hit uses the exact contact. With no lock, ordinary geometry still works.
2. Launch, cross to the HEAVY side, look back at LIGHT and squeeze either trigger. Let go to pause the reel. Sweep the view sideways to slide the hook along the enemy and redirect its momentum. Try the reverse to feel how mass changes the result. The hook on a wall stays fixed.
3. Cut with **B** when the second sight goes gold and **ON TARGET** appears. That means a cut now predicts contact. The cable can steer the body off course again if you keep holding on. A cut preserves both velocities. There is no automatic release, damage or homing.
4. Compare **MAX** and **AVG** in m/s. They measure horizontal glide speed over simulated moving time, including launches, turns and rebounds. They exclude idle time, preview speeds and the extra positional hop. Restart with Y, R or the top-left touch panel to clear both.

### Previous Inspector settings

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

**Original 3.1 proposal** · Start a brief, clearly signaled slowdown on an enemy catch so the player has time to steer before alignment. Preserve the gold release cue. Give deliberate look movement immediate steering authority in either direction, separate from automatic camera pull. Test that first. Then compare with gradual, mass-weighted sharing of forward speed after sustained tension. Keep sideways relative motion for the swing, leave slack free and preserve momentum on cut. Full velocity matching would remove the relative motion needed for an orbit.

**Resolved for 3.2** · Use automatic assistance so LIGHT can stay alongside in view while the reel is paused. The player can still reel to bring it closer.
