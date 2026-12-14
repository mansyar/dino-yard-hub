# Nest persistence: baby hatching, user:// JSON save, parent reset — Implementation Plan

> **Branch:** `t3/implement-nest-persistence-track`
> **Base:** `main` @ `306a8bd49bd3b2d05f0499980cd87a9b53d385a3`
>
> Phase states are `pending`, `in_progress`, `verified`, `failed`, or `blocked`.
> Only the primary agent writes this file. Phase subagents report results and the
> primary records them.

## Phase 1: Save service, durable unlocks, baby species manifests

- **Goal:** Profile save/load/reset is headless-proven (fresh, corrupt, round-trip); lesson unlocks survive a simulated restart; three baby species are manifested with measured values.
- **Depends on:** none
- **Covers:** FR-1, FR-6, FR-8, FR-9; AC-1, AC-6, AC-7, AC-9, AC-10
- **Touches:** `scripts/save_service.gd`, `scripts/program_cards.gd`, `assets/polyfork/**/manifest*.json`, `tests/test_save_service*.gd`, `tests/test_program_cards*.gd`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd`
- **Status:** verified

- [x] **P1.T1: SaveService load/save/reset with corruption handling** — covers: FR-1, FR-8
  - [x] **P1.T1.1: Versioned profile load/save with temp-path override and fresh-on-corrupt fallback**
  - [x] **P1.T1.2: Headless tests: round-trip, corrupt file, reset, unwritable path (AC-1, AC-7, AC-9)**
- [x] **P1.T2: Baby species probe and manifest entries** — covers: FR-6
  - [x] **P1.T2.1: Probe the Polyfork catalog for three baby-suitable species; fetch and manifest with measured size/tris/licence (recorded fallback if unavailable)**
- [x] **P1.T3: Durable lesson unlocks via SaveService** — covers: FR-9
  - [x] **P1.T3.1: ProgramCards adopts saved unlocks on load and saves on change; restart-simulation test (AC-10)**
- **Result:** verified
- **Checkpoint:** `1e7f756`
- **Evidence:** conductor/archive/20261214-nest-persistence/verification/phase-1.md
- **Deviations accepted:** `tools/manifest_verify.gd` MANIFEST_PATHS and `tests/test_asset_probe.gd` counts (brief-allowed); GLB/`.import`/`.uid` companions of in-Touches files.

## Phase 2: Hatch, follow, settle, and the hub nest corner

- **Goal:** End-to-end loop proven in the exported build: complete a lesson → baby hatches and follows → exit station → baby settles in the nest → restart → baby still there; cap-12 celebration-only path covered.
- **Depends on:** Phase 1
- **Covers:** FR-2, FR-3, FR-4, FR-5, FR-7; AC-2, AC-3, AC-4, AC-5
- **Touches:** `scripts/baby_dino.gd`, `scripts/program_station.gd`, `scripts/hub.gd`, `scenes/hub.tscn`, `assets/polyfork/prehistoric-valley/hub-placements.json`, `tests/test_baby*.gd`, `tests/test_program_station*.gd`, `tests/test_hub*.gd`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`
- **Status:** verified

- [x] **P2.T1: BabyDino behaviour** — covers: FR-7
  - [x] **P2.T1.1: BabyDino spawn from manifest at baby scale; follow target, settle spot, idle/wander, hop/wiggle; clip motion with bob/hop fallback**
- [x] **P2.T2: Station hatch hook and cap path** — covers: FR-2, FR-5
  - [x] **P2.T2.1: Lesson completion hatches the lesson species (or celebrates only at cap 12); baby follows in station**
- [x] **P2.T3: Hub nest corner and loading** — covers: FR-3, FR-4
  - [x] **P2.T3.1: Nest corner inside the fence (spots + manifested props); saved babies spawn at spots on hub load**
  - [x] **P2.T3.2: Walk-up + button hop/wiggle interaction reusing the door highlight pattern**
- [x] **P2.T4: Persistence and cap evidence** — covers: FR-3, FR-5
  - [x] **P2.T4.1: Restart-persistence and seeded-cap tests; exported-build smoke with seeded save and capture evidence (AC-3, AC-5)**
- **Result:** verified
- **Checkpoint:** `1b72a72`
- **Evidence:** conductor/archive/20261214-nest-persistence/verification/phase-2.md
- **Deviations accepted:** hatch/step statics in `BabyDino` (station line/method budgets); temp-profile isolation in pre-existing hub tests; `tests/test_nest_persistence.gd` outside Touches globs; capture artifacts excluded from the phase squash and committed with this state commit (guard state-file rule).

## Phase 3: Dad+son playtest hard gate

- **Goal:** AC-8 verdict recorded from real play on the exported build; the track stops at this human gate until the verdict (or fix round) is recorded.
- **Depends on:** Phase 2
- **Covers:** AC-8
- **Touches:** `conductor/archive/20261214-nest-persistence/verification/**`
- **Verification:** Human gate - verdict sheet in `verification/phase-3.md` completed by dad+son play (no agent-command verification)
- **Status:** verified (AC-8 pass, 2026-12-15)

- [x] **P3.T1: Dad+son playtest session** - covers: AC-8
  - [x] **P3.T1.1: Exported build: hatch discovery, follow clarity, nest babies after restart, verbatim child paraphrase; record verdict with evidence (any failing check as needs-work)**
- **Result:** **pass** - AC-8 satisfied by real dad+son play across nine sessions on 2026-12-14/15 (R1-R6 fix rounds). Quoted verdicts, each with its build fingerprint: check #1 "yes"; check #2 station ("insside the program game, the baby is fine", R5 build `aa7b2a0`) + hub settle ("looks good now", R6 build `6dcd81f`); check #3 "yees"; check #4 "Yes, it hops"; baby size "Size is right now"; child's words "The baby is walking". No check inferred by an agent; no waiver needed.
- **Checkpoint:** `ae931c9` (verdict sheet); final code checkpoint `66efb1a`
- **Evidence:** `verification/phase-3.md` (verdict sheet), `verification/phase-R1.md`..`phase-R6.md` (fix rounds)

## Phase R1: Human-gate fix round 1 — baby walk gait (no sliding)

- **Goal:** A following (or wandering) baby visibly walks in cadence with its ground speed instead of sliding, and babies are a bit larger/more readable at camera distance while staying baby-sized relative to the rex; hatch, follow targeting/stop distance, nest placement, persistence, and cap behaviour unchanged. Dad addendum verbatim: "baby size could be a bit larger too".
- **Depends on:** Phase 2
- **Covers:** FR-7; AC-8 check #2 fix evidence only (verdict still requires dad+son re-playtest)
- **Touches:** `scripts/baby_dino.gd`, `tests/test_baby_dino.gd`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`
- **Status:** verified (fix evidence only — AC-8 verdict still pending dad+son re-playtest)

- [x] **R1.T1: Match walk cadence to ground speed** — covers: FR-7
  - [x] **R1.T1.1: Diagnose the slide (clip speed vs follow speed at baby scale), then calibrate Walk clip playback and/or a distance-locked gait overlay so stepping reads at both follow and settle speeds**
  - [x] **R1.T1.2: Raise runtime baby scale a bit larger (~1.35 m largest dimension, still baby-sized vs the rex); manifested GLB sizes/credits unchanged, manifest_verify still passes, runtime-vs-manifest documented in evidence**
- [x] **R1.T2: Gait tests and exported-build evidence** — covers: FR-7
  - [x] **R1.T2.1: Headless tests for walk state/cadence while moving, idle at rest, clip-less fallback, and the new baby scale; re-export builds/dino-yard-hub.exe**
- **Result:** verified (headless FR-7 fix evidence; AC-8 check #2 verdict pending re-playtest)
- **Checkpoint:** `4fb3739`
- **Evidence:** conductor/archive/20261214-nest-persistence/verification/phase-R1.md
- **Deviations accepted:** consolidated `gait_snapshot()` accessor (lint public-method budget); hop test parks baby idle (overlay correctness).
- **Second session (2026-12-14):** needs-work — dad verbatim: "the baby is not walking with animation. use blender MCP to rig and make baby animation". R1 cadence/scale fix insufficient; AC-8 check #2 remains needs-work. User-directed fix round R2 below. Checks #1/#3/#4, size verdict, and verbatim child words remain pending.

## Phase R2: Human-gate fix round 2 — Blender-authored baby walk cycle

- **Goal:** Babies visibly walk with a real authored walk-cycle animation (Blender MCP/bpy): inspect each manifested species' rig/clips first, rig/author as needed, export GLBs so Godot plays the walk as an AnimationPlayer clip speed-matched to follow/settle movement. Hatch/follow/settle/persistence/cap/nest behaviour and R1 size change unchanged.
- **Depends on:** Phase 2, R1
- **Covers:** FR-7; AC-8 check #2 fix evidence only (verdict still requires dad+son re-playtest)
- **Touches:** `assets/polyfork/baby-dinosaurs/*.glb`, `assets/polyfork/baby-dinosaurs/manifest.json`, `scripts/baby_dino.gd`, `tests/test_baby_dino.gd`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`
- **Status:** verified (machine evidence; AC-8 verdict pending dad+son re-playtest)

- [x] **R2.T1: Blender walk-cycle authoring and Godot playback sync** — covers: FR-7
  - [x] **R2.T1.1: In Blender (MCP/bpy), inspect each baby GLB's armature/bones/actions; author a real walk cycle (rigging if the existing rig/clip is unusable), export GLBs with the animation, re-measure in Godot and update manifest size/tris/rig_notes if geometry changed (licence/credit unchanged)**
  - [x] **R2.T1.2: Ensure Godot plays the authored Walk clip speed-matched to actual follow/settle ground speed (reuse R1 calibration if compatible); keep R1 size, hatch, follow targeting, nest, persistence, cap unchanged**
- [x] **R2.T2: Walk evidence and full verification** — covers: FR-7
  - [x] **R2.T2.1: Tests proving the authored clip animates the baby while moving (bone/pose change over time, cadence matched); capture walking evidence (frames/clip) from the exported build into verification/; full chain + manifest gate + re-export**
- **Result:** verified (machine) — new Blender-authored 24-frame/1.000 s Walk cycles on all 3 species (diagonal gait quadrupeds, alternating biped; Idle/Run intact), GLBs re-exported pose-only (geometry/weights untouched, manifest sizes/tris/credits unchanged, rig_notes updated; manifest gate PASS). Godot playback proven correct headless through the real BabyDino path — root cause was baby-scale clip amplitude + cadence strobe, not binding, so `baby_dino.gd` is unchanged and R1 calibration now runs against the 1.0 s clips (FOLLOW speed_scale ≈2.22). New regression test `test_walk_pose_moves_leg_bones_while_following` fails if Walk ever stops moving legs. Full chain green + exe re-exported. Deviation: exported station-run frame sequence not captured (synthetic keyboard input could not drive the exported build in the agent session) — Blender stills + in-engine pose measurements stand as machine evidence.
**Checkpoint:** b74a9f7
**Evidence:** conductor/archive/20261214-nest-persistence/verification/phase-R2.md

## Phase R3: Human-gate fix round 3 — calm the baby walk cadence

- **Goal:** Keep the R2 authored walk animation; slow the stepping cadence from ~2.22 cycles/s at FOLLOW to a calm, readable ~1.0–1.3 cycles/s (gait overlay bob slowing with it), playback/constants only — no clip re-authoring. Hatch/follow/settle ground speeds/persistence/cap/nest behaviour, R1 size, and R2 clips unchanged.
- **Depends on:** Phase 2, R1, R2
- **Covers:** FR-7; AC-8 check #2 fix evidence only (verdict still requires dad+son re-playtest)
- **Touches:** `scripts/baby_dino.gd`, `tests/test_baby_dino.gd`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`
- **Status:** verified (machine evidence; AC-8 verdict pending dad+son re-playtest)

- [x] **R3.T1: Calm the walk cadence** — covers: FR-7
  - [x] **R3.T1.1: Measure current FOLLOW/SETTLE cadence (speed_scale ÷ clip length) and overlay bob rate from `gait_snapshot`; adjust calibration/stride constants so FOLLOW cadence lands ~1.0–1.3 cycles/s with the overlay slowing in step, SETTLE cadence recorded honestly; update docs comments to match**
- [x] **R3.T2: Cadence assertions and full verification** — covers: FR-7
  - [x] **R3.T2.1: Update/extend tests (FOLLOW cadence band asserted, pose-change test kept green); full chain + manifest gate + re-export; evidence with before/after cadence table**
- **Result:** verified (machine) — single constant `STRIDE_FRACTION_OF_BODY_LENGTH` 1.0 → 2.0 in `scripts/baby_dino.gd` (stride ~1.35 m → ~2.7 m), slowing both the R1 clip calibration and the distance-locked gait overlay together: FOLLOW cadence 2.219/2.227/2.222 → 1.109/1.113/1.111 cycles/s (inside the 1.0–1.3 band, now asserted by test), overlay bob peaks ~4.44/s → ~2.22/s, SETTLE 0.59 → ~0.30 cycles/s (recorded honestly). R2 clips, ground speeds, sizes, hatch/nest/persistence/cap unchanged. Tradeoff: ~2 body lengths per Walk cycle at FOLLOW (more foot-slip) traded for a calm readable step — dad+son re-playtest judges. Full chain green + exe re-exported (primary rerun).
**Checkpoint:** 0bb1d19
**Evidence:** conductor/archive/20261214-nest-persistence/verification/phase-R3.md

## Phase R4: Human-gate fix round 4 — diagnose why stepping still reads fast, then fix

- **Goal:** Dad re-playtested the R3 build: "the animation are so fast. like really fast" — check #2 needs-work again despite measured cadence halving (2.22 → 1.11 cycles/s, bob peaks 4.44 → 2.22/s). Diagnose first with evidence (export fingerprint, visible leg/bob rate in captured frames, double-driving checks, translation-speed hypothesis), state diagnosis + chosen lever in evidence BEFORE applying it, then apply the smallest correct lever. No blind further halving.
- **Depends on:** Phase 2, R1, R2, R3
- **Covers:** FR-7; AC-8 check #2 fix evidence only (verdict still requires dad+son re-playtest)
- **Touches:** `scripts/baby_dino.gd`, `tests/test_baby_dino.gd` (plus `scripts/program_station.gd` only if diagnosis proves a station-side driver — justify in evidence)
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`
- **Status:** verified (machine evidence; AC-8 verdict pending dad+son re-playtest)

- [x] **R4.T1: Diagnose the perceived speed** — covers: FR-7
  - [x] **R4.T1.1: Confirm exported exe identity vs R3 code; measure visible leg-cycle + bob rates via scripted headless following run (labelled machine evidence); audit double-drive (clip speed_scale, overlay phase, player/tree time scales); weigh 3.0 m/s translation vs ~1.35 m baby size**
- [x] **R4.T2: Apply smallest correct lever + verify** — covers: FR-7
  - [x] **R4.T2.1: State diagnosis + chosen lever in evidence first; implement; update tests honestly (no weakening); full chain + manifest gate + re-export; evidence phase-R4.md**
- **Result:** verified (machine) — diagnosis first, written before the fix: dad provably ran the R3 build (behavioral `--main-pack` pck probe read STRIDE_FRACTION=2.0); headline cadence honest (clip 1.10–1.11 cycles/s, no double-driving found) but visible event rate 2–4× headline (hips bounce 2.33/s, quadruped footfalls 4.44/s, overlay bob stacked at 2.22/s) riding an unchanged 3.0 m/s translation = 2.22 body-lengths/s on a ~1.35 m baby (rex: 0.43/s) — the one quantity R3 never touched. Chosen lever: `FOLLOW_SPEED` 3.0 → 1.5 m/s (one constant; distance-locked calibration halves clip 0.56/s, bob peaks ~1.11/s, hips ~1.11/s, footfalls 2.22/s quad, translation 1.11 body-lengths/s; stride/slip unchanged). Known cost: babies trail rex bursts ~1.65 m/tile, closing in planning time — re-playtest judges. Full chain green + exe re-exported and fingerprinted (primary rerun).
**Checkpoint:** f4f5969
**Evidence:** conductor/archive/20261214-nest-persistence/verification/phase-R4.md

## Phase R5: Human-gate fix round 5 — diagnose why R4 was imperceptible, then fix

- **Goal:** Dad re-playtested the R4 build: "honestly i dont see the difference on the animation speed" — check #2 needs-work again even though measured cadence halved (clip 1.11 → 0.56 cycles/s). Diagnose first with evidence: (1) prove the R3-vs-R4 delta by reading values out of both shipped exes/pcks (follow_speed, stride fraction, derived triceratops speed_scale, resolved Walk clip name/length); (2) explain the perception from the station-run duty cycle (Walk vs Idle fraction, Walk/Idle transitions per tile, arrival-band clamping collapsing ground speed toward MIN_WALK_SPEED_SCALE, clamp strobe); (3) give dad judgeable artifacts — a deterministic ~10 s continuous-walk demo at shipped settings, an R3-vs-R4 A/B of the same 10 s, and a 0.25x slow-motion pass with a visible frame counter, all saved under verification/; (4) then pick the smallest correct lever (hysteresis with separate enter/stop distances if the arrival band strobes — not another blind slowdown; the calibration path if the clip cadence genuinely never halved) and write the diagnosis in `verification/phase-R5.md` BEFORE changing code.
- **Depends on:** Phase 2, R1, R2, R3, R4
- **Covers:** FR-7; AC-8 check #2 fix evidence only (verdict still requires dad+son re-playtest)
- **Touches:** `scripts/baby_dino.gd`, `tests/test_baby_dino.gd`, `tools/walk_demo.gd` (new, diagnostic only — not game code), `conductor/archive/20261214-nest-persistence/verification/**` (demo/A-B/slow-mo captures + phase-R5.md)
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && pwsh -NoProfile -Command "Test-Path builds\dino-yard-hub.exe"`
- **Status:** verified (machine evidence; AC-8 verdict pending dad+son re-playtest)

- [x] **R5.T1: Diagnose the perceptible-vs-measured gap** — covers: FR-7
  - [x] **R5.T1.1: Prove R3-vs-R4 shipped values from both pcks (behavioral probe); measure the real station-run duty cycle and arrival-band clamp/ground-speed collapse; capture a deterministic 10 s continuous-walk demo at shipped settings, an R3-vs-R4 A/B, and a 0.25x slow-mo with frame counter under verification/; write diagnosis + chosen lever in phase-R5.md before code changes**
- [x] **R5.T2: Apply smallest correct lever + verify** — covers: FR-7
  - [x] **R5.T2.1: Implement the diagnosed lever (hysteresis or calibration fix — no blind slowdown); add tests for the new diagnostic path, weaken none; full chain + manifest gate + re-export with exe path/mtime; evidence updated**
- **Result:** verified (machine) — diagnosis written first, before any game-code change: the R3/R4 shipped pcks really do carry the halved cadence (1.109 → 0.555 cycles/s at follow_speed 3.0 → 1.5, stride 2.0 unchanged), so no calibration fix was needed. The missing multiplier was the **duty cycle**: on real station move steps the baby walked only 63–70% of frames (arrival-band strobe: 4 Walk/Idle flips in 5 frames at 1.402–1.418 m; replay GO left the hatched baby behind so the rex passed through at 0.45 m and the baby idled 48/161 frames), reading as "no difference" no matter the speed. Lever: `FOLLOW_RESTART_DISTANCE = 1.55 m` hysteresis (stop 1.42 m / restart 1.55 m) plus `BabyDino.stage_babies_for_run` staging hatched babies ~2.16 m beside the rex at GO. Post-fix duty 100% on both measured move segments, zero Walk/Idle transitions and zero clamp frames, far-target cadence unchanged at 0.555 cycles/s; 170/170 tests (coverage 82.9% lines/85.4% branches), full chain + manifest gate green, exe re-exported and fingerprinted. Judgeable artifacts committed under verification/: 10 s continuous walk, R3-vs-R4 A/B, 0.25x slow-motion with frame counter, post-fix station run. Residual cost for dad to judge: staging teleports babies to beside the rex at GO, and the station camera still frames them at ~2.5% of frame height.
**Checkpoint:** f995e71
**Evidence:** conductor/archive/20261214-nest-persistence/verification/phase-R5.md

## Phase R6: Human-gate fix round 6 — hub settle jitter (diagnose first)

- **Goal:** Dad's sixth-session verdict accepted AC-8 check #2 on the station run ("insside the program game, the baby is fine") but reported a **hub-only** defect: "but in hub, they look jittering". Diagnose in the real hub before changing code — per species over ≥10 s of settle: Walk/Idle transition count/frequency, duty cycle, ground-speed and `walk_speed_scale` distribution (frames at/near `MIN_WALK_SPEED_SCALE`), yaw rate and per-frame yaw sign flips, distance-to-target distribution and crossings of the 0.08 m arrival test, advance vs `SETTLE_SPEED*delta`; confirm every hub baby is in `MODE_SETTLE` and whether overlapping nest spots/parenting contribute. Test the three named hypotheses (hard arrival threshold chasing a moving circle target; `minf(SETTLE_SPEED*delta, distance)` clamp collapsing `speed_scale` toward 0.05; `_face_direction` yaw flip at `TURN_SPEED` 4.0 rad/s). Then apply the smallest correct lever (settle hysteresis / minimum Walk time / slower piecewise wander target / sane settle calibration floor — whichever the numbers name) without touching follow speed, stride, or the R5 station staging. Deliver hub before/after captures (≥10 s, 960x540+, contact sheets) plus a slow-motion or zoomed pass.
- **Depends on:** Phase 2, R1, R2, R3, R4, R5
- **Covers:** FR-7 (readable baby motion) in hub settle mode; AC-8 hub re-playtest evidence (AC-8 as a whole stays pending-human-gate)
- **Touches:** `scripts/baby_dino.gd`, `scripts/hub.gd` (only if the measurement shows hub-side spawning/placement contributes), `tests/test_baby_dino.gd`, `tests/test_hub_nest.gd`, `tools/walk_demo.gd` (hub-settle demo mode), `conductor/archive/20261214-nest-persistence/verification/**`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && pwsh -NoProfile -Command "Test-Path builds\dino-yard-hub.exe"`
- **Status:** completed (machine evidence; hub re-playtest pending)
- **Result:** hub jitter diagnosed as a Walk/Idle limit-cycle strobe — the settle target moved perpetually on its ellipse against the hard 0.08 m arrival test, so a caught-up baby flipped clips every frame (37.9–42.8 transitions/s, 1-frame dwells) while translation stayed smooth (0 clamped / 0 min-scale frames; yaw flips ≤0.17/s; single drive proven). H2/H3/H4/H5 refuted with numbers. Lever (settle only): hold one fixed waypoint on the same ellipse until arrival, idle ≥1.2 s, then pick the next waypoint — transitions 37.9–42.8 → 0.92–1.00/s, median idle dwell 0.0167 → 1.200 s, walk duty 40–43%, wander anchor 0.36–0.46 m. Follow speed 1.5, stride 2.0, follow hysteresis and R5 station staging untouched; R5 tests green. Checkpoint `66efb1a`; evidence `verification/phase-R6.md`; captures `verification/R6-hub-settle-*.mp4` + contact sheets. **AC-8 check #2 (station) stays dad-confirmed PASS; hub settle awaits dad's re-playtest — no verdict inferred.**

- [x] **R6.T1: Diagnose hub settle jitter** — covers: FR-7
  - [x] **R6.T1.1: Per-frame hub measurements per species (transitions, duty, speed/scale distribution, min-scale frames, yaw rate/sign flips, distance/crossings, advance vs SETTLE_SPEED·dt, settle-mode and overlap check); name the mechanism and chosen lever in phase-R6.md before code changes; capture before/after hub clips + contact sheets and a slow-mo/zoomed pass; record that R5's station fix is dad-confirmed**
- [x] **R6.T2: Apply smallest correct lever + verify** — covers: FR-7
  - [x] **R6.T2.1: Implement the diagnosed settle lever (no follow-speed/stride/station-staging changes, no R5 test regressions); add settle tests, weaken none; full chain + manifest gate + re-export with exe path/mtime; evidence updated**

## Phase R7: Review Fixes

- **Goal:** Resolve review findings F1 (fork: `attach_save_service` union resurrects unlocks after an in-process `reset_profile`), F2 (hatch treats a failed save as nest-full and spawns nothing), F3 (`_is_json_int` truncates non-integral floats instead of rejecting them).
- **Depends on:** Phase R6
- **Covers:** F1, F2, F3
- **Touches:** `scripts/save_service.gd`, `scripts/program_cards.gd`, `scripts/baby_dino.gd`, `tests/test_save_service.gd`, `tests/test_persistence_review_fix.gd` (new)
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && pwsh -NoProfile -Command "Test-Path builds\dino-yard-hub.exe"`
- **Status:** verified
- **Result:** F1, F2, F3 fixed; four new tests (all four verified to fail on pre-fix code: 4 failed / 173 passed with the scripts stashed); full chain green on `50ec260` (177/177 tests, 82.0% lines / 84.2% branches, manifest PASS 26 assets, exe exported and asserted).
- **Checkpoint:** `50ec260`
- **Evidence:** `verification/phase-R7.md`

- [x] **R7.T1: Resolve F1 — durable-load supersedes session statics** — covers: F1
  - [x] **R7.T1.1: `SaveService` exposes whether the profile was loaded from a valid on-disk file; `ProgramCards.attach_save_service()` supersedes the statics exactly when durable (saved lessons only) and keeps union-persist for fresh/missing/unwritable profiles; test: unlock 2 via a station, `reset_profile()`, rebuild on the same path, assert locked and not re-persisted**
- [x] **R7.T2: Resolve F2 — hatch gates on real blockers, not save success** — covers: F2
  - [x] **R7.T2.1: `hatch_following` gates on mapped species + `baby_count() < MAX_BABIES`, ignores the save boolean (service logs it), spawns regardless; test: station celebration on an unwritable profile still records one in-memory baby and spawns one follower**
- [x] **R7.T3: Resolve F3 — integral-only JSON ints** — covers: F3
  - [x] **R7.T3.1: `_is_json_int` accepts `int` or an integral float only; sanitize test drops `nest_spot` 2.7 / lesson 1.5 while still accepting `3.0`**

<!--
The primary appends after acceptance:
**Result:** verified
**Checkpoint:** <short-sha>
**Evidence:** conductor/tracks/<track-id>/verification/phase-1.md
-->
