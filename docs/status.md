# HyperTension · Project status

**Milestone** · Prototype 01, [Phase 3.4](tutorial.md) · [Install and run](../README.md).

**Confirmed** · **HyperTension** is the working title. The working title changed in the Godot project and HUD for 3.3. Old downloads retain the Hyperbounce name. The single grapple and bumper pulls felt easier to use, so the [single-grapple room](../single_grapple/single_grapple.tscn) opens on main. The [archive](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive) preserves the original two-line game and earlier design notes.

**Recent decisions** · The 2.4 [hop](hop.md) felt good, but clicking the stick during charge was awkward. [Phase 2.5](launch-controls.md) makes hopping the default and separates steering, tension and launch. The room grew to 200 × 200 m. [Phase 3](moving-anchors.md) adds two passive moving anchors to compare weight before introducing attacks.

**Playtest feedback (2026-12-18)** · Tanner reports that the combined Phase 2.5 and 3 build feels good so far. Keep the current movement, launch controls and moving-anchor feel as the baseline for the next experiment.

**Phase 3.3** · The Phase 3.2 throw setup cost too much freedom to carve. [Towing while carving](handling.md) keeps a caught enemy on a separate line, so the next bumper stays available. [Controls](single-grapple.md) and [launch behavior](launch-controls.md) cover the inputs.

**Phase 3.4** · The [first-play guide](tutorial.md) teaches the controls in the usual arena. A standalone Windows x64 build lets a new player try it without the editor.

**Published** · The [3.4 release](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/releases/tag/v3.4) contains the complete Godot project and standalone Windows x64 ZIP from [fbf4976](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/fbf49762b180cd2f3c86a38976e0c9b4604ecdfc). The [download guide](../README.md#download-hypertension-34) also links the separate 3.3 to 3.4 update. The full project passed 615 automated checks after fresh extraction.

**Provisional** · Camera resistance during active enemy reeling, movement priority during a side pull, and the balance between the two pulls need controller feedback.

**Next task** · Watch a new player try the tutorial unaided on Windows. Check launch clarity and which movement feels intuitive. Then return to the 3.3 comparison. Catch LIGHT at speed, immediately carve around a bumper, then try the same with HEAVY. Check whether you can still set up a throw. Compare both with ordinary movement before expanding the [roadmap](roadmap.md).

**Open** · Does a low-tension launch help? Should direct rams deal damage alongside optional throws? Does the tether remain readable on a tablet?

**Known limits** · Green predicts fully free glide. The gold cue estimates initial contact and can miss later rebounds or a change in the player’s path. Straight shots can shuttle between powered bumpers. Local Inspector overrides take precedence over defaults. Physical controller feel and tablet frame time remain unverified.

**Deferred** · Damage, enemy attacks, melee, progression, quick turn and two-bumper reversal.

## Audit

The last full review covered [1dc4262](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/1dc4262b6c3c0d5e1981cfc9f219a5ace87151c0) at the Phase 3 milestone, 4 commits after [3799ddf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/3799ddf4734428610b2c1926aab9365e4bde4312). The review covered local documentation links, resource paths, UIDs, both ZIP install paths, the archived tree and rendered HUD states. Godot 4.8 passed 361 control and movement checks plus 78 moving-anchor checks on a fresh extraction and on an updated 2.4 install. In a separate 42,000-tick stress run, the passive bodies stayed finite through 330 moving catches.

The 3.4 release links are the eleventh commit on main since the audit. Count with `git rev-list --count 1dc4262..HEAD`. Review affected docs and dependencies with each change. Repeat the full review every 20 commits or at the next major milestone, whichever comes first.
