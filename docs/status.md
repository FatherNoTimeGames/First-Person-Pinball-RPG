# Hyperbounce · Project status

**Milestone** · Prototype 01, Phases 2.5 and 3 · [Install and run](../README.md).

**Confirmed** · Hyperbounce is the working title. The single grapple and bumper pulls felt easier to use, so the [single-grapple room](../single_grapple/single_grapple.tscn) opens on main. The [archive](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive) preserves the original two-line game and earlier design notes.

**Recent decisions** · The 2.4 [hop](hop.md) felt good, but clicking the stick during charge was awkward. [Phase 2.5](launch-controls.md) makes hopping the default and separates steering, tension and launch. The room grew to 200 × 200 m. [Phase 3](moving-anchors.md) adds two passive moving anchors to compare weight before introducing attacks.

**Provisional** · Tension decay, target mass, target placement, rebound and the secondary input bindings. Gameplay on a physical controller and tablet performance still need checking.

**Next task** · Run the [matched approaches](moving-anchors.md#try-the-same-approach-twice) after checking both trigger orders. Record whether the lighter body follows, the heavier body turns you and the larger room offers a reachable next anchor. Discuss the results before [Phase 4](roadmap.md).

**Open** · Is a low-tension launch useful? Can you predict moving contacts and keep track of both enemies at speed?

**Known limits** · The long guide estimates moving contacts until the target rebounds. Straight shots can shuttle between powered bumpers. Local Inspector overrides take precedence over defaults. **Deferred** · Enemy attacks, melee, progression, quick turn and two-bumper reversal.

## Audit

The last full review covered [1dc4262](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/1dc4262b6c3c0d5e1981cfc9f219a5ace87151c0) at the Phase 3 milestone, 4 commits after [3799ddf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/3799ddf4734428610b2c1926aab9365e4bde4312). The review covered local documentation links, resource paths, UIDs, both ZIP install paths, the archived tree and rendered HUD states. Godot 4.8 passed 361 control and movement checks plus 78 moving-anchor checks on a fresh extraction and on an updated 2.4 install. In a separate 42,000-tick stress run, the passive bodies stayed finite through 330 moving catches.

The distribution commit is the first since the audit. Count with `git rev-list --count 1dc4262..HEAD`. Review affected docs and dependencies with each change. Repeat the full review every 20 commits or at the next major milestone, whichever comes first.
