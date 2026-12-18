# Project status

**Milestone** · [Prototype 01 — Choose a line](prototype-01.md)

**Phase 2.2** · [Carve and release](phase-2.md) is ready for hands-on testing. The [standstill launch](phase-1.md) remains available. Godot 4.8, GDScript and the Compatibility renderer. No add-ons.

**Current test** · [One-grapple comparison](single-grapple.md). The second line was confusing in play. Test one aimed cable in its own scene while preserving Phase 2.2 for comparison. The [art reference library](art-references.md) remains available.

**Next task** · Play the same opening and turn in both rooms. Decide whether independent anchors earn their extra controls. Check side pulls, steering and dash timing on hardware. See [remaining questions](pending-movement.md).

## Phase 2.2 baseline decisions

- [Delivery](updates.md) — Repository-only incremental ZIPs merge into the existing project.
- [Arena and glide](experiments.md#arena-and-glide) — More space for long turns. Keep the lighter glide, fixed bumpers and essential HUD cues.
- [Carve test](phase-2.md) — Both aimed lines can catch during a glide. The assisted wide turn and reeling are independently tunable.
- [Elastic launch](experiments.md) — Anchor distance and tension determine speed. Steep pulls keep their actual horizontal force. The lines accelerate the player over time so the effects of stretch and slack are visible.
- [Standstill controls](experiments.md) — Release the held pair to launch. The charge slows near full tension. Try B to clear at rest and X/B to cut left/right in motion.
- [Wrapping and reach](experiments.md#wrapping-and-reach) — Test temporary contact points and a limit on total deployed length.
- [Movement](design.md#movement-and-launch) — The player skates on the floor at fixed height. The side walls bound lateral movement. Launch, glide and rebound share the same horizontal plane. The same floor constraint applies throughout the swing.
- [Next tests](prototype-01.md) — Enemy mass and corrections remain separate passes. Combat and progression stay deferred.

## Known limits

All six faces and the cylinders take anchors. The wrap model uses ideal taut paths. Slack carries no force and has no simulated sag. The release mapping, range and load curve need hands-on testing. The elastic model, release timing, trigger thresholds and touch layout are provisional. The initial assisted swing is provisional. The guides assume unchanged controls. Only the comparison scene includes LB/RB pulls and the dash. Enemies and quick turns remain deferred in both scenes. Automated input and software rendering do not establish comfort or performance on a physical tablet and controller.

**Comparison verification** · The additive ZIP preserved all existing files, including a local asset and an edited original scene. Godot 4.8 ran both scenes and passed all 1,043 baseline checks plus 100 comparison checks on the merged copy. The new tests use simulated inputs. The launch guide and touch layout were reviewed in software-rendered frames.

## Consistency audit

Last full review covered [0ab76cf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/0ab76cfc8f8d93ecf203b7dac2a00d1e4738ebee) at the Phase 2 milestone. Checked the design, scope, inputs, guide, scene references, dependencies and both Godot suites. All 398 launch and 69 swing checks passed. Reviewed the rendered guides at desktop and tablet proportions. Physical controls still need a playtest.

Count with `git rev-list --count 0ab76cf..HEAD`. The Phase 2.2 build was three commits after that review. The first art library and movement notes were the fourth commit. The expanded library was the fifth. The single-grapple and side-pull notes are the sixth. The [comparison scene and tests](../tests/single_grapple.gd) are the seventh. The [live checks](../tests/phase_2_2.gd) cover the current room, controls, wrapping, forecasts and reach. Three earlier suites retain reference layouts. Audit at 20 commits or the next major milestone, whichever comes first. Review affected documents, links and dependencies with each commit.
