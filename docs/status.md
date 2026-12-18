# Project status

**Milestone** · [Prototype 01 — Choose a line](prototype-01.md)

**Phase 2.1** · [Carve and release](phase-2.md) is ready for hands-on testing. The [standstill launch](phase-1.md) remains available. Godot 4.8, GDScript and the Compatibility renderer. No add-ons.

**Next task** · Try the first bumper pair, coast once, then catch the right bumper with and without reeling. Is there enough time to pick the next line while the glide slows? Discuss feel before adding enemy mass in Phase 3.

## Recent decisions

- [Delivery](updates.md) — Repository-only incremental ZIPs merge into the existing project.
- [Arena and glide](experiments.md#arena-and-glide) — The first room felt cramped. Try a much larger floor with fixed round anchors and less drag. Keep the launch tuning and limit HUD work to playtest essentials.
- [Carve test](phase-2.md) — Both aimed lines can catch during a glide. The assisted wide turn and reeling are independently tunable.
- [Elastic launch](experiments.md) — Anchor distance and tension determine speed. Steep pulls keep their actual horizontal force. The lines accelerate the player over time so the effects of stretch and slack are visible.
- [Standstill controls](experiments.md) — Approved for the first build. Either trigger can go first. Load independently and tap the loaded pair together so there is time to inspect the preview.
- [Movement](design.md#movement-and-launch) — The player skates on the floor at fixed height. The side walls bound lateral movement. Launch, glide and rebound share the same horizontal plane. The same floor constraint applies throughout the swing.
- [Next tests](prototype-01.md) — Enemy mass and corrections remain separate passes. Combat and progression stay deferred.

## Known limits

All six faces and the cylinders take anchors. Cables stay straight to the original hit point and can cross a bumper as you move behind it. The elastic model, release timing, trigger thresholds and touch layout are provisional. The initial assisted swing is provisional. The guides assume unchanged controls. Enemies, LB/RB maneuvers and quick turns are outside this build. Automated input and software rendering do not establish comfort or performance on a physical tablet and controller.

## Consistency audit

Last full review covered [0ab76cf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/0ab76cfc8f8d93ecf203b7dac2a00d1e4738ebee) at the Phase 2 milestone. Checked the design, scope, inputs, guide, scene references, dependencies and both Godot suites. All 398 launch and 69 swing checks passed. Reviewed the rendered guides at desktop and tablet proportions. Physical controls still need a playtest.

Count with `git rev-list --count 0ab76cf..HEAD`. Through Phase 2.1 there are two commits since that review. The tuning pass adds [live arena checks](../tests/phase_2_1.gd) alongside the two earlier reference suites. Audit at 20 commits or the next major milestone, whichever comes first. Review affected documents, links and dependencies with each commit.
