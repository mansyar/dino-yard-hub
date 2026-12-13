# Phase 2 Verification — Station scene, card interaction, run presentation

- Track: `20261214-program-a-dino` (Program-a-Dino)
- Phase: 2 (station scene dressing, card interaction, GO run presentation,
  hub door wiring, evidence captures)
- Date: 2026-12-14
- Branch: `feat/20261214-program-a-dino`
- Base commit: `ac1f194` (chore(conductor): record primary verification for Phase 1)
- Head commit: `8388773` feat(program-a-dino): add station scene with cards,
  run playback and hub door wiring (evidence committed separately on top)
- Result: **verified** — all brief verification commands pass; the exact
  export command was not claimed as a single-chain pass (see Commands).

## What landed

- `scenes/program_a_dino.tscn` — minimal station scene mirroring `hub.tscn`:
  root `Node3D` + `scripts/program_station.gd`, Sun, WorldEnvironment (same
  sky values), Ground, current planning Camera3D, `StationTrex` holder for the
  tyrannosaurus-rex GLB, plus Tiles/Cards/Signs/Props nodes the script builds
  into. Most dressing is built in code (Hub precedent) so tests build the
  station headlessly off-tree.
- `scripts/program_station.gd` — builds chunky tile slabs (start pad green,
  egg tile orange, plain path sand), spawns the manifested nest/log props per
  lesson via `PlacementsLoader`, builds Fredoka Label3D card boards (word +
  geometric motif: walk chevrons, turn arrows, jump arc of dots), GO board,
  lesson signs 1/2/3 and RETURN sign. Owns deterministic run playback
  (`advance_run(delta)` replays `ProgramExecutor.run_route` step records
  sequentially: walk one tile with the Walk clip, turn = yaw lerp in place,
  jump = arc hop incl. over the log, bonk = bump toward the bad tile and back,
  egg = stop, nest celebration wiggle, unlock next lesson in-session, rex
  auto-reset to the start tile), planning/follow camera poses (follow only
  during runs, planning restored after), and edge-triggered keyboard input.
- `scripts/program_cards.gd` — pure, off-tree-testable card-row/focus rules
  (RefCounted): slot counts and all-WALK defaults from the lesson, fixed focus
  order (card slots…, GO, lesson signs 1/2/3, RETURN) wrapping both ends, card
  cycle WALK→TURN LEFT→TURN RIGHT→JUMP→WALK, locked-lesson gating and
  in-session unlock state. Reuses the existing InputMap actions
  (`move_left/right/up/down`, `interact`); `project.godot` untouched.
- Hub door wiring: `HubDoor.is_open()` is true only for the PROGRAM door
  (`HubDoor.STATION_SCENE_PATH = "res://scenes/program_a_dino.tscn"`); other
  doors stay locked and wiggle. `Hub.interact_with_nearest_door()` changes
  scene for the open door only. RETURN sign exits to `res://scenes/hub.tscn`
  (guarded so it is a no-op off-tree and ignored during runs).
- `assets/polyfork/prehistoric-valley/program-placements.json` — hand-authored
  framing scenery (trees/bushes/rocks) referencing already-manifested
  Prehistoric Valley GLBs at scale 1.0 via `PlacementsLoader`; no downloads.
- `tests/test_program_station.gd` — 20 station tests (build paths exercised
  off-tree in `test_hub_scene.gd` style) plus updated hub-door assertions in
  `tests/test_hub_doors.gd` (PROGRAM unlocked/open, other four locked).
- `tools/capture_program.gd`/`.tscn` — capture tool (authorized deviation)
  posing the station through its own testable methods.

## Encoding decisions (recorded per brief)

- **Tile size**: `ProgramStation.TILE_SIZE_M = 3.0` m — the smallest whole
  metre containing the measured rex width 2.2 m (rex manifest:
  2.2 × 4.5 × 7.67 m at scale 1.0). Grid mapping tile `(x, y)` →
  `Vector3(x * 3.0, 0, y * 3.0)`; NORTH = −Z; rex yaw from
  `HubTrex.yaw_for_heading(step_vector)` since the GLB faces +Z locally.
- **Polyfork fallback (no API key)**: only already-manifested assets are used
  (`dinosaur-nest-2be2b8`, `hollow-log-329fd7` per the manifest's CC BY 4.0
  licence, plus framing GLBs already on disk). No downloads were attempted.
- **Egg prop**: the manifested nest GLB reads clearly as a nest holding eggs
  in the captures (white eggs visible in the brown nest ring,
  `planning-lesson3.png`, `run-jump-log.png`), so the authorized hand-authored
  squashed-sphere egg mesh was **not** needed and not added.
- **Exercise of rules**: Phase 1 API (`ProgramExecutor` step records) is
  consumed unchanged; `run_route` records drive playback poses verbatim.
- **Auto-reset choice**: after the egg celebration the rex resets to the
  start tile and editing resumes on the same lesson (recorded choice per
  brief). Bonk also returns to editing on the tile where the run stopped,
  cards unchanged.
- **Input edges**: the station polls `Input.is_action_pressed` with its own
  rising-edge tracking (`_consume_input_edges`) so a press during a run is
  consumed and discarded deterministically instead of leaking a buffered
  `is_action_just_pressed` into the next editing frame.
- **Camera round 1**: after viewing the first captures, the planning camera
  was lowered from (2, 21, 19) to (2, 16, 22) and the follow offset widened
  from (0, 11, 11.5) to (0, 12.5, 14) so card/sign boards stand upright and
  legible in the fixed planning view while the whole lesson-3 path still
  fits; then one test expectation literal was updated to the new offset.

## Commands

Brief verification chain, run synchronously in the foreground at head
`8388773` (export per the brief's honesty rule, see below):

`gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && New-Item -ItemType Directory -Force builds | Out-Null && godot --export-release "Windows Desktop" builds/dino-yard-hub.exe && Test-Path builds/dino-yard-hub.exe`

| Layer | Command | Exit | Summary |
|---|---|---|---|
| Lint | `gd-tools lint` | 0 | `[OK] No lint issues found.` (25 files) |
| Format | `gd-tools format --check` | 0 | `[OK] All 25 file(s) are formatted.` |
| Tests + coverage | `gd-tools test --coverage --min 80` | 0 | 119/119 passed (20 new station tests; suite grew 99 → 119); coverage **90.4% lines / 89.7% branches** (gate 80%) |
| Import | `godot --headless --path . --import` | 0 | Godot 4.7.2 imported cleanly |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | `manifest_verify: PASS (23 assets checked)` — rex manifest 1 asset, prehistoric-valley manifest 22 assets |
| Export (attempt 1) | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` via `Start-Process` | 1 | **Harness error, not a product failure**: the unquoted preset name split into `Windows`, Godot reported `Invalid export preset name: Windows.` and listed the detected `"Windows Desktop"` preset. Re-run immediately with the preset quoted. |
| Export (attempt 2, brief-sanctioned headless variant) | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` via `Start-Process -Wait`, then `Test-Path builds/dino-yard-hub.exe` | 0 | Export exit 0; savepack stored the new station scene/scripts and `program-placements.json`; `Test-Path` True; `builds/dino-yard-hub.exe` 109,149,184 bytes, written 2026-12-14 01:00:35 (not committed). The exact non-headless command as one `&&` chain was **not** claimed as passing; the headless variant above is the export evidence. |
| Capture (all 6 PNGs, one run) | `godot --path . --resolution 1280x720 res://tools/capture_program.tscn -- capture_dir=res://conductor/tracks/20261214-program-a-dino/verification` (windowed, foreground via `Start-Process -Wait`) | 0 | Saved `planning-lesson1.png`, `run-mid-walk.png`, `egg-celebration.png`, `planning-lesson3.png`, `run-jump-log.png`, `run-bonk.png`, each 1280×720; no script errors |
| Capture (round 0, superseded) | same command | 0 | First run exposed two capture-tool bugs (wrong method names `switch_lesson`/`set_card_at`); fixed in the tool only, production code untouched. A lingering windowed Godot process from that run was killed before proceeding. |

Tool side effects handled: untracked `.png.import` sidecars generated by the
import/capture/export runs under `verification/` and `conductor/archive/`
were deleted (not committed); `project.godot` is untouched (not in
`git status`); `builds/` artifacts are not committed. The untracked
`conductor/tracks/20261212-retire-asset-risk/` folder predates this phase and
was left alone.

## Acceptance criteria

| ID | Criterion | Evidence | Status |
|---|---|---|---|
| AC-1 | PROGRAM hub door opens the station scene; other doors locked | `HubDoor.is_open()` only for `sign_word == "PROGRAM"`; `HubDoor.STATION_SCENE_PATH = "res://scenes/program_a_dino.tscn"`; `tests/test_hub_doors.gd` (`test_every_door_responds_but_only_program_opens`); export savepack contains `program_a_dino` scene | pass |
| AC-2 | Station frames the whole lesson path (start..egg, incl. log), card row and signs in the fixed planning view | `planning-lesson3.png` (viewed): full L-path, log across the path, nest on the egg tile, signs 1/2/3 + RETURN, 5 card boards + GO, all legible; `planning-lesson1.png` (viewed) | pass |
| AC-3 | Focus order cards→GO→signs→RETURN wraps both ends; button cycles WALK→TURN LEFT→TURN RIGHT→JUMP→WALK; locked signs only wiggle | `test_focus_wraps_both_ends_in_the_fixed_order`, `test_card_button_cycles_every_card_and_wraps_the_label`, `test_locked_lesson_sign_wiggles_once_and_never_switches`, `test_movement_actions_drive_focus_and_interact_cycles` | pass |
| AC-4 (glow) | Focus highlight is steady (never strobing); active card glows stronger during a run | `test_focus_highlight_is_steady_and_follows_focus` (emission 0.65 focus / 1.5 active card / 0 otherwise); planning captures show the focused first card glowing lime vs green neighbours | pass |
| AC-5 | GO replays the route sequentially: walk/turn/jump poses, follow camera during run only | `test_lesson_three_jump_turn_egg_and_log_prop`, `test_follow_camera_tracks_the_run_and_planning_returns`, `test_bonk_bumps_toward_the_bad_tile_and_resumes_editing`; `run-mid-walk.png`, `run-jump-log.png` (viewed) | pass |
| AC-6 | Bonk bumps toward the bad tile and resumes editing; cards unchanged, no fail/score/timer state | `test_bonk_bumps_toward_the_bad_tile_and_resumes_editing`; `run-bonk.png` (viewed): rex bumped past the last path tile toward the off-lesson tile, nest to the east | pass |
| AC-7 | Egg stops the run, celebrates, unlocks the next lesson sign in-session, rex resets to start | `test_egg_run_unlocks_next_lesson_sign_and_resets_the_rex`; `egg-celebration.png` (viewed): rex standing on the nest tile in the follow view just after arrival | pass |
| AC-9 | All input ignored during a run; RETURN exits to hub anytime except during a run | `test_all_input_is_ignored_during_a_run`, `test_return_sign_records_the_exit_without_a_tree`, `test_unbuilt_station_ignores_focus_run_and_lesson_requests` | pass |
| AC-10 | Deterministic, headless-testable; ≥80% line coverage on new GDScript; no pressure logic | 119/119 tests off-tree, coverage 90.4% lines / 89.7% branches; `test_station_scripts_and_scene_have_no_pressure_logic` scans station scripts/scene for score/timer/pressure terms | pass |

## Captures

All PNGs are 1280×720 in this directory, produced by
`res://tools/capture_program.tscn` (windowed) posing the station via its own
testable methods (`select_lesson`, `set_card`, `start_run`, `advance_run`).
Each PNG was viewed with the read tool before the verdict below. Round 1
(camera fixes after first viewing) is what is committed.

| File | Pose | Legibility verdict |
|---|---|---|
| `planning-lesson1.png` | Lesson 1 planning view, default cards, focus on slot 1 | Path start pad → nest, signs 1 (orange/current) / 2 / 3 (grey/locked), RETURN, WALK×3 + GO all readable; focused card glows. **Legible.** |
| `planning-lesson3.png` | Lesson 3 planning view (largest lesson) | Whole L-path incl. log prop across the path and nest on the egg tile (1,-4); signs 1/2 green unlocked, 3 orange current; WALK×5 + GO readable. **Legible — AC-2 validated for the largest lesson.** |
| `run-mid-walk.png` | Lesson 1, mid second WALK (follow camera) | Rex mid-tile on the path, signs/RETURN along the bottom edge; card row is below the follow frame by design (glow verified by tests, AC-4). **Legible for the run pose.** |
| `run-jump-log.png` | Lesson 3, mid JUMP arc over the log | Rex airborne with the log directly beneath its feet/tail; nest visible on the egg tile to the east. **Legible.** |
| `run-bonk.png` | Lesson 2 all-WALK, mid-bonk bump | Rex pushed past the final path tile toward the off-lesson tile it bumped into; nest adjacent east. Bump reads in motion; still pose is clear. **Legible.** |
| `egg-celebration.png` | Lesson 1 just after reaching the egg (celebration wiggle) | Rex standing on the nest tile in the follow view (nest ring under its feet). **Legible as the egg-arrival pose.** |

## Deviations

- `tools/capture_program.gd`, `tools/capture_program.tscn`,
  `tools/capture_program.gd.uid` — new, outside Touches; explicitly
  authorized by the brief ("Authorized deviation outside Touches … following
  tools/capture_hub.gd precedent"). The tool additionally resizes the
  viewport image to exactly 1280×720 before saving (this box's HiDPI window
  otherwise yields a 2560×1440 physical texture) and poses the
  `egg-celebration` shot 1.6 s after the mid-walk pose so it lands just
  inside the celebration window ( `advance_run` consumes celebration time
  within the same call).
- `scripts/hub.gd`, `tests/test_hub_doors.gd` — outside Touches; explicitly
  authorized ("authorized outside-Touches edits to `scripts/hub.gd` … and
  `tests/test_hub_doors.gd` (only PROGRAM-locked assertions)"). `hub.gd`
  opens the station for the PROGRAM door and guards the scene change with
  `is_inside_tree()`; the door tests now assert PROGRAM unlocked/open and the
  other four doors locked.
- Off-tree guard deviation (recorded): the brief suggested guarding with
  `get_tree() != null`; calling `get_tree()` off-tree emits an engine error
  (`Parameter "data.tree" is null.`) that fails the gd-tools runner, so both
  `scripts/hub.gd` and `scripts/program_station.gd` use `is_inside_tree()`
  before `get_tree().change_scene_to_file(...)` instead. Smallest change,
  same intent.
- `scripts/program_station.gd` input polling deviation: manual rising-edge
  polling instead of `Input.is_action_just_pressed()` (see Encoding
  decisions) — required for deterministic tests/captures; no `project.godot`
  change.
- No hand-authored egg mesh (not needed — see Encoding decisions). No
  `project.godot` change. No Polyfork downloads or API use.

## Evidence paths

- This file: `conductor/tracks/20261214-program-a-dino/verification/phase-2.md`
- Captures: `planning-lesson1.png`, `planning-lesson3.png`, `run-mid-walk.png`,
  `run-jump-log.png`, `run-bonk.png`, `egg-celebration.png` (this directory)
- Code: `scripts/program_station.gd`, `scripts/program_cards.gd`,
  `scripts/hub_door.gd`, `scripts/hub.gd`, `scenes/program_a_dino.tscn`,
  `assets/polyfork/prehistoric-valley/program-placements.json`
- Tests: `tests/test_program_station.gd`, `tests/test_hub_doors.gd`
- Export proof: `builds/dino-yard-hub.exe` (109,149,184 bytes, 2026-12-14
  01:00:35; build artifact, not committed)
- Test run artifacts: `.gd-tools/artifacts/44cd9ce9612641958baf9b8bfde1adc5/artifacts.json`
  (not committed)

## Commits

- `8388773` feat(program-a-dino): add station scene with cards, run playback and hub door wiring
- This evidence file and the capture PNGs are committed separately on top of
  `8388773`.

## Notes

- Station file is 990 lines after a lint-driven trim (1000-line cap);
  `ProgramCards` keeps the pure rules small and off-tree so the station stays
  under the cap without losing coverage (90.4% overall lines).
- Mid-run captures frame the rex (follow camera), so the card row sits below
  the frame during runs; the stronger active-card glow (AC-4) is asserted by
  `test_focus_highlight_is_steady_and_follows_focus` and the steady focus
  glow is visible in both planning captures.
- Lesson switching is mid-edit only (refused during/celebration states) and
  resets cards, focus, rex pose and per-lesson props, per the pinned plan.

## Rework round 1

Finding (from the superseded captures below): the follow camera framed the
rex tightly during runs — in all four run captures (`run-mid-walk.png`,
`run-jump-log.png`, `run-bonk.png`, `egg-celebration.png`) the card row was
completely out of frame (only sign tops clipped the bottom edge in
`run-mid-walk.png`), so the glowing executing card was not wall-legible
during a run. At the celebration the nest sat centered on the egg tile under
the rex, so only its edge showed under the rex's tail. The original Notes
bullet above recorded the card row below the frame during runs; this rework
fixes both findings. The planning camera is unchanged.

Fix (smallest framing change; helpers keep their signatures and the
lerp/snap plumbing is untouched):

- `scripts/program_station.gd`: `FOLLOW_OFFSET` pulled back to
  (0, 15.5, 19); `follow_camera_position` blends x halfway toward the
  planning x and clamps camera z to >= 18 (south of the card row at
  z = 7.5), so the row stays in the bottom of frame while the rex is still
  tracked gently; `follow_look_target` aims 35% (`FOLLOW_LOOK_BLEND`) from
  the rex's chest toward the card-row anchor (1.5, 1, 7.5).
- Nest offset: `EGG_NEST_OFFSET = (0.9, 0, 0.9)` applied at both egg-prop
  placements (initial spawn in `build_station` and per-lesson reposition in
  `_apply_props_for_lesson`), moving the nest toward the camera/side within
  the egg tile so it stays visible beside the rex at the celebration.
- Tests: updated the pinned follow-pose and nest-position assertions; added
  a deterministic framing check (`_check_follow_framing_keeps_cards_in_frame`,
  called from `test_follow_camera_tracks_the_run_and_planning_returns`)
  projecting every card/GO board center and the rex chest from the follow
  pose at every path tile and segment midpoint of lessons 1–3 (16:9, fov
  from the built camera) and asserting cards/GO stay in the bottom strip
  (|x| <= 0.92, -0.95 < y < -0.05) with the rex in frame. Documentation
  comments were condensed to stay under the station file's 1000-line lint
  cap (999 lines) and the framing check is a private helper called from the
  existing follow test to stay under the test file's public-method cap; no
  behavior change from either trim.
- `tools/capture_program.gd`: celebration shot timing 1.6 s → 1.685 s after
  the mid-walk pose, landing 0.29 s into the celebration (|wiggle angle|
  ≈ 0.1 rad, near its peak) instead of near a zero crossing.

Recaptures (windowed, foreground,
`godot --path . res://tools/capture_program.tscn --resolution 1280x720`,
exit 0; every new PNG viewed before these verdicts were written):

- `run-mid-walk.png` — PASS: full card row (3× WALK + GO) readable at the
  bottom with the executing card highlighted; signs 1/2/3/RETURN in frame;
  rex mid-path upper-center.
- `egg-celebration.png` — PASS: card row in frame (last WALK highlighted);
  nest with eggs clearly visible beside the rex at the egg tile (previously
  hidden under the body), captured near the computed wiggle peak; the
  ~6° tilt itself is subtle in a still at this scale.
- `run-jump-log.png` — PASS: rex airborne over the log; all five cards +
  GO in frame at the bottom with the executing card highlighted; nest
  visible on the egg tile.
- `run-bonk.png` — PASS: rex at the blocked tile facing the nest tile;
  nest clearly visible beside the path; 4 cards + GO in frame, executing
  card highlighted.
- `planning-lesson1.png` / `planning-lesson3.png` — PASS (planning camera
  unchanged): signs, cards and GO legible as before; nest now sits offset
  within the egg tile, visible beside/behind the rex.

Chain re-run (exact Phase 2 command, synchronous): lint OK; format
--check OK (25 files); tests 119/119 passed, coverage 90.4% lines
(89.7% branches, threshold 80%); headless import OK; manifest_verify PASS
(23 assets checked); the non-headless export step produced a fresh
`builds/dino-yard-hub.exe` (109,149,184 bytes, written during this run;
`Test-Path` True — build artifact, not committed). `project.godot` import
side effects were reverted; generated `*.png.import` sidecars for the
captures were cleaned and are not committed.

Superseded: the six capture PNGs committed at `11a05e8` are replaced by the
recaptures above (all six re-rendered because the nest offset also affects
both planning views; poses and camera paths otherwise unchanged). The
original Notes bullet claiming the card row sits below the frame during
runs is superseded by this section.

## Primary verification (orchestrator, independent re-run + capture review)

- Independent chain re-run by the primary at head 4389c55 (before squash):
  lint exit 0; format --check exit 0 (25 files); tests 119/119 passed,
  90.4% lines / 89.7% branches; manifest_verify PASS (23 assets);
  headless export produced builds/dino-yard-hub.exe (109,149,184 bytes)
  and .pck with fresh timestamps.
- Capture review by the primary: round-1 run captures framed the card row
  out (follow camera) — issued rework round 1. After rework, primary viewed
  all six PNGs: planning views show whole path/cards/signs; run views keep
  card row + GO in frame with the executing card glowing; bonk view shows
  the offending card highlighted; egg view shows nest beside the rex and
  lesson 2 sign unlocked (green).
- Scope: diff from phase base touches only Touches files plus authorized
  deviations (scripts/hub.gd, tests/test_hub_doors.gd,
  tools/capture_program.gd/.tscn, .gd.uid sidecars, PNG evidence).
  Tool-run side effects (project.godot, .png.import sidecars) reverted/cleaned.
- Task commits squashed into one phase commit c659ade; tree verified
  identical to delegate head for all non-evidence files.
