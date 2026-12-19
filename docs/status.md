# Hyperbounce · Project status

**Milestone** · Prototype 01, [Phase 3.2](handling.md) · [Install and run](../README.md).

**Confirmed** · Adopt **HyperTension** as the working title in the next development pass. Phase 3.2 was released as Hyperbounce. The single grapple and bumper pulls felt easier to use, so the [single-grapple room](../single_grapple/single_grapple.tscn) opens on main. The [archive](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive) preserves the original two-line game and earlier design notes.

**Recent decisions** · The 2.4 [hop](hop.md) felt good, but clicking the stick during charge was awkward. [Phase 2.5](launch-controls.md) makes hopping the default and separates steering, tension and launch. The room grew to 200 × 200 m. [Phase 3](moving-anchors.md) adds two passive moving anchors to compare weight before introducing attacks.

**Playtest feedback (2026-12-18)** · Tanner reports that the combined Phase 2.5 and 3 build feels good so far. Keep the current movement, launch controls and moving-anchor feel as the baseline for the next experiment.

**Phase 3.2** · The earlier slowdown was hard to feel and the camera limited free glide. [The current throw trial](handling.md) restores free look and gives aimed enemy catches a distinct slowdown, a side-by-side tow and direct steering. The archived 3.1 tuning stays documented below the new settings.

**Provisional** · Tension decay, target mass, target placement, rebound and the secondary input bindings remain adjustable. Detailed controller feedback and measured tablet performance are still open.

**Next task** · Apply the HyperTension title to the Godot project, HUD, current documentation and the next update ZIP. Try [side-by-side throws](handling.md) on both sides with a controller. Check visibility, steering, gold cue timing and tablet performance. Then discuss the first active enemy and define the smallest [Phase 4](roadmap.md) attack trial. Retain the [matched approaches](moving-anchors.md#try-the-same-approach-twice) as regression checks.

**Open** · Is a low-tension launch useful? Can you predict moving contacts and keep track of both enemies at speed?

**Known limits** · The long guide estimates moving contacts until the target rebounds. Straight shots can shuttle between powered bumpers. Local Inspector overrides take precedence over defaults. **Deferred** · Enemy attacks, melee, progression, quick turn and two-bumper reversal.

## Audit

The last full review covered [1dc4262](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/1dc4262b6c3c0d5e1981cfc9f219a5ace87151c0) at the Phase 3 milestone, 4 commits after [3799ddf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/3799ddf4734428610b2c1926aab9365e4bde4312). The review covered local documentation links, resource paths, UIDs, both ZIP install paths, the archived tree and rendered HUD states. Godot 4.8 passed 361 control and movement checks plus 78 moving-anchor checks on a fresh extraction and on an updated 2.4 install. In a separate 42,000-tick stress run, the passive bodies stayed finite through 330 moving catches.

The working-title decision is the seventh commit since the audit. Count with `git rev-list --count 1dc4262..HEAD`. Review affected docs and dependencies with each change. Repeat the full review every 20 commits or at the next major milestone, whichever comes first.
