# HyperTension · Next phases

**Proposed sequence** · Keep the movement prototype small and validate each new system before expanding. The established physical mass and melee direction comes from the [original design notes](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/tree/main/archive/original/docs). Phases 2.5 and 3 are playable together. Phase 4 and later scope and combat inputs need approval.

| Phase | Question and smallest playable addition | Pass condition |
| --- | --- | --- |
| 2.5 — Launch controls | [New windup controls](launch-controls.md) and a 200 × 200 m arena. | Hopping, aiming and firing feel natural and predictable. The larger arena has useful anchor spacing. |
| 3 — Moving anchors and mass | [One light and one heavy passive enemy](moving-anchors.md), same simple shape and existing cable. | Light enemies tow and reel toward the player. Heavy enemies redirect the player more. Ordinary contact is harmless. |
| 3.3 — Towing while carving | [Hand a moving catch to LT](handling.md) and keep RT and both bumper pulls available. | An accidental grab leaves the next turn playable. A deliberate throw still works. |
| 3.4 — First playtest | [Tutorial and Windows export](tutorial.md) in the normal arena. | A new tester can learn the controls and enter free practice without coaching. |
| 4 — Enemy evasion | One interceptor telegraphs and commits to a lunge. Test a brief tug interrupt and a quick 180° view turn if needed. | The player can deliberately evade or interrupt an attack, and enemies recover while attached. |
| 5 — Melee impact | One candidate melee interaction, one enemy damage response and basic feedback. | Momentum and deliberate timing make the impact satisfying and distinguishable from ordinary contact. |
| 6 — First combat room | One complete repeatable encounter using the proven movement, mass and combat mechanics. Minimal start, clear and retry flow. | A whole encounter is readable and fun on a controller. Measure performance on the target tablet. |
| 7 — Vertical slice | Replace selected placeholders with representative art, effects and sound. | The room delivers a coherent audiovisual style and performs acceptably on target hardware. |

**Open combat idea** · Make a direct ram useful even for players who never attempt a throw. One candidate uses the closing speed along the impact normal to damage only the struck enemy on a committed hit. Gentle contact stays harmless. Require separation before a new hit. A thrown enemy could trigger the same response. These rules need approval before implementation.

**Open** · Detailed combat design, additional enemy roles, progression and the 1.0 scope. Revisit these after the first combat room. Track tablet performance during playtests. Decide room size and asset budgets from measurements.
