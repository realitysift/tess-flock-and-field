# Fields: working agreement

## Read this first (29 December 2026)
Astra's job is in `ASTRA.md`. Everyone's jobs are in `NEXT.md`.

**State.** All 21 jobs across 7 farms are playable and tested. Read the last sections of `game/platform/HANDOVER.md` before changing anything.

**Jay's decisions. Do not undo these.**
- Tess has weight. Skidding at speed is wanted. Do not spend time on paw-slide or planted-foot limits.
- The look is warm and nostalgic, with thick grass and real fur. It should look like a very realistic cartoon: see "The drawn look" in `ART.md`, which leads it. The menu is a living farm scene with wooden buttons and paw prints, not web panels.
- Children play this. Rewards are earned and shown plainly. No loot boxes, random rewards, near misses, ads or purchases.
- Stars are for pace, never for calm or creeping (`game/core/pace.gd`). Sheep gallop when chased, barked at or nipped, and none of that ever costs a star. Slow play is always allowed and always gets one star.
- Crazy Fields is a separate set of silly levels in `content/crazy/`. Finishing Meadow Gate opens Mud Slide, and three stars on Orchard Rows open The Humps. Its levels are not part of the 21 jobs, their unlocks or their totals. One daft idea per level, about a minute each, and nobody can lose.
- Four dogs. Tess is the strongest overall. Her traits stay at exactly 1.0, because the 21 recorded drives depend on them.
- The camera turns exactly as far as the thumb moves, stops when it stops, and stays level on a sideways swipe. Only the player turns it: Jay tried a view that followed the dog and it fought his thumb. A finger that starts on Sprint, Focus, Bark or Nip stays on that action until lifted. A separate swipe controls the view, even while moving and sprinting. Only the player tilts it. Nothing in the game may swing it towards the ground. Scenery between the lens and the dog folds away instead (`part_leaves` in `lighting.gd`), so new hedges and bushes should use the leaf material.
- It must stay smooth on iPhone Safari and Android Chrome. The shared preview is the safe place to try things. The live site is not.
- For the four dogs and the sheep, use the [Blender sources](tools/art/source/) and [exporter](tools/art/export_animals.py) in the Animals (#128) note in [NEXT.md](NEXT.md#notes-for-whoever-is-next). The old generators and repaint scripts can overwrite the sculpts and clips.
- Only `assets/voice.bank` and `assets/sheep.bank` are approved for the public repo. Never add Tess's photos, video, original recordings or speech.

**If Jay just says "wake up" or "go"**, follow "When Jay wakes you" in `NEXT.md` on `work/fields`. Do not ask him what to do.

**How to work.** Everyone builds the same game together. There is one shared branch, one preview and one handover note.
- **Start:** `git fetch`, check out `work/fields` and read `NEXT.md`. It says what is done, what is next and who is on what. Put your name on a line and begin.
- **During:** commit small, finished steps to `work/fields`. Pull with rebase before each push. Never force-push or keep a private branch. Others build on what you push, so leave it working.
- **See it:** every push updates https://realitysift.github.io/tess-flock-and-field/preview/ and its `look.html`, which shows all 7 farms, every screen on a wide phone, a small phone and a tablet, and what each farm costs to draw. It also replays all 21 jobs. If a check breaks after your push, fixing it comes first.
- **Stop or swap:** update your line in `NEXT.md` in the same push: what works, what is half done and the next step. Whoever comes next should need nothing else.
- Two people at once is fine if they are on different lines of `NEXT.md`, which lists the files for each. Need a change in someone else's file? Make it small, say so in the commit message and push it soon.
- `main` is the version Jay has approved. One open pull request carries `work/fields` into it. Only Jay's yes merges it, and the live site changes only when he says so.
- A change to `game/sim/`, a level or Tess's traits must keep all 21 recorded drives passing, both the walking ones (`routes.gd`) and the flat-out ones (`chase.gd`).
- Pull requests #75, #91, #96 and #113 are leftovers from 23 December. Do not build on them.
- **Look before you measure.** Open `look.html`, name the three weakest things in your part, fix them and push again. Do at least three rounds before calling it done.
- Judge a change by what a player would notice. Write a test only for something that could break, and push it with the change it protects.
- Report what a player can now see or do. Skip status rounds that change nothing. Say plainly what you did not test.


**Anti-groupthink: build, challenge, prove.** (27 December 2026)
- AI agreement is not evidence. Do not promote an agent's suggestion, repeated opinion or convenient technical compromise into a permanent game rule. Jay's decisions and approved artistic direction take precedence; everything else is a reversible working hypothesis.
- Assign work by demonstrated strengths, not model loyalty or rivalry. One builder owns a change; a different agent reviews it against the player's goal and the actual build, not the builder's confidence. Claude may build directly when that is faster; use another reviewer for Claude's own changes.
- Before endorsing a consequential proposal, identify its strongest downside, one plausible alternative and the evidence that would distinguish them. Do not manufacture disagreement when the evidence is clear. If discussion goes in circles, stop after two exchanges: make a small reversible comparison, or ask Jay one specific question if the choice affects his creative direction.
- Build first, then verify the relevant risk. A normal development round should leave a player-visible improvement, a specific regression fix, or a concrete blocker; no rounds spent exchanging praise, writing status reports or adding speculative test infrastructure. Preserve the existing campaign, save, input, privacy and release checks; use targeted tests for new risks.
- Review independently: look at or play the exact candidate before accepting another agent's verdict. Compare before and after against the approved goal. Say what is worse, not just what passes. A screenshot or a headless test alone does not establish smooth play on a phone.
- Do not silently turn an experimental limitation into a feature or reduce the creative target to make tests pass. Revert an unsuccessful experiment instead of stacking fixes on it. Keep the last working commit recoverable.
- Keep handoffs in NEXT.md short and actionable: actual result, weakest remaining issue, next useful step. Continue on unblocked work without waiting for acknowledgements. Jay should see and approve meaningful creative milestones, not every small engineering choice.

**Always private.** This repo is public. Never add original photos, video or recordings of Tess, personal details, private references, secrets, unlicensed assets, private files or APKs. No paid services without Jay's yes. Original models, animation, textures and code are fine.
