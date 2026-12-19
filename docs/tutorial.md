# Phase 3.4 · First playtest

**Question** · Can someone who has never played HyperTension launch, change direction and handle a moving enemy without a developer explaining the controls?

**Confirmed scope** · A basic in-game tutorial and a downloadable Windows playtest. Keep the [3.3 handling](handling.md), camera, arena, physics and controls intact. The player should reach free practice without having to land a precision throw.

**Provisional** · The guide opens on first play. It shows one action at a time in the real arena, accepts successful maneuvers out of order and remembers completed steps across room resets in the same session. A suggested floor point gives beginners an easy first shot. Any valid launch counts. The player can skip or replay the guide.

**Pass when** · A new tester can launch, pull to either side, hop, attach and cut a movement cable, and release an enemy. Ask which instruction they had to read twice, which action felt best, and whether the enemy tether got in the way of their next turn. Watch one unassisted attempt before giving tips.

**Deferred** · Dedicated training levels, scoring, combat, mandatory throws and balance changes.

## What to try

1. Aim a little below the horizon at the cyan floor marker. Hold RT or right mouse until there is tension, then press A or Space. Look around as you glide.
2. Tap LB or RB to pull left or right. Z and C do the same on the keyboard. Hold instead for a wider turn.
3. Flick the left stick or tap an arrow key to hop. Try a sideways hop and compare it with the side pull.
4. Aim off to one side, grapple a surface, hold to reel, then tap B to cut the movement cable.
5. While moving, grab LIGHT or HEAVY. Hold LT or Q to reel and steer it. Press X to drop it. The next challenge in free practice is to grab a bumper while towing. See [towing and throws](handling.md).

**Retry** · Y or R returns to the starting position and preserves completed actions. Menu/Start or T skips the tutorial during training. Use it again from free practice to reset the room and replay the tutorial. Touch players can tap the top-right corner of the training panel and the Tutorial button. Skipping or finishing saves a local flag. Closing partway through starts the guide over next time.

## Testing and export

The [guide](../single_grapple/tutorial.gd) watches successful actions. A missed hook, an empty cut and an automatic break do not count. Its floor distance and completion message duration are adjustable on the Tutorial node. The guide reads the HUD’s launch prediction so it can share the same result without simulating the shot twice.

The [Windows export preset](../export_presets.cfg) embeds the game in a single unsigned x86-64 EXE. Install the matching Godot 4.8 stable Windows release template, create the build folder and run the following from the project root.

```sh
godot --headless --export-release "Windows Desktop" build/HyperTension.exe
```

**Packaging check** · Export all game resources with the archive, builds, tests, downloads and docs excluded. Selecting the room alone omitted shared scripts and enemies during the first export. Running from the source folder masked the missing files. For every build, extract to an empty directory outside the project. Open the EXE on Windows or check its game data there with `godot --headless --main-pack HyperTension.exe --quit-after 15`. Check the log for missing resources as well as the exit code.

**Verification** · The [tutorial test](../tests/tutorial.gd) drives the normal arena without moving targets or setting player velocity. The same 23 checks passed on the game data embedded in the exported EXE using Godot on Linux in a clean folder. A separate rendering check confirmed the guide opens on the first run and stays dismissed after a skip and restart. Windows startup, controller feel and tablet performance still need hands-on testing.
