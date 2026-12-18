# Hyperbounce · Project status

**Milestone** · Prototype 01, Phase 2.4 · [Directional hop](hop.md). [Install and run](../README.md).

**Confirmed** · Hyperbounce is the working title. The single grapple and bumper pulls felt easier to use in play, so the [single-grapple room](../single_grapple/single_grapple.tscn) now opens on main. The [archive](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive) preserves the original two-line game, its design history and previous downloads. The repository address stays the same.

**Recent decisions** · Keep the [straight launch and shared triggers](single-grapple.md). Replace the free-glide sideways dash with an all-direction hop, available even with a taut cable. The cable pays out for outward hops so a correction can widen a turn without dropping the hook.

**Playtest feedback** · Phase 2.4 movement feels good. The L3 gesture during launch windup needs replacing. Keep the existing hop and movement feel as the baseline.

**Next task** · [Phase 2.5 launch control trial](launch-controls.md). Use the opposite trigger as the steering modifier, A to launch, variable tension on the initiating trigger and a 200 × 200 m room. This is a recorded next-pass change; gameplay and downloads remain at 2.4. See the [proposed next phases](roadmap.md).

**Provisional** · Continue tuning only where playtesting reveals a problem. Measure tablet performance in subsequent builds.

**Open** · Does a hop feel distinct enough from a quick pull in a fast carve? Is the extra cable easy to anticipate as it retracts?

**Known limits** · Perfectly aligned shots can shuttle between bumpers. Each bumper has a short recharge interval to limit this loop. Local Inspector overrides take precedence over defaults. **Deferred** · Enemy mass, combat, quick turn and two-bumper reversal.

## Audit

Last full review covered [3799ddf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/3799ddf4734428610b2c1926aab9365e4bde4312), 10 commits after [0ab76cf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/0ab76cfc8f8d93ecf203b7dac2a00d1e4738ebee). The promotion to main triggered the milestone review. Godot 4.8 passed 339 checks in the active project, a fresh extraction and a merged 2.3 install. The archived original matched the previous main tree and passed its 1,143 checks. The review also covered local links, scene dependencies, UIDs, ZIP contents and rendered HUD states.

The 2.4 distribution commit and two next-pass documentation commits are the first three since the audit. Count with `git rev-list --count 3799ddf..HEAD`. Review affected docs and dependencies every commit. Repeat the full audit after 20 commits or at the next major milestone, whichever comes first.
