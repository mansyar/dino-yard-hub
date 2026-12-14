# Phase R5 — diagnose-first: why R4's halved cadence read as "no difference"

Track: `20261214-nest-persistence`. Dad re-playtested R4 (head `e7ddfb7`)
and said verbatim: "honestly i dont see the difference on the animation
speed", judged during the station run. AC-8 check #2 stays needs-work;
AC-8 overall stays **pending dad+son re-playtest** — this file is machine
evidence only, no verdict.

## Diagnosis

### 1. R3 vs R4 in the shipped builders (pck-proven)

Method: temporary SceneTree probe (`tools/_pck_probe.gd`, deleted after
use) run two ways — against the current source tree and via
`godot --headless --main-pack <pck> -s <abs probe path>` against real
pcks. R3 pck built from `1350d34` in a throwaway worktree
(`--import`, then `--export-release "Windows Desktop"`); only the pck
and probe output were kept (pck in the session temp dir, worktree
removed). R4 pck is the shipped `builds/dino-yard-hub.pck` before any
R5 change (109,177,856-byte exe / 10,944,016-byte pck, both mtime
2026-12-14 11:42:22). The probe steps a triceratops baby 5 × 1/60 s
toward a far target and prints constants, stride, calibration, clip.

| Value (triceratops-base) | R3 pck (`1350d34`) | R4 pck (shipped) | R4 source tree |
| --- | --- | --- | --- |
| `FOLLOW_SPEED` const / instance | 3.0000 / 3.0000 | 1.5000 / 1.5000 | 1.5000 / 1.5000 |
| `stride_length_for_species` (m) | 2.70432 | 2.70432 | 2.70432 |
| `STRIDE_FRACTION_OF_BODY_LENGTH` | 2.0000 | 2.0000 | 2.0000 |
| Walk clip length (s) | 1.0000 | 1.0000 | 1.0000 |
| `calibrated_walk_speed_scale` (= derived cycles/s at clip 1.0 s) | 1.10934 | 0.55467 | 0.55467 |
| Resolved clip / applied scale in snapshot | Walk / 1.10934 | Walk / 0.55467 | Walk / 0.55467 |
| Ground speed in snapshot (m/s) | 3.0000 | 1.5000 | 1.5000 |

Conclusion: **the cadence really did halve in the shipped R3→R4 build**
(exactly 2×; stride, fraction, clip, and clip resolution identical).
The "calibration never reached the build" hypothesis is ruled out; no
calibration fix is needed or permitted as the R5 lever.

### 2. Real station-run duty cycle (the missing multiplier)

Method: temporary probe (`tools/_duty_probe.gd`, deleted after use)
driving the real `ProgramStation` scene off-tree exactly like
`tests/test_program_station.gd` (temp `user://` profile,
`advance_run(1/60)`, manual baby steps while editing to mirror
`_process`), through GO1, a replayed GO2, and lesson 2
(WALK, WALK, TURN_RIGHT, WALK), plus 2 s editing after each. Per frame:
baby `is_moving()`, `gait_snapshot()` ground/scale, distance to rex,
advance vs `follow_speed * delta`, rex step/kind. First baby tracked
(lesson 2's run stages the lesson-1 baby).

Far-target ideal (no station): 600/600 frames Walk, 1 transition
(the initial start), ground 1.500 m/s, scale 0.555. At full chase the
cadence is honest and continuous.

| Segment (frames at 1/60) | Walk frames | Duty | Clamp-limited | Min ground/scale while Walk | Distance to rex min/mean/max (m) |
| --- | --- | --- | --- | --- | --- |
| GO1 celebrate (84) | 35 | 41.7% | 1 (2.9%) | 1.500 / 0.555 | 1.41 / 1.59 / 2.26 |
| GO1 editing tail (55) | 55 | 100% | 0 | 1.500 / 0.555 | 7.17 / 7.84 / 8.52 |
| GO2 move steps (161) | 113 | 70.2% | 1 (0.9%) | 1.205 / 0.446 | 0.45 / 2.10 / 4.09 |
| GO2 celebrate (84) | 84 | 100% | 0 | 1.500 / 0.555 | 1.70 / 2.74 / 3.78 |
| Lesson2 move steps (161) | 102 | 63.4% | 0 | 1.476 / 0.546 | 0.04 / 1.48 / 2.84 |
| Lesson2 turn step (54) | 48 | 88.9% | 0 | 1.500 / 0.555 | 1.40 / 1.92 / 2.58 |
| Lesson2 celebrate (84) | 33 | 39.3% | 0 | 1.500 / 0.555 | 1.41 / 1.56 / 2.21 |
| Editing catch-up after GO1/GO2 (120 ea.) | 120/120 | 100% | 0 | 1.500 / 0.555 | means 5.66 / 4.41 |
| Editing after lesson 2 (120) | 115 | 95.8% | 0 | 1.500 / 0.555 | 1.41 / 2.78 / 4.26 |

Key transitions (frame, segment time, step, kind):

- GO1 celebrate: Walk→Idle at 3.27 s (dist 1.410) — baby hatched,
  walked in, arrived beside the stationary celebrating rex, then Idle.
  Correct arrival behaviour, not a defect.
- **GO2 move: Walk→Idle at 0.58 s step 0 (dist 1.400→1.347), back to
  Walk at 1.38 s step 1 (dist 1.413→1.440) — a 48-frame (0.80 s) Idle
  statue inside the move steps, distance minimum 0.45 m.** Mechanism:
  `start_run()` calls `_reset_rex_to_start()`, teleporting the rex to
  the start tile while the baby is still near the previous run's end
  tile walking back through editing. The rex bursts head-on toward
  the baby; the baby stops inside the arrival band (1.40 m) as the rex
  reaches it, idles while the rex passes through its stand point
  (dist_min 0.45 m), and only restarts once the rex has pulled away
  behind it. This is station-driver behaviour, measured.
- Lesson 2 move: Walk→Idle 0.30 s step 0; Idle→Walk 1.17 s step 1;
  Walk→Idle 2.58 s at turn start; then **four Walk↔Idle flips in five
  frames (2.77–2.83 s, step 3) with distance hovering 1.402–1.418 m**
  — the arrival-band edge strobe (single stop distance 1.40 +
  epsilon 0.02, restart immediately above it). Walk→Idle again at
  celebrate start 4.13 s (correct arrival).
- Clamp: across every segment only 2 clamp-limited frames total; the
  lowest scale ever seen while Walk plays is 0.446 (one frame in GO2);
  **zero frames at `MIN_WALK_SPEED_SCALE` (0.05)**. The advance clamp
  is not the strobe mechanism and there is no cadence collapse.

Effective leg activity during move steps: GO2 integral 1.04 walk
cycles over 161 frames (2.68 s) = **0.39 cycles/s wall-clock**;
lesson 2 move 0.94 cycles = **0.35 cycles/s** — versus 0.555 cycles/s
at full chase and ~1.11 cycles/s in R3 (where 3.0 m/s nearly matches
the rex's 3.33 m/s burst, so duty during bursts was far higher). R4's
halved chase cadence is multiplied by a 30–37% Idle fraction during
the exact segment dad judged.

### 3. Ruled in / out with numbers

- **Hop wiggle — ruled OUT.** `sin(elapsed * 18)` = 2.87 Hz analytic,
  2 sampled peaks over the 0.5 s hop; it plays at hatch/settle hops,
  not during run legs. It cannot be mistaken for leg cadence during a
  run, and no change is justified.
- **Egg wiggle — ruled OUT.** `sin(elapsed * 16)` = 2.55 Hz analytic,
  4 sampled peaks over the 1.4 s celebration, on the egg prop
  pre-hatch. Not baby leg motion; no change justified.
- **Idle clip content — ruled OUT as a fast-motion confuser, ruled IN
  as statue contrast.** Idle lengths at speed_scale 1.0: triceratops
  6.0 s, compsognathus 6.0 s, stegosaurus 9.0 s. Deferred in-tree
  sampling (121 seeks over each clip): triceratops max bone range
  0.035 m (LeftFrontElbow z), Head 0.025 m, Hips ≈0.001 m, ≤1 peak per
  clip (≤0.17 Hz); stegosaurus ≤0.046 m, 0 peaks; compsognathus
  head/jaw sway up to 0.17–0.195 m but ≤2 peaks per clip (≤0.33 Hz).
  No >1 Hz content in any species. When the baby is Idle during a run
  it is for practical purposes a statue — so the duty loss above is
  the dominant visible defect, not a subtle clip-speed difference.
- **Follow camera / trail — ruled IN as perception limiter, ruled OUT
  as losing the baby.** The baby's centre is inside the follow-camera
  frustum in 100% of run/celebrate frames, at camera distance
  27–31 m, but its height is only **0.024–0.027 of frame height**
  (≈13–15 px tall at 540p; legs ≈4–5 px). At that size a 0.55 vs
  1.11 Hz leg oscillation is below reliable glance perception,
  especially beside the much larger rex (Walk clip 1.9 s × scale 1.0).
  Trail during GO2 move steps: max 4.09 m, mean 2.10 m (the brief's
  ~6.6 m four-tile estimate was not reproduced; lesson-2 max 2.84 m).
  Station framing passed AC-8 check #1 in earlier rounds and changing
  it is a UX decision for the re-playtest, not R5's smallest lever;
  recorded here as the residual perception risk.
- **Translation — confirmed changed honestly.** Ground speed halved
  3.0 → 1.5 m/s (pck table above); the baby visibly trails the rex
  burst more (GO2 move dist_mean 2.10 m). This was R4's lever and it
  is real, but at 2.5% frame height with 30–37% statue time it did
  not present to dad as "slower legs".

Synthesis: dad judged a single station run, at glancing size, with no
side-by-side A/B in hand. The quantity he named (leg animation speed)
did halve whenever Walk played, but during the judged segment Walk
only played 63–70% of move frames at an effective 0.35–0.39 cycles/s,
the rest being a near-static Idle, all at ~15 px tall. That is why the
honest R4 halving presented as "no difference". R5 therefore fixes the
two measured defects that suppress Walk during runs, and supplies
side-by-side/slow-motion captures for the re-playtest instead of
another blind speed change.

### 4. Chosen lever (smallest correct, measured) and rejected alternatives

Chosen, two minimal parts, each tied to a measurement above:

1. **Arrival-band hysteresis in `scripts/baby_dino.gd`.** Add
   `FOLLOW_RESTART_DISTANCE = 1.55` m: a walking baby still stops at
   `follow_stop_distance + FOLLOW_ARRIVE_EPSILON` (1.42 m); an idle
   baby only (re)starts above 1.55 m. This eliminates the measured
   lesson-2 step-3 strobe (4 flips in 5 frames hovering at
   1.402–1.418 m) without touching chase speed, stride, or cadence
   calibration. Existing behaviour/tests are compatible (the
   idle-until-target-moves-away guard uses 1.6 m > 1.55 m).
2. **Stage existing babies at GO in `scripts/program_station.gd`.**
   In `start_run()`, after the empty-steps guard and after
   `_reset_rex_to_start()`, place each hatched baby beside the rex
   start tile (behind-side offset rotated by the start heading,
   ≈2.16 m from the rex — outside the restart band, so it immediately
   trails on foot). This removes the measured GO2 pass-through statue
   (48/161 move frames Idle, dist_min 0.45 m, rex walking through the
   baby) on every replayed run. It is deliberately **not** done in
   `_reset_run_position`/`_end_run_to_editing`, so the editing
   catch-up walk (100% duty, measured) is preserved.

Rejected alternatives:

- *Calibration fix* — rejected: item 1 proves the shipped cadence
  halved exactly (1.10934 → 0.55467 cycles/s); there is nothing broken
  to fix.
- *Slow `follow_speed` further (e.g. 0.75 m/s)* — rejected as blind:
  R4's halving was already imperceptible at station size/duty, and a
  slower baby trails the 3.33 m/s burst even further and spends
  longer catching up in celebrate/editing. No measurement predicts a
  perception gain.
- *Raise speed back toward 3.0 m/s* — rejected: reverses dad's
  round-2/round-4 "really fast" judgments (translation
  2.2 body-lengths/s at 3.0 m/s) with no new evidence, and breaks the
  R4 cadence guard band [0.5–0.65] cycles/s.
- *Clamp/settle tweaks* — rejected: clamp engaged on 2 frames total,
  scale never collapsed to the 0.05 minimum; settle mode is not the
  station-run path.
- *Hop/egg wiggle changes* — rejected: ruled out numerically above
  (2.87 Hz / 2.55 Hz, brief hatch/celebrate moments only).
- *Stride-fraction change* — rejected: stride is the R3/R4 invariant
  (2.70432 m, fraction 2.0 in both pcks); changing it would move
  cadence without moving translation, trading slip honesty for a
  number change — exactly the blind lever this round exists to avoid.
- *Station camera closer* — deferred, not rejected forever: baby at
  2.4–2.7% of frame height is the residual perception risk, but
  framing passed AC-8 check #1 and a reframe is a dad-facing UX call
  for the re-playtest, not a smallest-correct R5 change.

## Captures (for the re-playtest A/B; station walk re-captured post-fix)

Tool: `tools/walk_demo.gd` (SceneTree, `--mode=fixed-line|station`,
`--speed/--frames`, run with `--fixed-fps 60`; side-on tracking camera,
1 m ground strips, on-screen readout with frame counter, follow speed,
walk_speed_scale, derived cycles/s, clip name). Rendering note: the
first headless `--write-movie` attempt crashed with a C++ backtrace
and produced a 0-byte avi (that build also contained a since-fixed
script error); captures were therefore made windowed on this desktop
(Vulkan, RTX 3070 Ti) via `--write-movie`, then encoded with ffmpeg to
960×540 h264 (Movie Maker records at the 1152×648 window despite
`--resolution`/`window_set_size`, so the encode scales). Station mode
is the real `ProgramStation` driven in-tree at fixed 60 fps through
GO1, editing catch-up, and a second GO at 7.0 s (`station-run-current`
pre-fix shows the GO2 pass-through statue).

| Artifact | Duration | Size (bytes) | Notes |
| --- | --- | --- | --- |
| `walk-current.mp4` | 10.000 s | 1,232,125 | R4 settings, target slightly faster, triceratops, readout `0.55 cyc/s Walk` |
| `walk-r3.mp4` | 10.000 s | 1,455,749 | Identical, `baby.follow_speed = 3.0`, readout `1.11 cyc/s Walk` |
| `walk-ab-r3-vs-r4.mp4` | 10.005 s | 2,385,396 | hstack of the two above (R4 left, R3 right) |
| `walk-r4-slowmo-025x.mp4` | 39.967 s | 1,910,704 | `setpts=4*PTS`, 30 fps out; burned-in source frame counter increments normally |
| `station-run-current.mp4` | 15.000 s | 1,047,683 | Real station run, **post-fix** (baby staged at GO2, trails on foot) |
| `walk-current-contact.png` | — | 354,214 | 10 tiles @1 fps |
| `walk-r3-contact.png` | — | 354,518 | 10 tiles @1 fps |
| `walk-ab-r3-vs-r4-contact.png` | — | 412,245 | 10 tiles @1 fps |
| `walk-r4-slowmo-025x-contact.png` | — | 367,010 | 10 tiles @0.25 fps over the 40 s |
| `station-run-current-contact.png` | — | 431,557 | 12 tiles @1 fps |

## T2 implementation record

Implemented exactly the two Diagnosis levers, nothing else:

- `scripts/baby_dino.gd`: `FOLLOW_RESTART_DISTANCE = 1.55` hysteresis
  in `_step_follow` (settled babies restart only beyond 1.55 m), and
  static `BabyDino.stage_babies_for_run(station, anchor, heading)`
  placing each hatched baby at
  `anchor - heading * 1.8 + side * 1.2` (≈2.16 m from the rex start,
  staggered per baby).
- `scripts/program_station.gd`: `start_run()` calls
  `BabyDino.stage_babies_for_run(...)` after the empty-steps guard
  (one line; the file sits at 999/1000 gd-tools lint lines, helpers
  live in `baby_dino.gd` mirroring `step_station_babies`).
- Tests added, none weakened: `test_follow_restart_hysteresis_band`
  and `test_follow_no_strobe_at_stop_edge` in
  `tests/test_baby_dino.gd`; `test_replay_go_stages_hatched_baby_beside_rex_start`
  and `test_replay_go_baby_trails_without_pass_through_statue` in new
  `tests/test_program_station_r5.gd` (split out because
  `test_program_station.gd` sits at the lint caps of 1000 lines /
  20 public methods; its content is otherwise byte-identical to HEAD).
- `tools/walk_demo.gd` committed (lint/format clean) as the capture
  tool; all temporary probes deleted before the chain.

Before/after (same duty probe, first baby tracked):

| Segment | Duty before → after | Walk cycles before → after | dist_min before → after |
| --- | --- | --- | --- |
| GO2 move (161 f) | 70.2% → **100%** | 1.04 → 1.49 | 0.45 m → 2.18 m |
| Lesson-2 move (161 f) | 63.4% → **100%** | 0.94 → 1.49 | 0.04 m → 2.18 m |
| Lesson-2 turn (54 f) | 88.9% → **100%** | 0.44 → 0.50 | — |
| Lesson-2 celebrate | 39.3% → 96.4% | 0.31 → 0.75 | baby still catching up from trail |
| GO2 celebrate | 100% → 100% | 0.78 → 0.78 | dist_mean 2.74 m → 5.83 m (trailing) |
| Editing after GO2 | 100% → 48.3% | — | arrives and settles beside rex (correct) |
| GO1 celebrate | 41.7% → 41.7% | 0.32 → 0.32 | unchanged (correct arrival idle) |
| Far-target ideal | 600/600 → 600/600 | scale 0.555 → 0.555 | cadence honesty unchanged |

Zero Walk↔Idle transitions remain inside GO2/lesson-2 move+turn
steps (was 2 in GO2, 7 in lesson 2 including the 4-frame strobe);
clamp frames 0 everywhere post-fix.

Re-captures post-fix: `walk-current.mp4` (byte-size identical,
1,232,125 — fixed-line chase untouched), `station-run-current.mp4`
(now trails from GO), `walk-ab-r3-vs-r4.mp4` and
`walk-r4-slowmo-025x.mp4` regenerated from the new walk-current;
`walk-r3.mp4` unchanged (speed override). Sizes/durations in the
table above.

Verification chain (exact brief command, first attempt, no retries):
lint OK · format OK (37 files) · tests **170/170 passed**, coverage
**82.9% lines / 85.4% branches** (min 80) · headless `--import` OK ·
`manifest_verify` PASS (26 assets) · Windows export OK ·
`Test-Path builds\dino-yard-hub.exe` = True.

Export fingerprint after export: `builds/dino-yard-hub.exe` =
109,177,856 bytes, mtime 2026-12-15 00:40:22, sha256
`D1810139EF8DDBF20AC422FB74F2757386806566789A161304F048B0DDA87F4D`;
`builds/dino-yard-hub.pck` = 12,363,328 bytes, mtime 2026-12-15
00:40:23, sha256
`EC8D5D6635C5082EF1F2C9FBF83493F3D58ACA146F3CD4DF7908A98E07923F6D`
(pre-change R4 pck was 10,944,016 bytes; growth is the verification
captures under `res://` packing into the export, preset untouched per
brief touches). `builds/` left in place, uncommitted.

AC-8 stays **pending dad+son re-playtest**; machine evidence only,
no verdict. Residual risk carried to that session: baby height
2.4–2.7% of frame height (camera not reframed in R5).


## Primary verification (conductor-implement, independent rerun)

- **Guard** (`phase_guard.py --track 20261214-nest-persistence --phase R5
  --phase-base a9c5907 --reported-commits 4729d0f`): reported commit matches,
  `can_squash: true`, `state_violations: []`, `secret_violations: []`.
  Blockers were only the expected uncommitted evidence/captures plus the
  pre-existing unrelated untracked `conductor/tracks/20261212-retire-asset-risk/`
  (another track's tree, left untouched). `outside_touches` adjudicated:
  `scripts/program_station.gd` + `tests/test_program_station_r5.gd` are the
  diagnosis-justified GO-staging change (the brief allowed the station only
  with justification; the pass-through statue and 63-70% duty numbers are that
  justification), and `tools/walk_demo.gd` is the capture tool the brief
  requires. The plan Touches line parse is cosmetic (backticks/parenthetical
  text split the glob list).
- **Fix read**: `FOLLOW_RESTART_DISTANCE = 1.55` hysteresis (moving babies stop
  at stop+epsilon = 1.42 m; settled babies restart only beyond 1.55 m) plus
  `BabyDino.stage_babies_for_run(...)` called once from `ProgramStation.start_run()`.
  Tests added, none weakened: `test_follow_restart_hysteresis_band`,
  `test_follow_no_strobe_at_stop_edge`, and the two station replay guards in
  the new sibling file. The new test file is justified by
  `test_program_station.gd` sitting at the gd-tools 1000-line/20-method caps
  (its content is otherwise unchanged).
- **Primary chain rerun** (exact brief command) at the squashed checkpoint:
  lint OK/no issues · format OK (37 files) · **170/170 tests passed**,
  coverage **82.9% lines / 85.4% branches** (min 80) · headless `--import` OK ·
  `manifest_verify: PASS (26 assets checked)` · Windows export OK ·
  `Test-Path builds\dino-yard-hub.exe` -> True. The re-export produced
  byte-identical output (exe unchanged at 109,177,856 bytes, mtime
  2026-12-15 00:40:22; pck 12,363,328 bytes, 00:40:23).
- **Post-export pck fingerprint** (temporary `--main-pack` probe, deleted
  after use): `follow_speed=1.5000 stride=2.70432 restart=1.5500
  stop=1.4000 clip_len=1.0000 derived_cycles_s=0.55467` — the shipped build
  carries the R5 levers and the honest R4 cadence.
- **Artifacts verified**: ffprobe — walk-current / walk-r3 960x540@60 10.0 s,
  walk-ab 1920x540@60 10.0 s, walk-r4-slowmo-025x 960x540@30 39.97 s,
  station-run-current 960x540@60 15.0 s; sizes match the table above.
  `walk-ab-r3-vs-r4-contact.png` visually checked: R3 half reads
  `3.00 m/s ... 1.19 cyc/s`, R4 half `1.50 m/s ... 0.56 cyc/s`, frame
  counter and ground strips visible on both — the A/B is judgeable.
- **Deviations accepted**: new station test file + staging helper placement
  (lint line/method caps); windowed `--write-movie` capture after a headless
  crash (exact failure recorded above); pck growth from verification captures
  packing under `res://` (preset untouched). Noted for the re-playtest:
  staging teleports babies to beside the rex at each GO (deliberate, so they
  trail on foot rather than being passed through), and the station camera
  still frames the baby at 2.4-2.7% of frame height.
- **Squash** (workflow `phase_squash: true`): checkpoint `f995e71`
  "fix(baby): hysteresis + GO staging so babies trail through runs (R5)"
  (7 files, +439/-0). Generated `*.png.import` sidecars from the primary
  `--import` run removed, never committed.
- AC-8 remains **pending dad+son re-playtest** (check #2 needs-work from the
  fifth session; R5 is machine evidence and a judgeable A/B only). Checks
  #1/#3/#4, size verdict, child's words still pending. No verdict claimed.
