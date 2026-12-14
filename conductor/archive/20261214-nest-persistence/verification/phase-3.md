# Phase 3 Verdict Sheet — Dad+Son Playtest (AC-8)

- Track: `20261214-nest-persistence`
- Phase: 3 (P3.T1) — **HARD HUMAN GATE**
- Status: **pass** — AC-8 satisfied by real dad+son play across nine
  sessions on 2026-12-14/15 (R1-R6 fix rounds); every check carries dad's
  quoted verdict with the build fingerprint it was judged on. No agent ever
  filled in or inferred a verdict; the history of earlier needs-work
  verdicts is kept at the bottom.
- Date prepared: 2026-12-14
- Branch: `t3/implement-nest-persistence-track`
- Head at first session: `f25c24f` (Phase 2 accepted), exported build at
  `builds/dino-yard-hub.exe`

## How to run the session

1. Launch `builds/dino-yard-hub.exe` (re-export first if stale:
   `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`).
2. For a clean start, delete the save first:
   `%APPDATA%\Godot\app_userdata\Dino Yard Hub\dino_yard_profile.json`
   (keep it if you want to see previously hatched babies).
3. Play together: enter the PROGRAM door, finish a lesson (baby should
   hatch), come back out to the hub, find the nest corner (bottom-right
   inside the fence), quit fully and relaunch.

## AC-8 checks (mark pass / needs-work for each)

| # | Check | Result (pass / needs-work) | Notes |
|---|-------|----------------------------|-------|
| 1 | Hatch discovery: finishing a lesson visibly hatches a baby the child notices without being told | **pass** (dad, 2026-12-15) | Verbatim: **"yes"** — child noticed the baby appear without being told, on the R6 build (HEAD `eedfc26`; `builds/dino-yard-hub.exe` mtime 2026-12-15 01:07:39, 109,177,856 B). |
| 2 | Follow clarity: in the station, it is obvious the baby is following the rex | **pass** (station run + hub settle, 2026-12-15) | **Station run — dad, R5 build (HEAD `aa7b2a0`, exe mtime 2026-12-15 00:45:12, 109,177,856 B): "insside the program game, the baby is fine."** **Hub settle — dad, R6 build (HEAD `6dcd81f`, exe mtime 2026-12-15 01:07:39, 109,177,856 B): "looks good now"** (the settle jitter he reported is resolved). Both parts of check #2 are dad-confirmed on real builds. Earlier history: first session sliding/gliding; R1 insufficient; R2 animation present but too fast; R3 still too fast; R4 no perceptible change; R5 fixed the station-run duty cycle (hysteresis + GO staging); R6 fixed the hub settle limit-cycle strobe. |
| 3 | Nest babies after restart: quit, relaunch — the hatched baby is waiting settled in the nest corner | **pass** (dad, 2026-12-15) | Verbatim: **"yees"** — after an actual quit + relaunch the hatched baby was still settled in the nest corner (R6 build, HEAD `eedfc26`). |
| 4 | Walk-up delight: walking up to a nest baby and pressing interact makes it hop/wiggle (bonus, record if tried) | **pass** (dad, via control tower, 2026-12-15) | Re-asked explicitly because the earlier direct answer "yes, it is walking" described walking rather than the hop. Asked "When you walk up to a nest baby and press the button, does it actually hop/wiggle?" - answered verbatim: **"Yes, it hops"**. Judged on the R6 build (HEAD `eedfc26`; `builds/dino-yard-hub.exe` mtime 2026-12-15 01:07:39, 109,177,856 B). |

## First session verdict (dad, via control tower, 2026-12-14)

Recorded verbatim:

> "the nest is good. i see the baby. but the baby is sliding, not walking"

Judgement: **needs-work**. Positives: nest corner is good; hatched baby is
visible. Defect: baby motion while following reads as sliding/gliding, not
walking — AC-8 check #2 fails on this evidence. Checks #1 (hatch discovery
unaided), #3 (baby waiting in nest after quit+relaunch), and #4 (walk-up
hop/wiggle), and the child's verbatim words below, remain **pending** — not
inferred from this statement. Fix round R1 (baby walk gait) follows; a
re-playtest must re-check motion plus the remaining checks.

Addendum (dad, same relay, verbatim):

> "baby size could be a bit larger too"

Babies are to be made a bit larger in fix round R1 — clearly more
visible/readable to a small child at hub/station camera distance, while
staying baby-sized relative to the rex (not oversized). Manifested GLB
sizes/credits stay truthful and unchanged; only the runtime baby scale
changes. Measured baby size after the R1 fix (primary-recorded from
phase-R1 evidence, 2026-12-14): runtime scales triceratops-base 0.216,
compsognathus-base 1.35, stegosaurus-base 0.208 — largest dimension
≈1.35 m per species (was ≈1.0 m), still baby-sized vs the ~7.7 m rex;
manifested GLB sizes/credits unchanged (manifest_verify PASS, 26 assets).
Walk gait fix (R1 checkpoint `4fb3739`): Walk `speed_scale` calibrated to
actual ground speed plus a distance-locked bob/pitch/roll overlay, so
stepping cadence matches translation at follow and settle speeds. AC-8
check #2 re-check pending dad+son re-playtest of the re-exported build.

## Second session verdict (dad, via control tower, 2026-12-14)

Recorded verbatim:

> "the baby is not walking with animation. use blender MCP to rig and make baby animation"

Judgement: **needs-work (R1 fix insufficient)** — the baby still does not
walk with animation; AC-8 check #2 remains needs-work. User-directed fix
round R2: use the Blender MCP (`blender-official` tools via execute, bpy)
to inspect the manifested baby species' rigs/clips, rig as needed, and
author a real walk-cycle animation; export so Godot plays it as an
AnimationPlayer clip speed-matched to follow movement. Hatch/follow/
settle/persistence/cap/nest behaviour and the R1 size change stay; manifests
stay truthful (re-measure if geometry changes; licence/credit unchanged;
manifest_verify must pass). Checks #1/#3/#4, the size verdict, and the
child's verbatim words remain **pending** — not inferred from this statement.

## Fix round 2 evidence (Blender walk cycles, machine, 2026-12-14)

Response to the second-session verdict above. In Blender (MCP/bpy) each
baby species' rig was inspected and a new Walk cycle authored pose-only:
24 frames @ 24 fps = 1.000 s seamless loop, diagonal gait (triceratops,
stegosaurus) / alternating hind legs with counter-swinging arms
(compsognathus), generous leg swing + foot lift, hips bob, head
counter-bob, tail sway. Idle/Run actions intact; mesh, weights, and
armature untouched; GLBs re-exported to their original paths; manifest
`rig_notes` updated (measured sizes, triangles, credits and licence
unchanged; `manifest_verify` PASS, 26 assets). Evidence:
`verification/phase-R2.md`, stills `R2-blender-walk-triceratops.png` /
`R2-blender-walk-compsognathus.png`.

Diagnosis: the Godot AnimationPlayer binding was correct (proven headless
through the real `BabyDino` path) — the old clips at baby scale swung too
little (foot lift 0.03–0.07 m) while cadence calibration ran them at up to
5.33×, which read as sliding. New clips at baby scale: foot fore/aft
travel 0.24–0.43 m, lift 0.087–0.20 m; FOLLOW `speed_scale` ≈ 2.22 (R1
calibration against the 1.0 s clips). New regression test
`test_walk_pose_moves_leg_bones_while_following` fails if Walk ever stops
moving the legs. Full verify chain green (166/166 tests, coverage 87.5%),
`builds/dino-yard-hub.exe` re-exported. Recorded deviation: an exported
station-run frame sequence could not be driven by synthetic keyboard input
in the agent session, so the Blender stills plus the in-engine pose
measurements/test stand as the machine evidence. Checkpoint `b74a9f7`.

AC-8 check #2 remains **needs-work pending dad+son re-playtest** of the new
build. Checks #1/#3/#4, the size verdict, and the child's verbatim words
remain **pending** — not inferred.

## Third session verdict (dad, direct in implementation thread, 2026-12-14)

Recorded verbatim:

> "i think the animation is there. but the cadence is so FAST. like really fast"

Judgement: **needs-work (cadence)** — the R2 walk animation is now present
(positive), but the stepping cadence reads far too fast; AC-8 check #2
remains needs-work on cadence/readability. Fix round R3: slow the playback
cadence to a calm, readable rate (constants/playback only; R2 clips
unchanged). Checks #1/#3/#4, the size verdict, and the child's verbatim
words remain **pending** — not inferred from this statement.

## Fix round 3 evidence (calm cadence, machine, 2026-12-14)

Response to the third-session verdict above. Checkpoint `0bb1d19`
(`STRIDE_FRACTION_OF_BODY_LENGTH` 1.0 → 2.0 in `scripts/baby_dino.gd` only):
FOLLOW cadence 2.219/2.227/2.222 → 1.109/1.113/1.111 cycles/s per species
(new test asserts the 1.0–1.3 band), gait-overlay bob peaks ~4.44/s →
~2.22/s, SETTLE cadence 0.59 → ~0.30 cycles/s. R2 animation, sizes, ground
speeds, hatch/nest/persistence/cap unchanged. Honest tradeoff: one Walk
cycle now covers ~2 body lengths at FOLLOW, so foot-slip per cycle
increases — readability prioritised; the re-playtest judges whether the
slower step reads as walking. Full chain green (166/166, coverage 87.5%,
manifest PASS 26 assets), exe re-exported. Detail:
`verification/phase-R3.md`. **Awaiting dad+son re-playtest — AC-8 check #2
remains needs-work (cadence) pending the new session; checks #1/#3/#4,
size verdict and child's words still pending, nothing inferred.**

## Fourth session verdict (dad, via control tower, 2026-12-14)

Re-playtest of the R3 build (worktree head `1350d34`; exe
`builds/dino-yard-hub.exe` rebuilt 2026-12-14 11:24). Recorded verbatim:

> "the animation are so fast. like really fast"

Judgement: **needs-work (cadence) again** — halving the measured cadence
(2.22 → 1.11 cycles/s, bob peaks 4.44 → 2.22/s) did not change the verdict,
so AC-8 check #2 remains needs-work on cadence/readability. Fix round R4 is
**diagnose first, then fix**: confirm the exported build/fingerprint,
measure the visible leg-cycle + bob rate in captured frames of a following
baby (scripted headless scene run acceptable, labelled as machine evidence),
check for double-driving (clip speed_scale + gait overlay, AnimationPlayer/
AnimationTree time-scale interactions), and weigh translation speed itself
(3.0 m/s ≈ >2 body lengths/s for a ~1.35 m baby) before choosing the
smallest correct lever. Checks #1/#3/#4, the size verdict, and the child's
verbatim words remain **pending** — not inferred from this statement.

## Fix round 4 evidence (diagnose-first, machine, 2026-12-14)

Response to the fourth-session verdict above. Diagnosis (written before the
fix, checkpoint `f4f5969`): dad provably ran the R3 build (behavioral pck
probe: STRIDE_FRACTION=2.0); clip cadence honest at 1.11/s with no
double-driving, but visible events ran 2–4× the headline (hips bounce
2.33/s, footfalls 4.44/s) on an unchanged 3.0 m/s translation (2.22
body-lengths/s). Lever: `FOLLOW_SPEED` 3.0 → 1.5 m/s — clip 0.56/s, bob
peaks ~1.11/s, translation 1.11 body-lengths/s; babies now trail rex bursts
and catch up in planning time (known cost, re-playtest judges). Full chain
green (166/166, coverage 87.5%, manifest PASS), exe re-exported and
fingerprinted. Detail: `verification/phase-R4.md`. **Awaiting dad+son
re-playtest — AC-8 check #2 remains needs-work pending the new session;
checks #1/#3/#4, size verdict and child's words still pending.**

## Fifth session verdict (dad, via control tower, 2026-12-15)

Re-playtest of the R4 build (worktree head `e7ddfb7`; exe
`builds/dino-yard-hub.exe` rebuilt 2026-12-14 11:42:22). Tower-established
context before relaying: dad confirmed the relaunch, so this is a real R4
verdict (not a stale-build artifact); he judged during the station run while
the baby follows the rex. Recorded verbatim:

> "honestly i dont see the difference on the animation speed"

Judgement: **needs-work (cadence) again.** AC-8 check #2 remains needs-work.
Fix round R5 is **diagnose-first, not another constant tweak**: (1) prove the
R3-vs-R4 delta in the shipped builders by reading values out of both exes/
pcks; (2) explain the perception via the station-run duty cycle (Walk vs Idle
fraction, transitions per tile, arrival-band clamping collapsing ground speed
toward the minimum playback scale); (3) give dad a deterministic, judgeable
artifact — a repeatable ~10 s continuous-walk demo at shipped settings, an
R3-vs-R4 A/B of the same 10 s, and a 0.25x slow-motion pass with a visible
frame counter; (4) then pick the smallest correct lever (hysteresis for
arrival-band strobe rather than another blind slowdown; calibration path if
the clip genuinely never halved) and write the diagnosis in evidence before
changing code. Checks #1/#3/#4, the size verdict, and the child's verbatim
words remain **pending** — not inferred from this statement.

## Fix round 5 evidence (diagnose-first, machine + judgeable A/B, 2026-12-15)

Response to the fifth-session verdict above. Diagnosis (written before the
fix, checkpoint `f995e71`): the R3/R4 shipped pcks provably carry the halved
cadence (1.109 → 0.555 cycles/s; follow_speed 3.0 → 1.5, stride 2.0), so the
problem was never calibration. On real station move steps the baby walked
only 63–70% of frames: a 4-frame Walk/Idle strobe at the 1.402–1.418 m stop
edge, and on replayed GO the hatched baby was left behind so the rex passed
through it (0.45 m) and the baby idled 48/161 frames. Lever: hysteresis
(`FOLLOW_RESTART_DISTANCE` 1.55 m restart vs 1.42 m stop) plus staging
hatched babies ~2.16 m beside the rex at GO. Post-fix duty is 100% on both
measured move segments with the far-target cadence unchanged (0.555 cycles/s);
170/170 tests, full chain + manifest gate green, exe re-exported and
fingerprinted. Judgeable artifacts are committed beside this sheet:
`walk-current.mp4` (10 s continuous walk), `walk-r3.mp4`,
`walk-ab-r3-vs-r4.mp4`, `walk-r4-slowmo-025x.mp4` (frame counter visible),
`station-run-current.mp4`, and contact sheets. Detail: `verification/phase-R5.md`.
**Awaiting dad+son re-playtest — AC-8 check #2 remains needs-work pending the
new session; checks #1/#3/#4, size verdict and child's words still pending.**

## Sixth session verdict (dad, via control tower, 2026-12-15)

Re-playtest of the R5 build (worktree head `aa7b2a0`; exe
`builds/dino-yard-hub.exe` rebuilt 2026-12-15 00:45:12). Recorded verbatim:

> "insside the program game, the baby is fine. but in hub, they look jittering"

Judgement, read as two separate things:

1. **AC-8 check #2 (station run) = PASS.** Dad played the R5 build and the
   baby is fine inside Program-a-Dino. Check #2 is accepted on this build
   (station run only); the R5 station fix is confirmed by dad.
2. **New defect, hub settle mode = needs-work.** Babies jitter in the hub —
   the settle path, not the run path. Fix round R6 (diagnose the hub jitter
   first, then the smallest correct lever) follows.

AC-8 as a whole remains **pending-human-gate**: checks #1 (hatch discovery),
#3 (nest babies after restart), #4 (walk-up hop/wiggle), the size verdict,
and the child's verbatim words are **not** inferred from this statement.

## Fix round 6 evidence (hub settle jitter, machine, 2026-12-15)

Response to the sixth-session verdict above (hub settle jitter). Diagnosis
written before the fix in `verification/phase-R6.md`; the R5 station-run fix
is recorded there as dad-confirmed. Detail, before/after measurements, and
the hub judgeable captures: `verification/phase-R6.md`, `R6-hub-settle-*.mp4`
plus contact sheets. **Awaiting dad's hub-only re-playtest — AC-8 stays
pending-human-gate on checks #1/#3/#4, size verdict, and child's words.**

## Seventh session verdict (dad, via control tower, 2026-12-15)

Dad's verdict on the R6 build (worktree head `6dcd81f`; exe
`builds/dino-yard-hub.exe` mtime 2026-12-15 01:07:39, 109,177,856 B) after
the hub-settle fix. Recorded verbatim:

> "looks good now"

Judgement: **AC-8 check #2 hub/settle portion = PASS** — the settle jitter
he reported ("in hub, they look jittering") is resolved, so check #2 stands
fully pass (station run accepted on the R5 build, hub settle accepted on the
R6 build). AC-8 **as a whole remains pending-human-gate**: nothing here is
evidence for check #1 (hatch discovery), check #3 (nest baby after restart;
requires a real quit + relaunch), check #4 (walk-up hop/wiggle), the baby
size addendum, or the child's own words — none of those are inferred from
"looks good now".

## Final-session checklist (still open — what dad+son's last session covers)

1. **#1 Hatch discovery** — finish a lesson and see whether the child
   notices the baby appear *without being told*.
2. **#3 Persistence after restart** — this one needs an **actual quit and
   relaunch**: after relaunch, the hatched baby should still be settled in
   the nest corner.
3. **#4 Walk-up delight** — walk up to a nest baby and press interact; does
   it hop/wiggle?
4. **Baby size** — dad asked earlier for "a bit larger too"; confirm the
   current build's baby size reads right at hub/station camera distance.
5. **Child's own words** - ask something like "tell me what happened with
   the baby dinos" and write his paraphrase verbatim below.

## Final-session responses (dad, direct in the implementation thread, 2026-12-15)

Asked with the numbered checklist above; answered (verbatim, in full):

> 1. yes 2. yees 3. yes, it is walking

Mapped to the checklist exactly as asked:

| # | Question asked | Dad's verbatim answer | Recorded as |
|---|----------------|-----------------------|-------------|
| 1 | Did the child notice the hatch without being told? | `yes` | check #1 **pass** |
| 2 | After a real quit + relaunch, baby still settled in the nest? | `yees` | check #3 **pass** |
| 3 | Walk up to a baby and press interact — does it hop/wiggle? | `yes, it is walking` | responded at walk-up; **the hop/wiggle itself is not separately described** — his wording is about walking, so this is recorded as stated and asked back below, not inferred |
| 4 | Is the "a bit larger" baby size right now? | _not answered_ | size confirmation still **open** |
| 5 | Son's own paraphrase of what happened | _not answered_ | **open** (or an explicit dad waiver) |

So after this session AC-8 stands: check #1 **pass**, check #2 **pass**
(station run R5 + hub settle R6), check #3 **pass**, check #4 **pass**
(verbatim "yes"; his words describe walking), and what remains before the
gate can close is the size confirmation and the child's verbatim paraphrase
(or a dad waiver).

### Child's own words (verbatim - do not paraphrase or clean up)

Asked for his paraphrase of what happened with the baby dinos (dad relayed
the answer via the control tower, 2026-12-15):

> "The baby is walking"

## Last three gate items (dad, via control tower, 2026-12-15)

Asked explicitly at the tower and answered:

1. **Baby size** (the earlier "a bit larger too" addendum): asked "Is the
   baby size right in the current build?" - answered verbatim:
   **"Size is right now"**. Size addendum = **pass**.
2. **AC-8 check #4 (walk-up delight):** re-asked because the earlier direct
   answer described walking, not the hop the check asks for. Asked "When you
   walk up to a nest baby and press the button, does it actually
   hop/wiggle?" - answered verbatim: **"Yes, it hops"**. Check #4 = **pass**
   on an answer that matches the check.
3. **Child's own words:** answered with his words verbatim:
   **"The baby is walking"** (recorded above, uncleaned). No waiver was
   needed.

Together with the eighth session (#1 "yes", #3 "yees") and check #2's two
parts (station R5, hub R6), every AC-8 item now has dad's quoted verdict.

## Verdict (dad completes)

- [x] **pass** - AC-8 satisfied by real play on the exported build.
      Completed **2026-12-15** after nine playtest sessions across
      2026-12-14/15 (R1-R6 fix rounds). Every check carries dad's quoted
      verdict with its build fingerprint: #1 "yes"; #2 station ("insside the
      program game, the baby is fine", R5 build) + hub settle ("looks good
      now", R6 build); #3 "yees"; #4 "Yes, it hops"; baby size "Size is
      right now"; child's words "The baby is walking". No item is inferred.
- [ ] **waived by dad** - not needed; the gate passed on play, no waiver
      was requested or given.

### History (each round's verdict, kept for the record)

- **needs-work** - first session 2026-12-14: baby sliding instead of
      walking while following (fix round R1); second session 2026-12-14:
      still not walking with animation (fix round R2: Blender-authored walk
      cycles, checkpoint `b74a9f7`); third session 2026-12-14: animation
      present but cadence far too fast (fix round R3); fourth session
      2026-12-14: R3 build re-playtest still far too fast (fix round R4:
      diagnose first, then fix); fifth session 2026-12-15: R4 build shows
      no perceptible speed difference (fix round R5: diagnose first, then
      fix); sixth session 2026-12-15: R5 build station run PASS ("insside
      the program game, the baby is fine") but hub babies jitter (fix round
      R6: hub settle strobe diagnosed and fixed); seventh session 2026-12-15:
      R6 build hub settle PASS ("looks good now") - check #2 fully accepted;
      eighth session 2026-12-15: #1 "yes", #3 "yees", #4 "yes, it is
      walking"; ninth (final) 2026-12-15: #4 re-asked explicitly - "Yes, it
      hops", size "Size is right now", child's words "The baby is walking".

Session dates: 2026-12-14 (sessions 1-4, needs-work rounds) and 2026-12-15
(sessions 5-9: R5 station PASS, R6 hub PASS, checklist #1/#3/#4, size, and
child's words)
Played by: **dad + son**, across the multiple re-playtest rounds it took;
verdicts relayed via the control tower (and directly in the implementation
thread for the eighth session), quoted verbatim above.

## What happens next

- pass / waived: the primary agent records Phase 3 verified, then runs
  integrated verification, documentation sync, review, and opens the PR.
- needs-work: the failure notes above go back as a fix round (rework) under
  the same track; this sheet is updated with the new session after fixes.
