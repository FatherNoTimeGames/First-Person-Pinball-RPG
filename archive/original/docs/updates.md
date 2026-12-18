# Installing and packaging updates

**Confirmed** · Deliver updates as incremental ZIPs in this repository. Keep the existing Godot project and merge each update into it. Apply patches in order.

## Install

1. Close the project in Godot. Find the folder that already contains `project.godot`.
2. Extract the update directly into that folder. If the extractor creates a folder with the ZIP name, copy its **contents** instead. Merge matching folders and replace only matching files. Local edits in those individual files will be overwritten.
3. Open the same project and let Godot rescan. Run the project normally.

[Single-Grapple.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Single-Grapple.zip) applies over Phase 2.2. It only adds the [comparison scene](../single_grapple/single_grapple.tscn), its scripts, the new test and the [playtest guide](single-grapple.md). For this trial use **Run Current Scene** (F6). Your existing room, project settings, bindings and local assets stay in place. The trial starts with stock Phase 2.2 scene values. Local Inspector overrides on the original scene stay there.

[Phase-2.2.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Phase-2.2.zip) applies over [Phase 2.1](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/b4033604146396b5cba71f659d949d7761f47015). This update changes the control script. The saved scene, project settings and Swing preset stay in place. If you saved custom room dimensions or bumper positions, revert **Chamber → Dimensions** and **Bumper Pairs** in the Inspector to try the new layout. See the [new controls](phase-1.md).

[Phase-2.1.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Phase-2.1.zip) applies over [Phase 2](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/099c42287d1cbc28986323a331635366cb576da1). The scene, project settings, controls and Swing preset stay in place. If you saved overrides for **Chamber → Dimensions** or **Glide → Drag**, those values take precedence. Revert those properties in the Inspector to try the new defaults.

[Phase-2.zip](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/raw/refs/heads/main/updates/Phase-2.zip) starts from [the Phase 1 elastic launch build](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/05c9fdd19dd125d5f2b4e65eecd78ad551a8da7b). It preserves the scene file, project settings, existing input bindings, caches and unrelated local assets. The new dimensions apply to the original chamber defaults. A locally saved override on Chamber takes precedence.

## Future updates

Use the last delivered build as the base. Include only new or changed project files, tests, guides and needed Godot UID files at their original relative paths. Keep the ZIP free of a wrapper folder, earlier packages, repository metadata, editor caches and exports. Store versioned ZIPs under `updates/` and link them from the repository README. If a future update requires deletions or renames, account for old files explicitly before delivery.

Verify by extracting over a copy of the base with an extra local file. Check every changed path, confirm unrelated files survive and run the Godot tests from the merged copy.
