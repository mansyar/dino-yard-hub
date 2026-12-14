# Phase R3 evidence — calm the walk cadence (AC-8 check #2 fix round)

Status of AC-8: **pending dad+son re-playtest.** No AC-8 verdict is claimed
here. Dad's third-session verdict on check #2 was needs-work on cadence only
("i think the animation is there. but the cadence is so FAST. like really
fast"). Checks #1/#3/#4, the size verdict, and the child's words remain
pending and were not inferred. This file is machine evidence only.

## Mechanism

One constant changed in `scripts/baby_dino.gd`:

- `STRIDE_FRACTION_OF_BODY_LENGTH`: **1.0 -> 2.0**

`stride_length_for_species()` = manifested largest dimension x runtime scale
x this fraction, and that single stride drives both consumers:
`calibrated_walk_speed_scale()` (Walk clip `speed_scale`) and the gait
overlay phase in `_update_visual_offset()` (TAU x distance / stride). Doubling
the stride therefore halves both the clip cadence and the overlay rate
together — no mode-aware stride, no new knobs. One full Walk cycle now
advances the baby ~2 body lengths (~2.7 m at baby scale) instead of ~1 body
length (~1.35 m). File-header, constants-block, `stride_length_for_species`,
and `gait_snapshot` doc comments updated to state the new semantics.

Frozen items untouched (verified by diff scope): FOLLOW_SPEED 3.0,
SETTLE_SPEED 0.8, FOLLOW_STOP_DISTANCE, TURN_SPEED, hop constants, runtime
scales (0.216 / 1.35 / 0.208), GLBs/clips/manifests, hatch/follow/settle
targeting, nest, persistence, cap, SaveService/ProgramCards/Hub/ProgramStation.

## Measured cadences

Method: the R2 Walk clips are 1.000 s on all three species, so cycles/s at a
given ground speed equals `walk_speed_scale`. Before-values were measured by
running the new cadence-band assertion against the old constant (it failed
with triceratops 2.219, compsognathus 2.227, stegosaurus 2.222 cycles/s for
both clip and overlay); after-values are the same snapshot quantities from
the passing suite, cross-checked against
`scale = clip_length x ground_speed / stride`. SETTLE figures are at the full
0.8 m/s settle speed. Overlay "phase cycles/s" = ground_speed / stride; the
bob term is `|sin(phase)|`, so visible bob peaks run at twice the phase rate.

| Species | Stride before -> after (m) | FOLLOW scale & cycles/s before | FOLLOW scale & cycles/s after | SETTLE scale & cycles/s before | SETTLE scale & cycles/s after | Overlay phase at FOLLOW before -> after (cycles/s) | Bob peaks at FOLLOW before -> after (/s) |
|---|---|---|---|---|---|---|---|
| triceratops-base | 1.352 -> 2.704 | 2.219 | 1.109 | 0.592 | 0.296 | 2.219 -> 1.109 | 4.44 -> 2.22 |
| compsognathus-base | 1.347 -> 2.695 | 2.227 | 1.113 | 0.594 | 0.297 | 2.227 -> 1.113 | 4.45 -> 2.23 |
| stegosaurus-base | 1.350 -> 2.700 | 2.222 | 1.111 | 0.593 | 0.296 | 2.222 -> 1.111 | 4.44 -> 2.22 |

After: FOLLOW cadence ~1.11 cycles/s per species, inside the target
1.0-1.3 cycles/s band; overlay bob peaks ~2.22/s (was ~4.44/s) — no fast
jitter left, clip and overlay slowed in step by construction.

## Tradeoff note (honest)

The price of the calmer cadence is foot-slip: the authored Walk cycle now
plays at ~1.11x while the body covers ~2.7 m per cycle at FOLLOW speed
(before: ~2.22x over ~1.35 m), so the feet travel less ground per cycle than
the body does and will visibly glide/slip more. Readability was prioritized
per dad's verdict; the re-playtest is the judge of whether the slip reads as
acceptable against the calmer step. SETTLE also drops, 0.59 -> ~0.30
cycles/s: nest wander steps become slow and deliberate rather than when the
old clip borderline hurried. A single mode-independent stride was kept
because it preserves the snapshot semantics (one stride value feeds both
consumers) and the SETTLE rate follows from the same formula with no extra
knob; if dad finds SETTLE too limp at re-playtest, a mode-aware effective
stride is the follow-up lever, not more constants now.

## Tests changed (`tests/test_baby_dino.gd`)

- `test_gait_calibration_helpers`: stride expectations ~1.35 m -> ~2.7 m
  (incl. unknown-species fallback); helper formula values at the new stride
  (FOLLOW 1.111, SETTLE 0.296 at stride 2.7 m). Fallback/clamp checks kept.
- `test_follow_walk_cadence_matches_ground_speed`: **added explicit R3 band
  assertions** — derived cycles/s (`walk_speed_scale / walk_clip_length_s`)
  and overlay cycles/s (`ground_speed / stride_length`) both asserted within
  [1.0, 1.3] at full FOLLOW speed, per species, via `gait_snapshot()`. All
  previous assertions in the test kept unchanged.
- `test_settle_cadence_matches_slower_ground_speed`: comment numbers updated
  (~0.59/~2.22 -> ~0.30/~1.11); assertion (`< 1.0` at full settle speed) kept.
- `test_walk_pose_moves_leg_bones_while_following` thresholds and all other
  R1/R2 assertions untouched; nothing weakened.

## Verification chain

Exact chain from the brief, first attempt, exit code 0 (no retry needed):

```
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && pwsh -NoProfile -Command "Test-Path builds\dino-yard-hub.exe"
```

Outcome: lint OK (no issues); format OK (35 files; `tests/test_baby_dino.gd`
was auto-formatted once before committing); tests 166/166 passed, coverage
87.5% lines / 88.5% branches (threshold 80%); headless import OK;
`manifest_verify: PASS (26 assets checked)`; Windows export OK;
`Test-Path builds\dino-yard-hub.exe` -> True. The re-exported exe is left in
place at `builds/dino-yard-hub.exe`. No exported-build walking capture was
attempted (the R2 synthetic-input deviation stands).

Generated sidecars cleaned afterwards: all untracked `*.png.import` under
`conductor/**` and the untracked `probe-assets.json` copy under
`conductor/tracks/20261212-retire-asset-risk/` were removed. (The tracked
`conductor/archive/20261212-retire-asset-risk/verification/probe-assets.json`
is committed history, not a generated sidecar, and was left alone.)

Commit: `8201d96 fix(baby): slow walk cadence to a calm readable rate`
(code + tests together). Not pushed; no PR. This evidence file is
deliberately left uncommitted for the primary.

AC-8 pending dad+son re-playtest.

## Primary verification (conductor-implement, independent rerun)

- Deterministic guard (`phase_guard.py --phase R3 --phase-base 3d19182`):
  commits match the subagent report, `can_squash: true`, no state/secret
  violations, changed files exactly `scripts/baby_dino.gd` +
  `tests/test_baby_dino.gd` (in Touches). Deviation accepted: none needed —
  the tracked archive `probe-assets.json` was left alone; only regenerated
  untracked sidecars/probe copies were removed.
- Primary rerun of the exact chain at `8201d96`: lint OK; format OK (35
  files); tests 166/166 passed, coverage 87.5% lines / 88.5% branches
  (threshold 80%); headless import OK; `manifest_verify: PASS (26 assets
  checked)`; Windows export OK; `Test-Path builds\dino-yard-hub.exe` ->
  True. (`builds/` is gitignored; the exe is left in place for playtest.)
- Squash (workflow `phase_squash: true`): single-task commit already, reset
  to checkpoint `0bb1d19` "fix(baby): slow walk cadence to a calm readable
  rate" (2 files, +48/-24).
- Accepted cadences (primary): FOLLOW ~1.11 cycles/s all species (band
  1.0-1.3 asserted by test), overlay bob peaks ~2.22/s (was ~4.44/s);
  SETTLE ~0.30 cycles/s (was ~0.59). Tradeoff stands as recorded above:
  ~2 body lengths per Walk cycle at FOLLOW — more foot-slip, traded for a
  calm readable step; dad+son re-playtest judges.
- AC-8 remains **pending dad+son re-playtest** (check #2 needs-work on
  cadence from the third session; animation presence confirmed by dad).
  Checks #1/#3/#4, size verdict, child's words still pending. No verdict
  claimed by machine evidence.

## Post-R3 re-playtest verdict (dad, via control tower, 2026-12-14)

Re-playtest of the R3 build (head `1350d34`, exe rebuilt 2026-12-14 11:24).
Verbatim: "the animation are so fast. like really fast". Check #2 needs-work
again (cadence): halving the measured cadence did not change the verdict.
Fix round R4 (diagnose first, then fix) owns the next step; AC-8 stays
pending-human-gate. Checks #1/#3/#4, size, child's words not inferred.
