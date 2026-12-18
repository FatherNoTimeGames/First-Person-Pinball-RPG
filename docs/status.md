# Project status

**Milestone** · [Prototype 01 — Choose a line](prototype-01.md)

**Phase 2** · [Carve and release](phase-2.md) is ready for hands-on testing. The [standstill launch](phase-1.md) remains available. Godot 4.8, GDScript and the Compatibility renderer. No add-ons.

**Next task** · Repeat one side catch with and without reeling. Call the exit and compare the guides against the actual release. Discuss feel before adding enemy mass in Phase 3.

## Recent decisions

- [Delivery](updates.md) — Repository-only incremental ZIPs merge into the existing project.
- [Carve test](phase-2.md) — A 42 × 26 m room leaves more space for the turn. Both aimed lines can catch during a glide. The assisted wide turn and reeling are independently tunable.
- [Elastic launch](experiments.md) — Anchor distance and tension determine speed. Steep pulls keep their actual horizontal force. The lines accelerate the player over time so the effects of stretch and slack are visible.
- [Standstill controls](experiments.md) — Approved for the first build. Either trigger can go first. Load independently and tap the loaded pair together so there is time to inspect the preview.
- [Movement](design.md#movement-and-launch) — The player skates on the floor at fixed height. The side walls bound lateral movement. Launch, glide and rebound share the same horizontal plane. The same floor constraint applies throughout the swing.
- [Next tests](prototype-01.md) — Enemy mass and corrections remain separate passes. Combat and progression stay deferred.

## Known limits

The chamber is a rectangular volume. Its six faces supply the anchors. The elastic model, release timing, trigger thresholds and touch layout are provisional. The initial assisted swing is provisional. The guides assume unchanged controls. Enemies, bumper maneuvers and quick turns are outside this build. Automated input and software rendering do not establish comfort or performance on a physical tablet and controller.

## Consistency audit

Last full review covered [e333ec9](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/e333ec9286a85e81f038672cb870e5280c530778) at the Phase 1 handoff. Checked the design, playable sequence, controls, linked documents, scene dependencies and clean import against the committed tree. All 346 automated checks passed. Reviewed the rendered room and HUD at 16 by 9 and 16 by 10. No physical device test yet.

Count with `git rev-list --count e333ec9..HEAD`. The Phase 2 source update brings the count to four. A milestone review follows before packaging. Audit again at 20 commits or the next major milestone, whichever comes first. Review affected documents, links and dependencies with each commit.
