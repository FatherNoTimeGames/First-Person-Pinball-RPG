# Project status

**Milestone** · [Prototype 01 — Choose a line](prototype-01.md)

**Phase 1** · [Launch and relaunch](phase-1.md) is ready for hands-on testing. Godot 4.8, GDScript and the Compatibility renderer. No add-ons.

**Next task** · Play both routes with a controller. Check whether the second tap ever drops a line, whether the laser is understandable while looking away and whether relaunching after drag feels natural. Review the results before starting Phase 2.

## Recent decisions

- [Standstill controls](experiments.md) — Approved for the first build. Either trigger can go first. Load independently and tap the loaded pair together so there is time to inspect the preview.
- [Movement](design.md#movement-and-launch) — The opening and recovery share one rule. Phase 1 isolates launch, coast and rebound. In-flight swinging comes later.
- [Next tests](prototype-01.md) — Carving, enemy mass and corrections remain separate passes. Combat and progression stay deferred.

## Known limits

The chamber is a rectangular volume. Its six faces supply the anchors. The side-wall projection, trigger thresholds, touch layout and launch strength are provisional. Automated input and software rendering do not establish comfort or performance on a physical tablet and controller.

## Consistency audit

The previous full review covered [7280b70](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/7280b706aad097a09bd79d533aed16aeb7105d9e). Count with `git rev-list --count 7280b70..HEAD`. Audit every 20 commits and at major milestones. Review affected documents, links and dependencies with each commit.
