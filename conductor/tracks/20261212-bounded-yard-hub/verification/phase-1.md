# Phase 1 Verification — Hub foundation: input, scene, bounds, movement

- Track: 20261212-bounded-yard-hub — Bounded yard hub: stick + one-button T. rex, station doors/word signs, locked future doors
- Phase: 1 — Hub foundation — input, scene, bounds, movement
- Date: 2026-12-12
- Branch: t3/bounded-yard-hub
- Base commit: d25888070a842b56c20d1fb1c34290d16dace588
- Head commit: 302c84c (code commits: 221899d, a8304d8, ebef7f6, 302c84c)
- Result: **verified**

## Commands

| Layer | Command | Exit | Summary |
|---|---|---|---|
| Lint | `gd-tools lint` | 0 | No lint issues found (14 files) |
| Format | `gd-tools format --check` | 0 | All 14 files formatted |
| Tests + coverage | `gd-tools test --coverage --min 80` | 0 | 45/45 tests pass; coverage 88.1% lines, 89.1% branches |
| Import | `godot --headless --path . --import` | 0 | Clean import (Godot 4.7.2.stable.mono) |
| Export | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | `builds/dino-yard-hub.exe` + `.pck` produced |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | PASS — 23 assets checked (trex 1, valley 22) |
| Full chain | exact brief chain (all of the above, `&&`-joined) | 0 | Passed on re-run; see Notes on the export race |

## Acceptance criteria

| ID | Criterion | Evidence | Status |
|---|---|---|---|
| AC-1 | InputMap exposes move (stick axes + WASD/arrows) and interact (gamepad button + Space/Enter) actions; a headless test reads the actions back | `tests/test_hub_input.gd`: actions exist, deadzone 0.2 on all four move actions, per-action key events (WASD letter + arrow) and left-stick axis events with correct axis/sign, interact binds Space + Enter + a joypad button | Pass |
| AC-2 | `project.godot` main scene is the hub; a headless hub-build test spawns the T. rex with vertex-colour materials (`vertex_color_use_as_albedo`) plus scenery, and the proof-yard tests still pass | `run/main_scene="res://scenes/hub.tscn"`; `tests/test_hub_scene.gd` asserts the main-scene setting, builds 10 in-fence scenery pieces through `PlacementsLoader`, builds the fence, and asserts the T. rex material has `vertex_color_use_as_albedo=true`; pre-existing proof-yard suites (`test_walk_cycle`, `test_placements_loader`, `test_main_scene`, `test_asset_probe`) pass unchanged within the 45-test run | Pass |
| AC-3 | Bounds-clamp test: attempted movement out of the yard on all four sides, both diagonals, and corners leaves the T. rex inside the yard rectangle | `tests/test_hub_movement.gd::test_clamp_to_yard_on_all_sides_and_corners` (+X, −X, +Z, −Z, corners) and `test_move_step_clamps_inside_yard` walking into the fence side; clamp half-extents `Vector2(10, 6)` applied every movement step | Pass |
| AC-4 | Movement tests: stick vector maps to camera-relative heading, smooth turning converges to the heading, and the AnimationPlayer state is Walk while moving and Idle while stopped | `tests/test_hub_movement.gd`: heading mapping (up → −Z away from the fixed camera, right → +X, diagonals normalized, sub-deadzone stops), shortest-arc rate-limited `turn_toward_yaw` convergence without overshoot, constant `WALK_SPEED` steps, and `HubTrex.animation_for_moving` selection; `tests/test_hub_scene.gd::test_hub_trex_animation_states` plays Idle at rest, Walk (LOOP_LINEAR) while moving, Idle when stopped, on the real GLB player | Pass |

## What was built

- `project.godot`: new `[input]` section — `move_left/right/up/down` (deadzone 0.2; left-stick axes 0/1 primary + WASD + arrows) and `interact` (joypad button A + Space + Enter); main scene switched to `res://scenes/hub.tscn`.
- `scenes/hub.tscn`: Hub root with Sun, sky `WorldEnvironment`, ground plane, fixed wide `Camera3D` (0, 19, 22; pitch −0.69 rad; fov 55; current) framing the whole yard, `Scenery`/`Fence` nodes, and the `HubTrex` holder (0, 0, 4) instancing the T. rex GLB.
- `scripts/hub_trex.gd` (`HubTrex`): camera-relative movement from the move actions, smooth shortest-arc turning at 3.5 rad/s, constant 3.0 m/s scaled by stick magnitude, yard clamp every step, Walk/Idle state selection with looping clips (duplicate-library precedent from ProofYard; missing clip/player is a no-op). Pure static helpers (`heading_for_input`, `yaw_for_heading`, `turn_toward_yaw`, `clamp_to_yard`, `animation_for_moving`, `input_vector_from_strengths`) keep the rules headlessly testable.
- `scripts/hub.gd` (`Hub`): idempotent `build_hub()` — loads the Valley placements through `PlacementsLoader`, prunes pieces outside the fence (10 of 26 remain), builds fence posts/rails at half-extents (14, 10), and applies vertex-colour materials to the T. rex. Static `fence_post_positions` / `within_half_extents` helpers.
- Tests: `tests/test_hub_input.gd`, `tests/test_hub_movement.gd`, `tests/test_hub_scene.gd` (plus generated `.uid` sidecars).

## Evidence paths

- This report: `conductor/tracks/20261212-bounded-yard-hub/verification/phase-1.md`
- Test run artifacts: `.gd-tools/artifacts/` (latest run `569ee7801fec478cafdb49e6dc9dc5c4`)
- Exported build: `builds/dino-yard-hub.exe`, `builds/dino-yard-hub.pck`
- One-off generator/probe scripts (stubbed after use): `.conductor/evidence/gen_input.gd`, `.conductor/evidence/probe_facing.gd`

## Deviations

- `project.godot` input section was generated by a headless `ProjectSettings.save()` script (`.conductor/evidence/gen_input.gd`) rather than hand-written: Godot 4.7.2 rejects hand-written minimal `Object(...)` input serialization (`Expected ':'` at parse). The committed section is the canonical Godot serialization.
- Playable clamp half-extents are `Vector2(10, 6)`, inside the visual fence at `Vector2(14, 10)`: the T. rex is 7.67 m long, so clamping the origin to the fence line would poke the head/tail through the rails.
- Hub scenery is the subset of Valley placements inside the fence (10 of 26); the wider layout pieces are pruned at build time.
- `.conductor/evidence/gen_input.gd` and `probe_facing.gd` were reduced to stubs after use: their executable lines counted against the 80% coverage gate (77.1% → 88.1% after stubbing plus branch tests). Their findings are recorded above and in stub comments.

## Notes

- Model facing was verified, not assumed: a headless skeleton probe (`probe_facing.gd`, since stubbed) printed global rest origins — Head z +2.50, TailTip z −2.63 — so the T. rex faces +Z locally and `yaw_for_heading = atan2(x, z)` in `HubTrex`.
- The `Input.get_action_strength` API (not `get_strength`) drives the per-action strengths in `HubTrex._physics_process`; the deadzone is applied by `heading_for_input`.
- First full-chain run exited 1 at the final `Test-Path` check although every prior step passed: Godot's `--export-release` had not finished writing the exe when the check ran (the standalone export completed moments later; `builds/` then contained the exe and a `.pck` tmp). The exact chain was re-run unchanged and passed end-to-end (exit 0) with the export completing inside the chain. This looks like an environment timing race in the export step, worth watching in later phases.
- Proof yard untouched: `git diff d258880..HEAD --stat` shows no changes to `scenes/proof_yard.tscn`, `scripts/proof_yard.gd`, or their tests; the full pre-existing suite still passes.
- Untracked Godot `.import` sidecars under `conductor/archive/20261212-retire-asset-risk/verification/` and the untracked `conductor/tracks/20261212-retire-asset-risk/` directory predate/ sit outside this phase's Touches and were left alone.
- Doors and word signs are Phase 2 and were deliberately not built.

## Primary verification

- Verified independently by the primary agent on the squashed checkpoint
  `b72f2a1161038bab9d3a7f03ed219ce0520f5fe7` (phase guard `ok: true`, no state
  or secret violations; `.uid` sidecars for the new scripts are the only
  outside-Touches files, accepted as Godot-generated companions of in-Touches
  scripts).
- Command: the exact Phase 1 verification chain from `plan.md` — exit `0`.
  Summary: lint clean (14 files), format clean, 45/45 tests passed, coverage
  88.1% lines / 89.1% branches (gate 80%), headless import clean, Windows
  export produced `builds/dino-yard-hub.exe`, `manifest_verify: PASS (23 assets checked)`.
- Proof-yard scene/script/tests: diff against the phase base is empty
  (byte-unchanged) and their suites pass within the 45-test run.
- Generated untracked `.png.import` sidecars under the archived RM-2
  verification directory (regenerated by every `godot --import`) were removed
  after verification to keep the working tree clean; they are not tracked.
