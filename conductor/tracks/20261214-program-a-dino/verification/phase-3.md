# Phase 3 Verification — Dad+Son Playtest Hard Gate

- Track: 20261214-program-a-dino — Program-a-Dino core loop
- Phase: 3 — Dad+son playtest hard gate
- Branch: feat/20261214-program-a-dino
- Code head at gate: 59f3b67 (Phase 2 verified; exported build below)
- Status: **PASS** — dad+son re-playtest verdict recorded 2026-12-14 (below).

## What is needed from the humans

Run the exported build `builds/dino-yard-hub.exe` (built from the Phase 2
verified tree; rebuild anytime with the Phase 3 verification command in
plan.md if you want a newer one).

Session script (~10 minutes, gamepad or keyboard both fine):

1. Walk the T. rex to the PROGRAM door in the hub and press the button
   (gamepad south button / Space / Enter) to enter the station.
2. Dad demos once: focus the first WALK card, cycle it, press GO on
   lesson 1 and watch the rex walk to the egg.
3. Hand over: the child completes **lesson 2** (the turn lesson — signs
   unlock after lesson 1; use the "2" sign). Turns must read correctly
   from the angled camera: left vs right must be unambiguous.
4. Record the child's own paraphrase of how to play, verbatim, below.
5. Optional if time: lesson 3 (jump the log) and a deliberate bonk
   (all-WALK cards in lesson 2) — bonk should read as silly, not scary,
   and editing should resume immediately.

## Verdict (dad, re-playtest on rebuilt build, 2026-12-14)

Dad's report, verbatim: "i playtested it. all great"

- **AC-8 verdict:** PASS (dad's call at the hard gate)
- **Child completed lesson 2 unaided after the demo:** Yes
- **Turns read correctly from the angled camera:** Yes, clear
- **Child's verbatim paraphrase of how to play:**

  Not captured this session — dad explicitly skipped recording a
  paraphrase when asked (option "Skip — none recorded"). Recorded
  honestly as a gap, not reconstructed. AC-8's paraphrase criterion is
  therefore met by dad's explicit waiver at the gate, not by captured
  evidence; all other AC-8 criteria (lesson 2 completed unaided after
  demo, turns clear) are dad-confirmed.

- **Notes (legibility, feel, confusion, card/sign readability):**

  Dad: "all great" (see Fix round 1 for the defect this build fixes).

## Pass criteria (spec AC-8)

After a demo the child completes the turn lesson (lesson 2); turns read
correctly from the angled camera; the child's paraphrase of how to play
is recorded verbatim above.

## If the verdict is needs-work

Legibility/feel fixes land inside Phase 3 (max 2 rounds), then the gate
re-stops for re-playtest. AC-8 stays pending-human-gate until a pass
verdict is recorded here. Known watch-items from agent captures
(verification/phase-2.md): rex viewed from behind (heading shown by body
yaw only — a heading cue is pre-authorized by spec if turns confuse);
rex is large relative to a 3.0 m tile (measured-scale reality).

## Agent-side verification at this gate (for context, not the verdict)

Phase 2 head re-verified by the orchestrator: lint 0, format 0,
119/119 tests (90.4% lines / 89.7% branches), manifest PASS (23 assets),
headless export produced builds/dino-yard-hub.exe (109,149,184 bytes).
This does not close AC-8.

## Fix round 1 — station invisible in exported build (2026-12-14)

Dad report (AC-8 needs-work evidence, verbatim):

> after i pressed the A button on door program, i only see dino on
> green ground

### Diagnosis (confirmed in the exported build)

Two defects compound:

1. `PlacementsLoader.spawn_entry()` gated GLB spawns on
   `FileAccess.file_exists(glb_path)`. Imported GLBs have no raw file
   inside an exported PCK, so the gate was false in-export for every
   GLB even though `load()` works. In the editor the same check is
   true, which is why editor captures never showed this.
2. `ProgramStation.build_station()` returned -1 before building the
   foreground boards or tiles when scenery loading failed or a
   nest/log prop spawned null. The scene's static content is ground +
   rex + camera, so an aborted build shows exactly dad's symptom.

Hub scenery uses the same loader per-entry (failures recorded, build
continues), which is why the hub still presented doors and fence.

Probe evidence. Probe script: `tools/probe_export.gd` (kept under
`tools/`, unreferenced by the game). The exported exe ignores
`--script` (tried absolute path and `res://tools/probe_export.gd`; it
launches the hub instead, whose stderr logged
`PlacementsLoader: failed to load placement ...` for essentially
every GLB — indirect confirmation). Documented fallback used instead:
a temporary probe scene (`tools/probe_export_scene.tscn`, since
deleted) set as `run/main_scene` for throwaway probe exports only;
`project.godot` was reverted and the probe scene removed before the
final export.

- Editor (before fix): `godot --headless --path . -s tools/probe_export.gd`
  — all seven paths `FileAccess.file_exists=true`,
  `ResourceLoader.exists=true`, `load()` succeeds.
- Exported build (before fix): probe export via
  `Start-Process godot -ArgumentList '--headless','--export-release','"Windows Desktop"','builds/probe/dino-probe.exe' -Wait`
  (exit 0, 2026-12-14 01:22:33), run headless (exit 0):
  nest/log/rex/dawn-redwood GLBs, station `.tscn`, and
  Fredoka-Bold.ttf all `FileAccess.file_exists=false
  ResourceLoader.exists=true load=<ok>`; `program-placements.json`
  `FileAccess.file_exists=true` (raw PCK file), `load=JSON`.
- Exported build (after fix): same probe scene exported to
  `builds/dino-yard-hub.exe` (exit 0, 01:29:44), run headless
  (exit 0) — identical resource values; GLB `load()` succeeds
  in-export through the fixed gate. Final hub-main export followed
  at 01:31:12 (exe 109,149,184 bytes, pck 7,938,868 bytes); a 12 s
  headless smoke run of the final exe produced zero stderr lines and
  zero `PlacementsLoader: failed to load placement` lines (before the
  fix the hub logged them for essentially every GLB).

### Fix

- `scripts/placements_loader.gd`: `spawn_entry()` now gates on
  `ResourceLoader.exists(glb_path)`; the `load()` null check remains
  the real gate. Failure recording and the `placement_failed` signal
  are unchanged for genuinely missing/unloadable assets.
- `scripts/program_station.gd`: `build_station()` no longer aborts.
  A placements-file failure clamps the scenery count to 0 and the
  build continues; a failed nest/log prop is skipped (the loader
  already printerrs and records the failure; `_apply_props_for_lesson`
  and the celebration already null-guard both props, including on
  lesson switch). Foreground boards, tiles, planning camera,
  `_built=true`, and editing now happen regardless. `_ensure_rex()`
  also null-guards the rex GLB load. Intentional semantics change:
  `build_station()` returns the spawned scenery count (0 when the
  placements file fails) instead of -1 on dressing failure.
- Tests: `test_unbuilt_and_degraded_station_behavior` (renamed from
  `test_unbuilt_station_ignores_focus_run_and_lesson_requests`)
  asserts a bogus `placements_path` still builds tiles + foreground
  into editing, that an unbuilt station still ignores
  focus/run/lesson requests, and that lesson switching survives null
  props. `test_spawn_entry_with_real_glb_spawns_through_resource_path`
  covers spawning a real manifested GLB through the fixed path.
  Existing bogus-GLB failure/signal tests pass unchanged.

### Entry-path captures (agent visual evidence, not the AC verdict)

New `tools/capture_entry.tscn` (windowed foreground run, exit 0; the
runner lives under the root viewport so it survives the door's real
scene change): loads the hub, teleports the rex to the PROGRAM door
`(-8.0, 0.0, -8.0)`, calls `interact_with_nearest_door` (returned
true; station became the current scene), then screenshots planning
and a GO run.

- `entry-station-planning.png` — viewed by the agent: PASS. Full
  station visible (1/2/3 + RETURN signs, WALK×3 + GO boards, path
  tiles, scenery, nest, rex), i.e. not dad's green-ground symptom.
- `entry-station-run.png` — viewed by the agent: PASS. Follow camera
  mid-run, active WALK card highlighted, rex advanced along the path.

### Verification chain (this round)

Run synchronously 2026-12-14: `gd-tools lint` exit 0;
`gd-tools format --check` exit 0 (28 files);
`gd-tools test --coverage --min 80` exit 0 (120/120 passed, 86.4%
lines / 85.9% branches); `godot --headless --path . --import` OK;
`godot --headless --path . -s tools/manifest_verify.gd` PASS (23
assets). Export honesty: the non-headless single-step export was NOT
run; export evidence is the headless `Start-Process -Wait` variant
with quoted preset `"Windows Desktop"` above (exit 0, `Test-Path`
true for exe+pck, fresh sizes/timestamps). AC-8 verdict fields above
remain PENDING.

### Primary verification (orchestrator, independent re-run)

Re-ran at f4136f2: `gd-tools lint` exit 0; `gd-tools format --check`
exit 0 (28 files); `gd-tools test --coverage --min 80` exit 0 (120/120,
86.4% lines / 85.9% branches); headless import OK;
`tools/manifest_verify.gd` PASS (23 assets). Re-exported headless
(exit 0; exe 109,149,184 bytes, pck 7,938,852 bytes, fresh timestamps)
and smoke-ran the exported exe headless for 12 s: stderr 0 bytes — no
`PlacementsLoader: failed to load placement` lines (the pre-fix build
logged one per GLB). Viewed both entry captures: station planning view
and mid-run follow view with highlighted card are present (wide entry
framing also shows hub backdrop; the station itself is fully built).
AC-8 remains PENDING-HUMAN-GATE pending dad+son re-playtest on the new
build.

## Gate closure (2026-12-14)

Dad+son re-playtest on the rebuilt export (head 27cf717): PASS per dad
(above). AC-8 closes on human evidence. Paraphrase gap noted in the
verdict section. Phase 3 complete; proceeding to integrated
verification.
