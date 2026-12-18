# Pending movement changes

**Resumed for a separate test.** These are the original requests behind the [one-grapple comparison](single-grapple.md). Try that scene and the unchanged Phase 2.2 build before deciding which becomes the default.

| Status | Topic | Direction |
| --- | --- | --- |
| Open | One grapple or two | Discuss what independent left and right grapples add in motion and whether those moves justify the extra inputs and attention. Compare one active line while moving, two independent lines throughout, and a second line used only to set up the standstill slingshot. Compare the same carve, anchor change, and launch from rest. |
| In trial | Grapple and reel | Press the trigger to grapple. Keeping the same press held reels in immediately on attachment. Letting go stops reeling and leaves the line attached. Holding again can resume. Compare with the standstill charge and release in the new trial. |
| In trial | Immediate pull | Remove the dead time from accumulated slack. Moving closer to the anchor should never leave a length of unused cable to wind in before reeling takes effect. Try tracking the live cable path as it shortens so the next held input pulls immediately. |
| In trial | Cable limit | Automatically disengage only when the total deployed route exceeds the maximum, counting straight sections and bumper wraps. Keep current speed and heading at the instant of release so it feels like continuing the glide. |
| In trial | Short strafe dash | Explore a left-stick input that shifts the player sideways on the floor while preserving the incoming trajectory direction. Compare travel-relative and view-relative sides while looking across the glide. Input gesture and behavior during contact or a taut grapple are open. |

## Single-grapple launch

**Provisional direction.** The second grapple was confusing in the playtest. Try one manually aimed grapple for both ordinary swings and the standstill launch. From rest, aim at one anchor, hold to build tension, and release to launch along the anchor direction. During the powered pull, try using the left stick to angle the character's feet and bend the exit heading. Neutral stick follows the original pull. After the cable lets go, carry the resulting velocity into the glide. Test this separately from the proposed sidestep, which offsets position while preserving travel direction.

**Provisional character idea.** The player character could literally have a grappling gun for a head. The head aims with the camera.

## Quick side pulls

**Implemented in the single-grapple trial.** While moving with the aimed grapple detached, LB pulls left and RB pulls right relative to the current travel direction. Camera aim is independent. The bumper input finds a usable surface on that side.

- Tap for a short, sharp tug that bends the current trajectory.
- Hold to reach farther and carve more gradually, like a regular grapple.
- The surface selection, tap and hold transition, and behavior near rest are open.
- The moving two-bumper brake and reversal remains a separate deferred experiment.
