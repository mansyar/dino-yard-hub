# Phase R4 evidence — diagnose why stepping still reads fast, then fix (AC-8 check #2)

Status of AC-8: **pending dad+son re-playtest.** No AC-8 verdict is claimed
here. Dad's fourth-session verdict on the R3 build (head `1350d34`, exe
rebuilt 2026-12-14 11:24) was needs-work on cadence again, verbatim: "the
animation are so fast. like really fast". Checks #1/#3/#4, the size verdict,
and the child's words remain pending and were not inferred. This file is
machine evidence only. All probe output below is scripted headless machine
evidence (temporary SceneTree scripts, deleted after use).

## Diagnosis

R4.T1 asked four questions. Answers, in order:

### 1. Export identity — PROVEN: dad ran the R3 build (hypothesis (a) dead)

- `builds/dino-yard-hub.exe` mtime 2026-12-14 11:24:02, size 109,177,856;
  sibling `builds/dino-yard-hub.pck` (the preset sets
  `binary_format/embed_pck=false`, `export_path="builds/dino-yard-hub.exe"`)
  mtime 11:24:02, size 10,943,600. The R3 code commit `0bb1d19` is timestamped
  11:24:03 — the export ran one second before the commit that recorded the
  same tree (consistent with the R3 verification chain ending in export,
  then the commit).
- Stronger than timestamps: a temporary probe script run against dad's pck
  itself (`godot --headless --main-pack builds/dino-yard-hub.pck -s <probe>`)
  printed `PCKPROBE stride_triceratops=2.70432 frac=2.0` — the loaded
  `res://scripts/baby_dino.gdc` from dad's pck reports
  `STRIDE_FRACTION_OF_BODY_LENGTH = 2.0` and a triceratops stride of
  2.70432 m. Pre-R3 that fraction was 1.0 (stride ~1.35 m). **Conclusion
  strength: proven** (behavioral read of the shipped bytecode, not string
  archaeology; raw pck string searches are meaningless here because the
  exported `.gdc` entries are zstd-compressed, and `.md` files are not
  exported at all, so file-presence arguments prove nothing either way).
- No other `.exe` copies exist in the repo (recursive search: only
  `builds/dino-yard-hub.exe`).

So dad really did run the halved-cadence build, and his verdict did not
change. Hypotheses (b) and (c) remain.

### 2. Visible rates — headline cadence is honest, but it understates visible events (hypothesis (b) partially confirmed)

Scripted headless run (temporary SceneTree probe, deleted afterwards):
each species follows a far target at full FOLLOW speed, stepped at fixed
1/60 s per physics frame for 6.0 s simulated while its AnimationPlayer
advances on engine frames exactly as in the real game. Sampled foot-bone
world positions (baby-local after inverse transform), visual-holder
Y/pitch/roll, hips-bone Y, and clip position; cycles counted from clip
wraps and windowed peak counts.

| Quantity (FOLLOW, R3 code) | Snapshot claim | Measured (6 s) |
|---|---|---|
| Ground speed | 3.0 m/s | 3.0 m/s (18.0 m travelled, all species) |
| Walk clip cycles/s (leg swing per foot) | 1.11 | 1.10–1.11 (6.6 cycles, clip_len 1.0 s, speed_scale 1.109–1.113) |
| Holder bob peaks/s | 2.22 (abs-sine doubling) | 2.33 (14 peaks/6 s windowed count) |
| Holder pitch peaks/s | 1.11 cycles/s | 1.17 (7 peaks/6 s) |
| Holder roll | 0.56 cycles/s (sin(phase/2)) | analytic; slow axis, window counter insensitive |
| Front-foot fore/aft peaks/s | = clip cycles | 8 peaks/6 s ≈ counts at clip rate +edge |
| Front-foot lift (Y) peaks/s per foot | (not claimed) | triceratops 8/6 s; compsognathus & stegosaurus 14/6 s = 2.33/s |
| Hips (body) bounce peaks/s | (not claimed) | 2.33 (14/6 s, all species); range 0.047–0.070 m |

And the clip alone, with no translation and no overlay (second temporary
probe: Walk played manually at speed_scale 1.111, no `step_behavior`):

| Clip-only quantity | Measured |
|---|---|
| Hips bounce | 2.33 peaks/s, range 0.023–0.026 m (the Blender clips bounce the hips twice per cycle — expected for a quadruped gait, present in the biped clip too) |
| Foot-lift (Y) peaks per foot | triceratops & stegosaurus 2.33/s; compsognathus 1.33/s |
| Foot fore/aft peaks | ≈ clip cycles/s |

Two facts fall out:

- **No discrepancy in the headline number.** In-tree clip position wraps
  confirm the AnimationPlayer really advances at 1.10–1.11 cycles/s at
  FOLLOW. Nothing is secretly double-speed.
- **The headline number is not the visible event rate.** At R3 FOLLOW the
  eye gets, per second: 4 foot-lift/land events (quadrupeds: 4 feet ×
  1.11 cycles/s; compsognathus 2 × 1.11 = 2.22/s) plus a body bounce at
  2.33/s plus pitch extremes at ~2.2/s. The gait overlay's `absf(sin(phase))`
  bob peaks twice per stride and is phase-locked to the clip (both derive
  from the same distance/stride), stacking its 0.05 m bounce on top of the
  clip's own hips bounce — hips range with overlay 0.047–0.070 m vs
  clip-only 0.023–0.026 m. R3 halved every one of these rates (hips bounce
  was ~4.4/s pre-R3), but the combined visible rhythm a viewer sees is
  still ~2.3 body bounces/s and ~4.4 footfall flashes/s on a 1.35 m baby.

### 3. Double-driving audit — clean

- Grep of `scripts/` for `speed_scale` / `time_scale` / AnimationTree:
  the only baby AnimationPlayer speed assignments are in
  `BabyDino._set_moving` (`scripts/baby_dino.gd` lines 475–481). No
  `AnimationTree` anywhere in scripts or scenes; no `time_scale` in
  `project.godot` or any script; GLB `.import` files carry no animation
  speed overrides. `ProgramStation`'s own rex player is a different player
  and is never speed-scaled.
- `_set_moving(true)` runs every step, but the already-playing early
  return (line 485) means `play()` is not restarted; reassigning the same
  `speed_scale` value each frame does not restart or jump clip position
  (confirmed by the measured wrap count above matching the snapshot).
- Babies are stepped exactly once per frame in both owners:
  `ProgramStation._process` (editing path, line 199) or `advance_run`
  (line 425, with `_process` returning immediately after), and
  `Hub.step_interaction` once per nest baby (line 239). No double-step.
- Overlay composition: bob `abs(sin(phase))` (2 peaks/cycle), pitch
  `sin(phase)` (extremes synchronous with bob peaks), roll
  `sin(phase*0.5)` (half rate). Hop adds on top only during its 0.5 s
  window (hatch/greet), not while following. Quantified total while
  following: as tabled in §2 — the overlay contributes amplitude, not
  extra event frequency beyond its bob doubling, and the clip itself
  already bounces at 2.33/s.

### 4. Translation hypothesis — supported (hypothesis (c))

- Baby ground speed at full chase: 3.0 m/s on a ~1.35 m baby =
  **2.22 body-lengths/s** (measured 18.0 m in 6.0 s). The baby crosses a
  3.0 m station tile in 1.0 s.
- Rex comparison from `ProgramStation` code: `TILE_SIZE_M = 3.0` per
  `STEP_DURATION = 0.9` s → 3.33 m/s during steps, on a 7.67 m rex
  (manifest `measured_size_m.z`) = **0.43 body-lengths/s**. The baby
  translates ~5× faster relative to its body than the rex.
- Translation is the one major motion quantity R3 did **not** change
  (stride 1.0 → 2.0 changed clip/overlay rates only; FOLLOW_SPEED stayed
  3.0). Dad's verdict did not change either. At 2.22 body-lengths/s the
  baby is in a continuous chase during every run (rex burst speed
  3.33 m/s > baby cap 3.0 m/s, so the baby is at full speed essentially
  whenever a run plays), and no stride choice makes that read calm:
  a shorter stride raises leg cadence toward frantic; R3's longer stride
  already trades foot-slip for a slower paddle under a racing body.

**Diagnosis root cause:** the frantic read is not a hidden speed-up — the
export was R3, the clip really cycles at 1.11/s, and nothing double-drives.
It is the combination of (i) an unchanged sprint-speed translation
(2.22 body-lengths/s, the only quantity R3 left alone and the only one
consistent with an unchanged verdict after a halving), carrying (ii) a
visible event rate 2–4× the headline cadence (clip hips bounce and
foot-lift flashes at ~2.33/s, quadruped footfalls at 4.44/s, overlay bob
stacked on top at the same 2.22/s rhythm). Fixing cadence alone (R3) could
not change the verdict because the dominant signals — translation and the
clip-internal bounce/footfall rates at the calibrated speed — stayed fast
in absolute terms.

## Chosen lever

**Reduce the baby-specific follow ground speed: `FOLLOW_SPEED` 3.0 → 1.5 m/s**
(one constant in `scripts/baby_dino.gd`; `follow_speed` instances default
from it).

Why this is the smallest change that addresses the diagnosed cause:

- It is one constant, and because the gait is distance-locked by
  construction, this single change recalibrates everything coherently:
  ground speed 3.0 → 1.5 m/s (2.22 → 1.11 body-lengths/s), Walk
  `speed_scale` 1.111 → 0.556 (0.56 clip cycles/s), overlay bob peaks
  2.22 → 1.11/s, clip hips bounce 2.33 → ~1.17/s, quadruped footfalls
  4.44 → 2.22/s. Every measured frantic rate halves, including the one
  quantity (translation) that R3 never touched. Foot-slip ratio is
  unchanged (stride and calibration formula untouched).
- Rejected alternatives, by the probe evidence:
  - *Remove/reduce the gait overlay (keep hop):* clip-only probe shows the
    hips still bounce 2.33/s and feet still flash at up to 2.33/s/foot
    without any overlay; removal only cuts bounce amplitude
    (0.047–0.070 → 0.023–0.026 m) and leaves translation and footfall
    rates untouched. Insufficient for the diagnosed cause.
  - *Single-sine bob instead of abs-sine:* cuts holder bob peaks
    2.22 → 1.11/s but the clip's own 2.33/s hips bounce and all footfall
    and translation rates remain. Insufficient.
  - *Mode-aware / larger stride:* changes cadence through the same
    stride constant R3 already doubled — i.e. halving cadence again,
    which dad's unchanged verdict already falsified as a sufficient
    lever — while leaving the 2.22 body-lengths/s translation and
    doubling foot-slip again. Rejected.
  - *Recalibration fix:* no double-driving exists to fix (§3).
- Rex-gap implication (honest): during run steps the rex bursts at
  3.33 m/s, so a 1.5 m/s baby falls behind by ~1.65 m per tile step
  (~6.6 m over a 4-tile run), closing ~2.1 m during the 1.4 s celebrate
  and the rest during the unbounded planning/editing time (babies keep
  stepping while editing) before the next GO. The baby trails its target
  more during runs; follow targeting and stop distance are unchanged.
  Whether that trailing reads as charming or as lagging is for the
  dad+son re-playtest to judge — it is the known cost of the only lever
  that addresses translation.
- SETTLE speed (0.8 m/s), stride (2.0 body lengths), scales, hop, hatch,
  targeting, nest, persistence, cap, and all other systems are untouched.
  `scripts/program_station.gd` needs no change (no station-side driver
  was found), so it is not in the Touches for this fix.

## Fix implemented

`scripts/baby_dino.gd` (only code change):

- `FOLLOW_SPEED`: **3.0 → 1.5** m/s, with an R4 comment block stating the
  diagnosis and the rex-gap implication. Header and stride-constant
  comments updated to the new numbers (FOLLOW ~0.56 cycles/s, bob peaks
  ~1.1/s, ~1.1 body lengths/s). Stride fraction (2.0), calibration
  formula, overlay, hop, scales, and stop distance untouched.

`tests/test_baby_dino.gd` (expectations traced to the lever, none weakened):

- `test_gait_calibration_helpers`: FOLLOW formula case now uses
  `BabyDino.FOLLOW_SPEED` → 0.556; stride expectations and
  fallback/clamp cases unchanged.
- `test_follow_walk_cadence_matches_ground_speed`: cadence band
  [1.0–1.3] → **[0.5–0.65] cycles/s** (clip and overlay), travelled
  distance expectation 3.0 m → `20 × 0.05 × FOLLOW_SPEED`; implied-stride
  invariant, applied-speed_scale, bob/pitch range, and arrival assertions
  unchanged. **Added R4 guards:** visible bob-peak rate
  (`2 × overlay_cycles_per_s`, the abs-sine doubling) ≤ 1.3/s and
  translation ≤ 1.25 body-lengths/s at full chase, per species — these
  assert the diagnosed defect stays fixed, not just the headline cadence.
- `test_follow_closes_distance_and_turns_toward_target`: step count to
  the same <3.5 m bound raised 20 → 40 steps (3.0 m travelled at the new
  speed); arrival/idle assertions unchanged.
- `test_placeholder_steps_with_gait_overlay_without_clips`: travelled
  distance 3.0 m → `20 × 0.05 × FOLLOW_SPEED`.
- `test_settle_cadence_matches_slower_ground_speed`: comment updated
  (~1.11 → ~0.56 FOLLOW scale); assertions unchanged.
- `test_walk_pose_moves_leg_bones_while_following`: untouched and green.

### Before/after visible rates (scripted headless machine evidence)

Same 6 s in-tree probe rerun after the fix (fixed 1/60 s steps, far
target; exact quantities from clip-position wraps and travelled
distance; bob/hips/footfall rates derived using the per-cycle
multiplicities measured before — 2 bob peaks/cycle, 2 hips bounces/cycle,
4 footfalls/cycle quadruped, 2 biped — windowed peak counters at the
slower rate undercount smooth peaks, so derived rates are stated as such):

| Quantity at full FOLLOW | Before (R3) | After (R4) |
|---|---|---|
| Ground speed | 3.0 m/s | 1.5 m/s (9.0 m in 6 s, measured) |
| Body-lengths/s (÷1.35 m) | 2.22 | 1.11 |
| Walk clip cycles/s per foot | 1.10–1.11 (measured) | 0.55–0.56 (measured, 3.3 cycles/6 s) |
| Walk speed_scale | 1.109–1.113 | 0.555–0.557 |
| Holder bob peaks/s | 2.22 theory / 2.33 measured | 1.11 (derived, 2/cycle) |
| Clip hips bounce/s | 2.33 measured | ~1.11 (derived, 2/cycle) |
| Footfall events/s | 4.44 quad / 2.22 biped | 2.22 quad / 1.11 biped (derived) |
| Stride / foot-slip ratio | 2.0 body lengths | unchanged |

AC-8 pending dad+son re-playtest. No exported-build verdict claimed.

## Verification

Exact chain from the brief, run from repo root (first run, no retries
needed, exit 0):

```
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && pwsh -NoProfile -Command "Test-Path builds\dino-yard-hub.exe"
```

Outcome (2026-12-14, Godot 4.7.2.stable.mono):

- `gd-tools lint`: OK, no issues.
- `gd-tools format --check`: OK (one test file reformatted by
  `gd-tools format` before the chain; check passes).
- `gd-tools test --coverage --min 80`: **166/166 tests passed**
  (incl. `test_walk_pose_moves_leg_bones_while_following` and the new
  R4 bob-peak/body-length guards), coverage **87.5% lines / 88.5%
  branches** (threshold 80%).
- `godot --headless --import`: OK.
- `tools/manifest_verify.gd`: PASS (26 assets).
- Export: `builds/dino-yard-hub.exe` rebuilt in place (109,177,856 bytes,
  2026-12-14 11:40:41; pck 10,944,032 bytes); `Test-Path` → True.
- Post-export fingerprint (same behavioral probe as §1, run against the
  new pck via `--main-pack`): `PCKPROBE2 follow_speed=1.5 frac=2.0` —
  the shipped build carries the R4 lever.

Generated `*.png.import` sidecars under `conductor/**` were cleaned;
temporary diagnostic scripts were deleted. `builds/` is untracked and
left re-exported in place per the brief. Evidence file left uncommitted
for the primary. AC-8 pending dad+son re-playtest — no verdict claimed.

## Primary verification (conductor-implement, independent rerun)

- Deterministic guard (`phase_guard.py --phase R4 --phase-base c9eb19a`):
  commit matches the subagent report, `can_squash: true`, no state/secret
  violations, `ok: true`, blockers `[]`. Changed files exactly
  `scripts/baby_dino.gd` + `tests/test_baby_dino.gd` (the guard's touches
  parse of the conditional station allowance is cosmetic). Deviations
  accepted: `program_station.gd` untouched (no station-side driver found —
  correct per the audit); test expectation changes traced to the lever
  (cadence band [1.0–1.3] → [0.5–0.65] cycles/s at the halved speed, added
  bob-peak ≤1.3/s and translation ≤1.25 body-lengths/s guards, step counts
  recomputed from FOLLOW_SPEED) — no weakened assertions beyond the named
  mechanism.
- Diagnosis independently read: export fingerprint proven (behavioral
  `--main-pack` probe of dad's pck: STRIDE_FRACTION=2.0), visible rates
  measured headless (clip honest at 1.11/s; hips bounce 2.33/s, footfalls
  4.44/s, translation 2.22 body-lengths/s), no double-driving. Lever
  `FOLLOW_SPEED` 3.0 → 1.5 m/s is the smallest change addressing the
  diagnosed translation cause; alternatives rejected on probe evidence.
  Known cost recorded: babies trail rex bursts (~1.65 m/tile), closing in
  planning time — re-playtest judges.
- Primary rerun of the exact chain at `9647464`: lint OK; format OK (35
  files); tests 166/166 passed, coverage 87.5% lines / 88.5% branches
  (threshold 80%); headless import OK; `manifest_verify: PASS (26 assets
  checked)`; Windows export OK; `Test-Path builds\dino-yard-hub.exe` ->
  True. (`builds/` is gitignored; exe left in place for playtest.)
- Squash (workflow `phase_squash: true`): single-task commit already, reset
  to checkpoint `f4f5969` "fix(baby): slow follow speed so the gait reads
  calm" (2 files, +58/-21). Regenerated `*.png.import` sidecars and the
  untracked probe copy removed, never committed.
- AC-8 remains **pending dad+son re-playtest** (check #2 needs-work from
  the fourth session; R4 is machine evidence only). Checks #1/#3/#4, size
  verdict, child's words still pending. No verdict claimed.

## Fifth session verdict (post-R4) — R5 opened

Dad re-playtested the R4 build (worktree head `e7ddfb7`; exe rebuilt
2026-12-14 11:42:22, relaunch confirmed by the tower; judged during the
station run while the baby follows the rex). Recorded verbatim:

> "honestly i dont see the difference on the animation speed"

So the R4 halving was not perceptible: AC-8 check #2 remains needs-work and
the measured-vs-visible model in §2/§4 above is incomplete somewhere. R5 is
diagnose-first again (shipped-build delta proof, station-run duty cycle /
arrival-band clamping measurement, a judgeable 10 s continuous-walk demo plus
R3-vs-R4 A/B and 0.25x slow-motion), with the lever chosen only after the
diagnosis is written to `verification/phase-R5.md`; no further blind
slowdown. Checks #1/#3/#4, size verdict, child's words still pending.
