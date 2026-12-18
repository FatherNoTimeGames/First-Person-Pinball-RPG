# Hyperbounce · Project status

**Milestone** · Prototype 01, Phase 2.4 · [Directional hop](hop.md). [Install and run](../README.md).

**Confirmed** · Hyperbounce is the working title. The single grapple and bumper pulls felt easier to use in play, so the [single-grapple room](../single_grapple/single_grapple.tscn) now opens on main. The [archive](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive) preserves the original two-line game, its design history and previous downloads. The repository address stays the same.

**Recent decisions** · Keep the [straight launch and shared triggers](single-grapple.md). Replace the free-glide sideways dash with an all-direction hop, available even with a taut cable. The cable pays out for outward hops so a correction can widen a turn without dropping the hook.

**Provisional** · Hop timing, the transition between view and travel directions, and the click gesture during charge need a hardware test. The same applies to the square room's steering rate, aim margins, reel speed and rebound strength.

**Next test** · Follow the [hop checks](hop.md#hands-on-checks). Keep this control scheme if it clears obstacles and widens turns predictably while preserving fine launch aim. Check overlapping triggers on a controller and diagonal swipes on a tablet.

**Open** · Does a hop feel distinct enough from a quick pull in a fast carve? Is the extra cable easy to anticipate as it retracts?

**Known limits** · Perfectly aligned shots can shuttle between bumpers. Each bumper has a short recharge interval to limit this loop. Local Inspector overrides take precedence over defaults. **Deferred** · Enemy mass, combat, quick turn and two-bumper reversal.

## Audit

Last full review covered [3799ddf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/3799ddf4734428610b2c1926aab9365e4bde4312), 10 commits after [0ab76cf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/0ab76cfc8f8d93ecf203b7dac2a00d1e4738ebee). The promotion to main triggered the milestone review. Godot 4.8 passed 339 checks in the active project, a fresh extraction and a merged 2.3 install. The archived original matched the previous main tree and passed its 1,143 checks. The review also covered local links, scene dependencies, UIDs, ZIP contents and rendered HUD states.

The 2.4 distribution commit is the first since the audit. Count with `git rev-list --count 3799ddf..HEAD`. Review affected docs and dependencies every commit. Repeat the full audit after 20 commits or at the next major milestone, whichever comes first.
