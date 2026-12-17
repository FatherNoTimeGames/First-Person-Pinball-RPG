# Project status

**Milestone** · [Prototype 01 — Choose a line](prototype-01.md)

**Phase** · Design review, awaiting scope approval. No implementation or playtest yet.

**Next decision** · Approve or revise the proposed sequence. The first playable checkpoint ends when the player can pick either opening, rebound, come to rest elsewhere and launch again. Approving the test leaves its tuning and input experiments provisional.

## Recent decisions

- [Movement and launch](design.md#movement-and-launch) — One slingshot serves the opening and recovery. The player chooses the route every time.
- [Controller and view](design.md#controller-and-view) — The two triggers work independently. Looking around preserves momentum.
- [Enemies and combat](design.md#enemies-and-combat) — Mass changes the carve. Ordinary contact is safe, so the player can learn that difference before attacks enter play.

## Open questions and risks

- **First to test** · Can the player load and release both lines without confusing a normal reel stop or a single detach?
- Can the player aim at reachable surfaces and read the exit while looking away from travel?
- Does a side tug make sense after a rebound on a vertical plane?

See [experiments and tuning](experiments.md) for proposed comparisons. The launch preview and tap timing are the main untested risks. Review playtest evidence and cost before expanding scope.

## Consistency audit

Last full review covered [7280b70](https://github.com/FatherNoTimeGames/First-Person-Pinball-RPG/commit/7280b706aad097a09bd79d533aed16aeb7105d9e). Checked the brief against the design, test order, controller behavior, scope boundaries, links and dependencies. No conflicts requiring a change. No runtime dependencies.

Count from that commit with `git rev-list --count 7280b70..HEAD`. This status and index commit is the first since the review. Audit again at 20 commits or the next major milestone, whichever comes first. Review affected documents, links and dependencies with each commit.
