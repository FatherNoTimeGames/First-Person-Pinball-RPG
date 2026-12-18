# Single Grapple · Project status

**Milestone** · Prototype 01, Phase 2.2. This standalone project forks the [one-grapple comparison](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/08b9db61c2022ec1d6c5d5d8d8333ea92627b000) on the dedicated `single-grapple` branch.

**Confirmed** · A fresh install must start the [single-grapple room](../single_grapple/single_grapple.tscn) with the ordinary Play button. It has its own project name, controls and local resources. The [original project](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main) stays available separately. Use the [complete project ZIP](../README.md) for the first install. Future patches should merge into this fork's folder.

**Provisional** · One aimed grapple may make the launch and turns easier to control. Keep the [current settings](single-grapple.md) for the first hands-on pass. The arena, skates, cable and corrections use the same tuning as the comparison scene.

**Next test** · Launch from one bumper, lean to clear it and catch a wall. Release RT, then squeeze again while closing on the wall. Check the response and compare a bumper pull with a sideways stick flick. Decide whether this should become the preferred control scheme.

**Known limits** · Controller comfort and tablet performance still need hardware testing. Enemy mass, combat and the two-bumper reversal remain deferred.

## Audit

The previous full review covered [0ab76cf](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/0ab76cfc8f8d93ecf203b7dac2a00d1e4738ebee). The comparison was seven commits later. This fork is the eighth. Use `git rev-list --count 0ab76cf..HEAD` on this branch. Review affected documents, links and dependencies on each commit, with a full review at 20 commits or the next major milestone.
