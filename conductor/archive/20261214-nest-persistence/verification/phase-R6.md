# Phase R6 — hub settle jitter ("in hub, they look jittering"; station fine)

Track: `20261214-nest-persistence`. Dad session 6, verbatim: "inside the
program game, the baby is fine. but in hub, they look jittering".

- **AC-8 check #2 (station run) = PASS on the R5 build** (dad-confirmed,
  recorded in the R6 plan commit `910641a`). This round must not regress
  it. The remaining defect is **hub-only settle**.
- AC-8 overall stays **pending dad hub re-playtest** — this file is
  machine evidence only, no verdict.

## Diagnosis (written before any game-code change)

### Setup — exactly what was run

Temporary probe `tools/_r6_probe.gd` (created for this diagnosis,
deleted after use; not committed), run headless from the repo root:

```
godot --headless --path . -s tools/_r6_probe.gd
```

The probe instantiates the **real** `scenes/hub.tscn`, seeds a temp
`user://r6_probe_<stamp>.json` SaveService profile with 3 hatched
babies (`add_baby_for_lesson(1/2/3)` → triceratops spot 0,
compsognathus spot 1, stegosaurus spot 2), sets `hub.save_profile_path`
before `hub.build_hub()` (the real `load_saved_babies()` spawn path),
then steps `hub.step_interaction(1/60, far player)` — the exact call
`Hub._physics_process` makes once per frame — for **720 frames = 12.0 s**
per baby. Per frame it records `is_moving()`, `gait_snapshot()`
(ground speed, walk_speed_scale), displacement, the settle distance
to target (recomputed with the baby's own ellipse formula at
`_elapsed + DT`, i.e. the target the step itself sees), yaw delta, and
anchor distance. Two runs were made: the first sampled the target at
pre-step `_elapsed` (crossings undercounted — discarded); the numbers
below are from the corrected second run (crossings then match the
moving-state transitions exactly, as they must).

### Per-species numbers (12.0 s settle window, 720 frames each)

| Species (spot, anchor) | Transitions (rate) | Walk duty | Walk dwell med/max (n) | Idle dwell med/max (n) | Ground speed min/med/max (m/s, moving frames) | walk_speed_scale min/med/max | Frames scale <0.06 | Clamped-advance frames | Dist-to-target min/med/max (m) | 0.08 m crossings/s | Yaw flips/s | Yaw rate med/max (rad/s) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| triceratops-base (0, 5.9/2.9) | 513 (42.8/s) | 50.8% | 0.017/0.467 s (257) | 0.017/0.183 s (257) | 0.800/0.800/0.800 (366) | 0.2958 const | 0 | 0 | 0.068/0.080/0.374 | 42.8 | 0.17 | 0.012/4.00 |
| compsognathus-base (1, 7.6/2.9) | 466 (38.8/s) | 49.2% | 0.017/0.500 s (234) | 0.017/0.450 s (233) | 0.800/0.800/0.800 (354) | 0.2969 const | 0 | 0 | 0.068/0.080/0.309 | 38.8 | 0.08 | 0.000/4.00 |
| stegosaurus-base (2, 9.3/2.9) | 455 (37.9/s) | 49.6% | 0.017/0.667 s (228) | 0.017/0.700 s (228) | 0.800/0.800/0.800 (357) | 0.2963 const | 0 | 0 | 0.046/0.080/0.392 | 37.9 | 0.08 | 0.000/4.00 |

Supporting numbers:

- Gait distance travelled in 12 s: 4.880 / 4.720 / 4.760 m — exactly
  `walk_frames × SETTLE_SPEED × DT` (366/354/357 × 0.01333) for every
  species.
- Anchor distance while settling: median 0.51–0.52 m, max 0.68–0.69 m
  (wander is alive and bounded by the 0.525 m ellipse components).
- All three babies: `mode == MODE_SETTLE`, `is_settled() == true` for
  the whole window. No overlap problem: anchors are 1.70 / 3.40 /
  1.70 m apart (distinct spots 0/1/2), and the minimum pairwise
  baby-to-baby distance over the window was 0.761 m — no identical or
  overlapping targets, no separation interaction exists in the code.
- Per-frame excerpt (triceratops, frames 27–59 of the discarded-sampling
  run, same deterministic trajectory): after a 28-frame approach walk
  (dist 0.375 → 0.068), the baby alternates Walk/Idle **every single
  frame** — 1 walk frame (advance 0.0133 m toward the target, distance
  falls back under 0.08), 1 idle frame (target moves ~0.006–0.010 m
  away, distance back over 0.08), repeat. Median walk and idle dwell
  are both exactly one frame (0.0167 s) for every species.

Mechanism in one line: the settle target is a **perpetually moving**
ellipse point (components 0.525 m at 0.9/0.7 rad/s ⇒ up to ~0.6 m/s),
the arrival test is a hard **0.08 m** threshold, and one walk advance
at 60 fps is 0.0133 m — so once the baby catches up it limit-cycles
across the threshold at frame rate: Walk clip restarts (pose snapped
to clip start by `AnimationPlayer.play`) ~19–21 times/s per baby,
interleaved with Idle, and the gait overlay toggles on/off with it.
Translation itself is perfectly smooth (constant 0.8 m/s); the
*jitter dad sees is the clip/overlay strobe*, not position noise.

### Double-drive check

- `BabyDino` has **no** `_process`/`_physics_process` (grep: no
  matches); it only moves when `step_behavior` is called.
- For nest babies the sole caller chain is
  `Hub._physics_process → step_interaction → baby.step_behavior(delta)`
  once per baby per frame (`scripts/hub.gd:72,239`). The only other
  `step_behavior` caller (`baby_dino.gd:408` `step_station_babies`)
  steps station-holder babies, a disjoint set.
- Numeric proof of single-stepping in the probe: ground speed on
  every moving frame is exactly 0.8000 m/s and total gait distance
  equals `walk_frames × 0.8 × DT` to 3 decimals for all 3 species —
  a double step would double the per-frame advance/gait total.
- No per-frame re-target/reset: `settle_anchor` is set once at spawn
  (`load_saved_babies`) and never rewritten; the wander target is a
  pure function of `_elapsed` (no state reset between frames).

Single drive confirmed; the strobe above happens under exactly one
step per frame.

### Hypothesis verdicts

| # | Hypothesis | Verdict | Deciding number |
| --- | --- | --- | --- |
| H1 | Hard 0.08 m arrival threshold chasing a ~0.6 m/s moving target ⇒ Walk/Idle strobe by construction | **SUPPORTED (primary)** | 455–513 transitions in 720 frames (37.9–42.8/s) per species; median distance-to-target 0.0799–0.0801 m straddling the 0.08 threshold; median walk and idle dwell both 1 frame (0.0167 s); crossings/s == transitions/s |
| H2 | `minf(SETTLE_SPEED*delta, distance)` clamp ⇒ ground-speed collapse ⇒ speed_scale crawl-snap to 0.05 | **REFUTED** | 0 clamped-advance frames and 0 frames with scale <0.06 in 12 s × 3 species; ground speed min/med/max = 0.800/0.800/0.800 m/s on all 1,077 moving frames; scale constant 0.296. (Arrival 0.08 m > advance 0.0133 m at 1/60, so the clamp branch is unreachable while moving.) |
| H3 | `_face_direction` yaw flip at TURN_SPEED 4.0 ⇒ mesh shakes while translation smooth | **REFUTED as primary** | Yaw sign flips: 1–2 per 12 s (0.08–0.17/s); median absolute yaw rate 0.000–0.012 rad/s. The 4.00 rad/s max is the initial turn onto the wander, not a settle-window oscillation. |
| H4 | Double-stepping / per-frame re-target in the hub (translation itself jitters) | **REFUTED** | Single caller chain (above); per-frame advance exactly 0.01333 m; gait distance = walk_frames × 0.8 × DT exactly; `settle_anchor` written once at spawn. Translation is smooth constant-speed; jitter is clip switching. |
| H5 | Something else (overlap separation, parenting, hop overlay) | **REFUTED** | Anchors 1.70 m apart, minimum pairwise baby distance 0.761 m, no separation code exists; babies sit under NestBabies at identity transform; no hops occur in the window (`_hop_remaining` stays 0, hop not called). The visible amplifier is H1's consequence: each Walk↔Idle flip restarts the clip pose and toggles the gait overlay. |

### Chosen lever + rejected alternatives

**Chosen: piecewise settle waypoint with a genuine idle dwell.**
Hold one fixed wander waypoint (same ellipse, same anchor/radius) until
the baby actually arrives (the existing 0.08 m test, now reachable
because the target no longer moves), then idle in place for a minimum
dwell, then pick the next waypoint further along the same ellipse.
The wander stays alive (successive waypoints keep circulating around
the nest spot); walk segments become straight-line, constant-yaw
steps; idle segments become real stillness. Follow speed 1.5,
`STRIDE_FRACTION_OF_BODY_LENGTH` 2.0, `FOLLOW_RESTART_DISTANCE`, and
the R5 station staging are untouched.

**Rejected alternatives, each tied to a measured number:**

- *Hysteresis-only on the moving target* (stop 0.08 / restart e.g.
  0.30 m, target keeps moving): would stretch the 1-frame dwells to
  ~0.4–0.7 s idles, but the baby would still spend its walk segments
  perpetually chasing a target it can never catch — the measured
  disease is "no reachable rest state" (median distance-to-target
  pinned at the 0.080 m threshold for 12 s), not merely "threshold
  too tight". The briefed goal is "walk a little, then genuinely
  idle"; hysteresis alone never produces a genuine idle beside a
  stationary target.
- *Slower ellipse target only* (halve the 0.9/0.7 rad/s rates): the
  limit cycle survives any target speed — one walk advance (0.0133 m)
  still overshoots the 0.08 m band edge in a single frame and the
  still-moving target still drifts back out within a few frames;
  measured cycle is set by advance-vs-band geometry, not target
  speed. Slowing only reduces 40/s strobe to a slower strobe.
- *Settle calibration floor* (raise the speed_scale floor / ignore
  short advances): refuted by H2 numbers — 0 clamped frames, 0
  min-scale frames, constant 0.800 m/s and 0.296 scale. Nothing to fix;
  changing `MIN_WALK_SPEED_SCALE` would also move follow behaviour.
- *TURN_SPEED / yaw smoothing change*: refuted by H3 numbers —
  0.08–0.17 yaw flips/s and ~0 median yaw rate leave nothing to calm.
- *Hub-side fix* (overlap separation, single-step guard): refuted by
  H4/H5 numbers — single drive proven, anchors 1.7 m apart, minimum
  pairwise distance 0.761 m. `scripts/hub.gd` stays untouched.

### Note on R5 regression scope

R5's station-run fix (follow hysteresis + GO staging) is dad-confirmed
(AC-8 check #2 PASS). The lever above touches only `_step_settle`;
follow/station code paths are not modified, and the R5 test files are
part of the must-stay-green chain.

## Captures

Same tool path and camera for before/after:
`godot --path . -s tools/walk_demo.gd --write-movie <avi> --fixed-fps 60
--resolution 960x540 -- --mode=hub --frames=600` (windowed, Vulkan;
the headless `--write-movie` path crashed in R5 and was not retried).
Baby code was pre-fix for `before`, post-fix for `after`; the first
framing attempt put a placed bamboo trunk between camera and nest,
so the camera offset was moved west and the **before clip was
recaptured pre-fix with the final framing**. Encodes: ffmpeg libx264,
`scale=960:540`, crf 28, yuv420p. Slow-mo derived from `after.mp4`
with `setpts=4*PTS,fps=30` (0.25×, frame counter visible). The zoom
pass is an extra capture of the same base framing at `--zoom=2`.

| Artifact | Duration / frames | Size (bytes) | Notes |
| --- | --- | --- | --- |
| `R6-hub-settle-before.mp4` | 10.0 s @60 fps, 600 f, 960×540 | 410,015 | Real hub, nest corner, 3 settling babies, pre-fix; frame counter + per-baby W/I readout visible |
| `R6-hub-settle-after.mp4` | 10.0 s @60 fps, 600 f, 960×540 | 316,723 | Same tool/camera, post-fix |
| `R6-hub-settle-after-slowmo.mp4` | 40.0 s @30 fps, 1200 f, 960×540 | 512,983 | 0.25× pass of `after`; settle walk legs and ≥1.2 s idles readable frame by frame |
| `R6-hub-settle-after-zoom.mp4` | 10.0 s @60 fps, 600 f, 960×540 | 362,787 | Extra 2× closer pass (`--zoom=2`), all 3 babies large in frame |
| `R6-hub-settle-before-contact.png` | 10 tiles @1 fps (5×2, 384×216) | 490,153 | |
| `R6-hub-settle-after-contact.png` | 10 tiles @1 fps (5×2, 384×216) | 469,316 | Babies at different wander positions per tile; W/I readout varies sanely |
| `R6-hub-settle-after-slowmo-contact.png` | 10 tiles @0.25 fps over 40 s | 600,601 | |
| `R6-hub-settle-after-zoom-contact.png` | 10 tiles @1 fps (5×2, 384×216) | 486,208 | |

Measured transition rate before → after (probe, below): triceratops
42.8/s → 0.92/s, compsognathus 38.8/s → 0.92/s, stegosaurus
37.9/s → 1.00/s.

## After-numbers (same probe, same setup, post-fix)

Re-running the same temporary probe (real hub, seeded spots 0/1/2,
`step_interaction(1/60)` ×720 = 12.0 s) after the fix, before deleting
the probe:

| Species | Transitions (rate) | Walk duty | Walk dwell med (min–max, n) | Idle dwell med (min–max, n) | Ground / scale (moving) | Min-scale frames | Clamped frames | Yaw flips/s | Gait distance |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| triceratops-base | 11 (0.92/s) | 42.9% | 0.808 s (0.383–1.467, 6) | 1.200 s (0.850–1.200, 6) | 0.800 const / 0.2958 const | 0 | 0 | 0.08 | 4.120 m |
| compsognathus-base | 11 (0.92/s) | 40.7% | 0.825 s (0.767–0.833, 6) | 1.200 s (1.117–1.200, 6) | 0.800 const / 0.2969 const | 0 | 0 | 0.17 | 3.907 m |
| stegosaurus-base | 12 (1.00/s) | 40.0% | 0.650 s (0.400–0.933, 7) | 1.200 s (1.200–1.200, 6) | 0.800 const / 0.2963 const | 0 | 0 | 0.08 | 3.840 m |

(The sub-1.2 s idle minima are the trailing partial dwell at the
12 s window edge; every completed idle dwell is 1.200 s. Anchor
distance median 0.36–0.46 m, max ≤0.65 m — wander stays alive and
bounded; minimum pairwise baby distance 0.975 m.)

Before → after summary: transitions/s 42.8/38.8/37.9 → 0.92/0.92/1.00
(~40× calmer); Walk duty 50.8/49.2/49.6% → 42.9/40.7/40.0%; median
idle dwell 0.0167 s → 1.200 s; median walk dwell 0.0167 s →
0.81/0.83/0.65 s; min-scale and clamped frames stay 0; yaw flips/s
unchanged (≤0.17/s, they were never the mechanism).

## T2 implementation record

- Lever (smallest diagnosed, settle-only): piecewise waypoint in
  `_step_settle`. One fixed waypoint on the existing ellipse is held
  until the existing 0.08 m arrival test passes, then the baby idles
  for the minimum dwell, then the next waypoint is picked further
  along the same ellipse. New constants in `scripts/baby_dino.gd`:
  `SETTLE_ARRIVE_DISTANCE := 0.08` (the old hard-coded value, named),
  `SETTLE_RESTART_DISTANCE := 0.35` (minimum waypoint separation from
  the baby when picking), `SETTLE_MIN_IDLE_S := 1.2`,
  `SETTLE_WAYPOINT_STEP_S := 1.9` (ellipse-clock advance per waypoint;
  picker tries up to 8 steps and falls back to the farthest candidate).
  Helpers `_settle_wander_target_at` / `_pick_settle_waypoint`;
  `set_settle_anchor` resets the waypoint state. Untouched: follow
  speed 1.5, `STRIDE_FRACTION_OF_BODY_LENGTH` 2.0,
  `FOLLOW_RESTART_DISTANCE`, station staging, hatch/nest/persistence/
  cap, manifests/GLBs, `scripts/hub.gd`.
- Tests added: `test_settle_transition_rate_is_calm_with_real_idle_dwell`
  and `test_settle_waypoint_is_reachable_and_idle_holds_position`
  (`tests/test_baby_dino.gd`), plus
  `test_step_interaction_settle_transitions_are_calm_in_real_hub`
  (`tests/test_hub_nest.gd`). Ceilings: ≤24 transitions/12 s per baby
  (old code: 455–513), completed idle dwells ≥ min dwell − 2 frames,
  walk dwells ≥0.2 s, duty 15–70%, 0 min-scale frames, anchor bound.
  No existing test weakened; R5 follow/station tests green.
- Tool: `tools/walk_demo.gd` gained `--mode=hub` (real hub scene,
  seeded temp profile spots 0/1/2, nest-corner camera west of the
  occluding bamboo, `--zoom=` factor, frame-counter + W/I readout).
  The hub drives its own stepping in-tree; the demo never steps.
- Verification chain (exact, from repo root): `gd-tools lint &&
  gd-tools format --check && gd-tools test --coverage --min 80 &&
  godot --headless --path . --import &&
  godot --headless --path . -s tools/manifest_verify.gd &&
  godot --headless --path . --export-release "Windows Desktop"
  builds/dino-yard-hub.exe && pwsh -NoProfile -Command "Test-Path
  builds\dino-yard-hub.exe"` — exit 0. Evidence: lint clean, format
  clean (2 test files reformatted by `gd-tools format .` after a
  max-line-length lint fix), **173/173 tests passed**, coverage
  **81.9% lines / 84.1% branches** (≥80%), headless import OK,
  manifest gate PASS (26 assets), export OK, exe assert `True`.
- Export: `builds/dino-yard-hub.exe` — 109,177,856 bytes, mtime
  2026-12-15 01:04:44 local; `builds/dino-yard-hub.pck` 13,943,668
  bytes, 01:04:45. `builds/` left in place.
- The diagnosis probe (`tools/_r6_probe.gd` + `.uid`) was deleted
  after the after-numbers run. This evidence file and the capture
  media are left **uncommitted** for the primary.
- **AC-8 pending dad hub re-playtest** (check #2 station PASS stands;
  hub settle is machine-evidenced only, no verdict here).

## Primary verification (independent re-run, 2026-12-15)

- Squash guard `phase_guard.py --track 20261214-nest-persistence --phase R6
  --phase-base 910641a --reported-commits abd6b86` — commit matched the
  subagent report, `can_squash: true`, no state-file or secret violations.
  `tools/walk_demo.gd` is inside the plan's R6 Touches (the guard's default
  touches glob is narrower) — adjudicated as in-scope; the conditional
  `scripts/hub.gd` touch was not needed. Blockers were only the expected
  uncommitted evidence plus generated `*.png.import` sidecars, which were
  removed (including archive copies produced by the import step), never
  committed.
- Squashed to checkpoint **`66efb1a`** (`fix(baby): calm hub settle so
  babies step then idle`).
- Full chain re-run by the primary, exit 0: `gd-tools lint` clean;
  `gd-tools format --check` 37 files formatted; `gd-tools test --coverage
  --min 80` **173/173 passed**, coverage **81.9% lines / 84.1% branches**;
  `godot --headless --path . --import` OK; `manifest_verify` PASS (26
  assets); Windows export OK; `Test-Path builds\dino-yard-hub.exe` `True`.
- Capture media verified with ffprobe (all 960x540): `R6-hub-settle-before.mp4`
  10.000 s / 410,015 B, `R6-hub-settle-after.mp4` 10.000 s / 316,723 B,
  `R6-hub-settle-after-slowmo.mp4` 40.000 s / 512,983 B,
  `R6-hub-settle-after-zoom.mp4` 10.000 s / 362,787 B; the after contact
  sheet was opened and shows the real nest corner with the three hatched
  babies mid-stride/idle beside the nest prop.
- Scope check against the verdict: settle-only change; follow speed, stride
  fraction, follow hysteresis, and R5 station staging untouched, R5 tests
  green. **AC-8 remains pending-human-gate — dad's hub re-playtest decides.**
