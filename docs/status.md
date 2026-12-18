# Single Grapple · Project status

**Milestone** · Prototype 01, Phase 2.3 · Square arena. This standalone project forks the [one-grapple comparison](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/08b9db61c2022ec1d6c5d5d8d8333ea92627b000) on the dedicated `single-grapple` branch.

**Confirmed** · A fresh install must start the [single-grapple room](../single_grapple/single_grapple.tscn) with the ordinary Play button. It has its own project name, controls and local resources. The [original project](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main) stays available separately. Use the [installation guide](../README.md) for this fork. The 2.3 patch applies over the standalone 2.2 ZIP.

**Playtest finding** · The single line and bumper pulls felt good. Preserve their timing and let either trigger work the same line. A curved launch made the chosen direction difficult to keep. The [current trial](single-grapple.md) uses a straight heading that stays put when the stick centers.

**Next test** · Try a small adjustment to clear a red bumper. Compare the reticle assist with a held side pull near a thin pole. Check whether the wider layout, lighter drag and powered rebounds leave enough time to pick another anchor.

**Open** · Tune the steering rate, two aim margins, reel speed and rebound strength from play. Verify the trigger overlap on a physical controller.

**Known limits** · A perfectly aligned shot can shuttle between bumpers. An adjustable reset interval protects against runaway acceleration in that loop. Local Inspector overrides take precedence over new defaults. Enemy mass, combat and the two-bumper reversal remain deferred.

## Audit

The previous full review covered [0ab76cf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/0ab76cfc8f8d93ecf203b7dac2a00d1e4738ebee). The comparison was seven commits later. The standalone fork was the eighth. The [square arena update](../tests/single_grapple.gd) is the ninth. Use `git rev-list --count 0ab76cf..HEAD` on this branch. Review affected documents, links and dependencies on each commit, with a full review at 20 commits or the next major milestone.
