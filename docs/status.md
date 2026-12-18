# Project status

**Milestone** · [Prototype 01 — Choose a line](prototype-01.md)

**Phase 1** · [Launch and relaunch](phase-1.md) is ready for hands-on testing. Godot 4.8, GDScript and the Compatibility renderer. No add-ons.

**Next task** · Compare matching side-wall anchors at 03 and 05 with equal tension. Repeat at half load. Check whether the speed difference feels natural and the preview is legible. Review the results before starting Phase 2.

## Recent decisions

- [Elastic launch](experiments.md) — Anchor distance and tension determine speed. Steep pulls keep their actual horizontal force. The lines accelerate the player over time so the effects of stretch and slack are visible.
- [Standstill controls](experiments.md) — Approved for the first build. Either trigger can go first. Load independently and tap the loaded pair together so there is time to inspect the preview.
- [Movement](design.md#movement-and-launch) — The player skates on the floor at fixed height. The side walls bound lateral movement. Launch, glide and rebound share the same horizontal plane. In-flight swinging comes later.
- [Next tests](prototype-01.md) — Carving, enemy mass and corrections remain separate passes. Combat and progression stay deferred.

## Known limits

The chamber is a rectangular volume. Its six faces supply the anchors. The elastic model, release timing, trigger thresholds and touch layout are provisional. All 398 checks passed, including stored energy, cable length, load, angle and fixed-height rebounds. Automated input and software rendering do not establish comfort or performance on a physical tablet and controller.

## Consistency audit

Last full review covered [e333ec9](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/e333ec9286a85e81f038672cb870e5280c530778) at the Phase 1 handoff. Checked the design, playable sequence, controls, linked documents, scene dependencies and clean import against the committed tree. All 346 automated checks passed. Reviewed the rendered room and HUD at 16 by 9 and 16 by 10. No physical device test yet.

Count with `git rev-list --count e333ec9..HEAD`. The audit record, horizontal movement and elastic launch bring the count to three. Audit again at 20 commits or the next major milestone, whichever comes first. Review affected documents, links and dependencies with each commit.
