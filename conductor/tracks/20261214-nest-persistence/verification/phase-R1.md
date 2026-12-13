# Phase R1 Evidence — Human-gate fix round 1: baby walk gait (no sliding)

- Track: 20261214-nest-persistence — Nest persistence: baby hatching, user:// JSON save, parent reset
- Phase: R1 — Human-gate fix round 1: baby walk gait (no sliding) + larger babies
- Date: 2026-12-14
- Branch: `t3/implement-nest-persistence-track`
- Base commit: `7dcb87c`
- Head commit: `c4c8378` (`d7ffa9b` fix, `c4c8378` tests)
- Result: **verified** (fix evidence; the AC-8 verdict itself remains pending a dad+son re-playtest — see Acceptance)

## Commands

| Layer | Command | Exit | Summary |
|---|---|---:|---|
| Lint | `gd-tools lint` | 0 | No lint issues (35 files checked) |
| Format | `gd-tools format --check` | 0 | All 35 files formatted |
| Tests + coverage | `gd-tools test --coverage --min 80` | 0 | 165/165 tests passed; coverage 87.5% lines / 88.5% branches (gate 80%) |
| Import | `godot --headless --path . --import` | 0 | Import clean |
| Manifest | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | `manifest_verify: PASS (26 assets checked)` — manifested GLB sizes/credits unchanged |
| Export | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | Windows Desktop export produced |
| Exe assert | `Test-Path builds\dino-yard-hub.exe` | 0 | `True`; size 109,177,856 bytes |

The chain above was run as the single exact command from the brief
(`gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`), exit 0, followed by the `Test-Path` assert.

One earlier full test run failed 1/165 (`test_hop_animates_then_settles`) and was fixed within the retry budget (see Deviations); the rerun and the final chain are fully green.

## Acceptance

| Requirement | Evidence | Result |
|---|---|---|
| FR-7 — following baby visibly walks in cadence with ground speed instead of sliding | Walk `speed_scale` calibrated per species to actual ground speed (invariant asserted in tests, incl. the speed actually set on the `AnimationPlayer`); distance-locked gait overlay (bob/pitch/roll) advances by distance travelled ÷ stride length in FOLLOW and SETTLE and for the clip-less placeholder; overlay returns to rest at Idle | Verified headlessly (R1.T1/R1.T2) |
| R1.T1.2 — babies a bit larger (~1.35 m largest dimension), still baby-sized vs the rex | Runtime scales raised (below); tests assert measured runtime AABB 1.1–1.6 m, within 0.25 m of the 1.35 m target, and < 2.0 m vs the ~7.7 m rex; manifested GLBs/credits untouched (`manifest_verify` PASS) | Verified headlessly |
| AC-8 check #2 (baby walks while following) | Headless gait evidence above; dad's first-session verdict was "the baby is sliding, not walking" | **Verdict pending dad+son re-playtest** — not claimed here |
| Unchanged behaviour | `FOLLOW_SPEED` 3.0 m/s, follow stop distance 1.4 m, turning, hatch, nest spots, persistence, and cap unchanged (no speed constant changed — measurements below show calibration alone fixes the slide) | Verified |

## Diagnosis (quantitative)

Root cause: `_set_moving()` played the Walk clip at the `AnimationPlayer` default `speed_scale` 1.0 at every ground speed, so one Walk cycle covered `ground_speed × clip_length` metres — far more than the ~1 m baby's body length:

| Species | Walk clip | Implied stride at FOLLOW 3.0 m/s (before) | Implied stride at SETTLE 0.8 m/s (before) | Baby body length (before) |
|---|---:|---:|---:|---:|
| triceratops-base | 1.4 s | 4.2 m | 1.12 m | ~1.00 m |
| compsognathus-base | 0.8 s | 2.4 m | 0.64 m | ~1.00 m |
| stegosaurus-base | 2.4 s | 7.2 m | 1.92 m | ~1.00 m |

At FOLLOW speed each stepping cycle advanced the baby 2.4–7.2× its own body length — feet necessarily slide. The procedural bob also only ran time-based for clip-less babies, so clip babies had no stepping cue at all beyond the (miscalibrated) clip.

### Fix applied (`scripts/baby_dino.gd`)

Stride assumption (stated): one full Walk cycle advances the baby by about its own body length,
`stride_length = manifested_largest_dimension × runtime_scale × 1.0 ≈ 1.35 m` for every species at the new target scale.

(a) Walk cadence calibration — `speed_scale = clip_length_s × ground_speed_m_s ÷ stride_length_m`, recomputed from each step's *actual* advance speed before the already-playing early return (so FOLLOW→SETTLE speed changes apply immediately), clamped to [0.05, 8.0]; rest resets to 1.0:

| Species | Clip | speed_scale at FOLLOW 3.0 m/s | speed_scale at SETTLE 0.8 m/s |
|---|---:|---:|---:|
| triceratops-base | 1.4 s | ≈3.11 | ≈0.83 |
| compsognathus-base | 0.8 s | ≈1.78 | ≈0.47 |
| stegosaurus-base | 2.4 s | ≈5.33 | ≈1.42 |

(b) Distance-locked gait overlay on the Visual holder — phase `TAU × gait_distance_m ÷ stride_length`, where `gait_distance_m` accumulates the actual advance of every FOLLOW/SETTLE step (never raw time): bob `|sin(phase)| × 0.05 m`, pitch `sin(phase) × 0.06 rad`, roll `+sin(phase/2) × 0.05 rad`. Applies to clip babies and to the clip-less placeholder; at rest it gives way to the clip Idle (or the placeholder's gentle breathing). Cadence imposed by the overlay: ≈2.22 cycles/s at FOLLOW, ≈0.59 cycles/s at SETTLE — locked to translation at any speed.

### Baby scale (R1.T1.2)

| Species | Manifested largest dimension | Runtime scale before | Runtime scale after | Largest dimension after |
|---|---:|---:|---:|---:|
| triceratops-base | 6.26 m | 0.16 | 0.216 | ≈1.35 m |
| compsognathus-base | 0.998 m | 1.0 | 1.35 | ≈1.35 m |
| stegosaurus-base | 6.491 m | 0.154 | 0.208 | ≈1.35 m |

`TARGET_MAX_DIMENSION_M` 1.0 → 1.35. Manifested GLB files and manifest measured sizes/credits unchanged (`manifest_verify` PASS, 26 assets). Highlight ring radii raised proportionally (inner 0.62 → 0.84, outer 0.78 → 1.05) to keep framing the larger body. Tests verify the measured runtime AABB per species and that babies stay < 2.0 m next to the ~7.7 m rex.

## Tests added/changed (`tests/test_baby_dino.gd`)

- `test_species_scales_land_near_1_35_metres` — new scale expectations (0.216 / 1.35 / 0.208), measured AABB bounds, still-baby-sized bound.
- `test_gait_calibration_helpers` — stride ≈1.35 m per species; calibration values at both speeds; fallbacks and clamp.
- `test_follow_walk_cadence_matches_ground_speed` — per species: Walk playing, runtime clip lengths match phase-1 measurements, ground speed = 3.0 m/s, implied stride = stride length (5% tolerance), calibrated `speed_scale` actually on the `AnimationPlayer`, gait distance = real displacement (3.0 m), phase = TAU·distance/stride, bob/pitch ranges while moving, rest at Idle on arrival.
- `test_settle_cadence_matches_slower_ground_speed` — stegosaurus SETTLE steps: per-step cadence matches actual (slower) ground speed, full-speed steps show the ≈1.42 scale (asserted < 2.0), bob oscillates while moving.
- `test_placeholder_steps_with_gait_overlay_without_clips` — clip-less baby follows 3.0 m with overlay bob/pitch, no clips, no errors.

## Evidence paths

- `scripts/baby_dino.gd` — calibration, overlay, scale (commit `d7ffa9b`)
- `tests/test_baby_dino.gd` — gait/scale tests (commit `c4c8378`)
- `builds/dino-yard-hub.exe` — exported build from the verification chain (109,177,856 bytes)
- Coverage/test artifacts: `.gd-tools/artifacts/34ff2a7ada934f04a4de1cd194f294c4/artifacts.json` (chain run)

### Stills/gait frames

No exported-build frame sequence is included. The existing capture tools (`tools/capture_entry.gd`, `tools/capture_hub.gd`, `tools/capture_program.gd`) produce single-scene stills; none scripts a baby travelling a measured distance while sampling gait poses. Single stills also cannot prove gait in principle: a frozen pose is identical whether the feet are stepping in cadence or sliding, and cadence/phase-lock are temporal rates, not poses. The temporal proof is the headless assertion set above (player `speed_scale`, gait distance vs real displacement, phase vs distance, bob/pitch oscillation while moving, rest at Idle); the on-screen verdict is the dad+son re-playtest.

## Deviations

- `scripts/baby_dino.gd`: test/diagnostic accessors consolidated into one `gait_snapshot() -> Dictionary` instead of individual getters — the class was over the gd-tools `max-public-methods` lint budget (>20) with separate getters. Stride/calibration helpers required by tests are static.
- `tests/test_baby_dino.gd`: `test_hop_animates_then_settles` now parks the baby idle (`set_follow_target(null)`) before hopping. Reason: with the gait overlay, the SETTLE-wandering baby correctly kept bobbing after the hop ended, so the old "rest = 0" assertions no longer measured hop return-to-rest. This was the one failing test on the first run; fixed within the retry budget, then 165/165 green.
- No other deviations. Speed constants, stop distance, turning, hatch, nest spots, persistence, and cap behaviour untouched; only `scripts/baby_dino.gd` and `tests/test_baby_dino.gd` changed, plus this evidence file (left uncommitted for the primary state commit).

## Notes

- Test-run `*.png.import` sidecars under `conductor/**` were deleted after the chain. Pre-existing untracked items unrelated to R1 (e.g. `conductor/tracks/20261212-retire-asset-risk/`, tracked archive `probe-assets.json` files) were left untouched — R1 runs generated none of them.
- The AC-8 verdict still requires a dad+son re-playtest of the exported build; this report claims only the headless FR-7 fix evidence.

## Primary verification (conductor-implement)

- Re-ran the exact brief chain independently at `c4c8378` (pre-squash): exit 0 — lint OK, format OK (35 files), **165/165 tests**, coverage 87.5% lines / 88.5% branches, import OK, `manifest_verify` PASS (26 assets), export OK, `Test-Path builds\dino-yard-hub.exe` = True (109,177,856 bytes).
- Deterministic phase guard (R1, base `7dcb87c`): `can_squash: true`, reported commits `d7ffa9b`+`c4c8378` matched, no state-file/secret violations, changed files == Touches. Test-generated `probe-assets.json` / `*.png.import` sidecars were cleaned by the primary before the squash.
- Squashed to checkpoint `4fb3739` (workflow `phase_squash: true`). Deviations accepted: consolidated `gait_snapshot()` accessor (lint public-method budget) and `test_hop_animates_then_settles` parking the baby idle (overlay correctness).
- AC-8 verdict remains **pending dad+son re-playtest** of the re-exported build; this section records fix evidence only.
