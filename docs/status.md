# Hyperbounce · Project status

**Milestone** · Prototype 01, Phases 2.5 and 3 · [Install and run](../README.md).

**Confirmed** · Hyperbounce is the working title. The single grapple and bumper pulls felt easier to use, so the [single-grapple room](../single_grapple/single_grapple.tscn) opens on main. The [archive](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive) preserves the original two-line game and earlier design notes.

**Recent decisions** · The 2.4 [hop](hop.md) felt good, but clicking the stick during charge was awkward. [Phase 2.5](launch-controls.md) makes hopping the default and separates steering, tension and launch. The room grew to 200 × 200 m. [Phase 3](moving-anchors.md) adds two passive moving anchors to compare weight before introducing attacks.

**Provisional** · Tension decay, target mass, target placement, rebound and the secondary input bindings. Gameplay on a physical controller and tablet performance still need checking.

**Next task** · Run the [matched approaches](moving-anchors.md#try-the-same-approach-twice) after checking both trigger orders. Record whether the lighter body follows, the heavier body turns you and the larger room offers a reachable next anchor. Discuss the results before [Phase 4](roadmap.md).

**Open** · Is a low-tension launch useful? Can you predict moving contacts and keep track of both enemies at speed?

**Known limits** · The long guide estimates moving contacts until the target rebounds. Straight shots can shuttle between powered bumpers. Local Inspector overrides take precedence over defaults. **Deferred** · Enemy attacks, melee, progression, quick turn and two-bumper reversal.

## Audit

Last full review covered [3799ddf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/3799ddf4734428610b2c1926aab9365e4bde4312), 10 commits after [0ab76cf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/0ab76cfc8f8d93ecf203b7dac2a00d1e4738ebee). The promotion to main triggered the milestone review. Godot 4.8 passed 339 checks in the active project, a fresh extraction and a merged 2.3 install. The archived original matched the previous main tree and passed its 1,143 checks. The review also covered local links, scene dependencies, UIDs, ZIP contents and rendered HUD states.

The 2.4 distribution commit and two next-pass documentation commits are the first three since the audit. Count with `git rev-list --count 3799ddf..HEAD`. Review affected docs and dependencies every commit. Repeat the full audit after 20 commits or at the next major milestone, whichever comes first.
