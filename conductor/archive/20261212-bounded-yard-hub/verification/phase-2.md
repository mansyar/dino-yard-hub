# Phase 2 Verification — Doors, signs, and locked-door interaction

- Track: 20261212-bounded-yard-hub — Bounded yard hub: stick + one-button T. rex, station doors/word signs, locked future doors
- Phase: 2 — Doors, signs, and locked-door interaction
- Date: 2026-12-12
- Branch: t3/bounded-yard-hub
- Base commit: 7b0bf028005384e73d1e3c75df4e4be7d068a9ab
- Head commits: f2cb20d (feat(hub): add five locked station doors with Fredoka word signs), e1c80e6 (test(hub): cover door signs, proximity highlight, wiggle, and no-pressure guarantees)
- Result: verified

## Scope delivered

- P2.T1: Five locked, dimmed doorway props (`PROGRAM`, `TRUCKS`, `SPACE`, `FARM`, `DRIVE`) in a row along the far (−Z) yard edge at z = −8, x = −8…8 step 4, each with a Fredoka Bold `Label3D` word sign (implemented in `scripts/hub_door.gd`, built by `Hub.build_doors()` into the scene's `Doors` node).
- P2.T2: Nearest door within `INTERACT_RANGE` (3.5 m, reachable from the clamped yard) gets a steady emission highlight (constant energy 0.65 while selected, 0 otherwise — never pulsing/strobing). An `interact` press plays a short soft rotation wiggle (0.6 s, driven by a headless-testable `step_wiggle(delta)`) and the door stays locked — including `PROGRAM`, which opens only in RM-4 per spec. No timer/score/fail/quit logic exists in the hub scripts or scene.

## Commands

| Layer | Command | Exit | Summary |
|---|---|---:|---|
| Lint | `gd-tools lint` | 0 | No lint issues found. |
| Format | `gd-tools format --check` | 0 | All 16 file(s) are formatted. |
| Tests/coverage | `gd-tools test --coverage --min 80` | 0 | 65/65 tests passed (20 new Phase 2 tests in `tests/test_hub_doors.gd`); 90.9% lines, 91.1% branches (threshold 80%). |
| Import | `godot --headless --path . --import` | 0 | Import completed. |
| Export | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | `builds/dino-yard-hub.exe` exists after export. |
| Manifest | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | manifest_verify PASS (23 assets checked). |

The full brief verification chain was run exactly as written, synchronously, and exited 0.

## Acceptance criteria

| ID | Criterion | Evidence | Status |
|---|---|---|---|
| AC-5 | Headless hub-build test finds all five doors and sign texts | `tests/test_hub_doors.gd`: `test_hub_builds_five_locked_doors_with_signs` (inspects the instantiated `scenes/hub.tscn`, asserts 5 `HubDoor` nodes, exact sign-word list/order, Fredoka font, far-edge row inside the fence and reachable from the clamp rectangle, idempotent rebuild); `test_bare_hub_node_builds_doors` covers the no-scene-node path. | pass |
| AC-6 | Headless tests: nearest-door selection, wiggle state, doors never open | `test_nearest_door_selection_is_nearest_in_range` (incl. boundary at range, ties keep first, none in range, empty list); `test_highlight_is_steady_not_pulsing` (emission energy constant 0.65 across repeated steps while selected, 0 when dimmed); wiggle tests (`test_wiggle_plays_then_settles`, repeated press extends, settled angle returns to 0); `test_every_door_wiggles_but_never_opens` covers all five doors including `PROGRAM` (`is_open()` always false, `is_locked()` true, panel never moves); `Hub.step_interaction` and `_physics_process` interact-press path via `Input.action_press`. | pass |
| AC-7 | No timer/score/fail/quit logic and no banned words on signs | `test_no_banned_words_on_signs_or_sign_list` asserts sign words are child-safe and the banned-word check catches wrong/fail/game over/hurry/try harder case-insensitively; `test_hub_scripts_and_scene_have_no_pressure_or_quit_logic` greps `scripts/hub.gd`, `scripts/hub_door.gd`, `scripts/hub_trex.gd`, and `scenes/hub.tscn` for `get_tree().quit`, `timer`, `create_timer`, `score`, `game over`, `try harder` (the `BANNED_WORDS` definition line itself is excluded from the copy check). | pass |

## Evidence paths

- `conductor/tracks/20261212-bounded-yard-hub/verification/phase-2.md` (this file)
- `.gd-tools/artifacts/` test run artifacts from the verification chain
- `builds/dino-yard-hub.exe` (Windows export produced by the verification chain)

## Deviations

None. All changes stayed within the brief's Touches (`scenes/hub.tscn`, `scripts/hub.gd`, `scripts/hub_door.gd`, `tests/**`, track verification dir). Godot `--import` sidecars generated under `conductor/archive/20261212-retire-asset-risk/` and the empty untracked dir under `conductor/tracks/20261212-retire-asset-risk/` were left untouched as instructed.

## Notes

- One test fix during verification (attempt 1 of 2): the AC-7 source grep initially false-positived on `hub_door.gd` because that file legitimately contains the banned-word list in its `BANNED_WORDS` constant; the test now excludes that single definition line and still asserts no banned pressure copy anywhere else in the hub sources/scene.
- Wiggle and highlight logic are pure/static, step-driven helpers (`HubDoor.step_wiggle`, `nearest_door_index`, `emission_energy_for_highlighted`) plus thin `_physics_process` glue in `Hub`, keeping the ≥80% coverage gate satisfied on new code (90.9% lines / 91.1% branches overall).
- Phase 1 behavior is preserved: all pre-existing suites still pass in the same 65-test run.

## Primary verification

- Verified independently by the primary agent on the squashed checkpoint
  `58e9966` (phase guard `ok: true`, no state or secret violations;
  `scripts/hub_door.gd.uid` is the only outside-Touches file, accepted as the
  Godot-generated companion of an in-Touches script).
- Command: the exact Phase 2 verification chain from `plan.md` — exit `0`.
  Summary: lint clean (16 files formatted), 65/65 tests passed, coverage
  90.9% lines / 91.1% branches (gate 80%), headless import clean, Windows
  export produced `builds/dino-yard-hub.exe`, `manifest_verify: PASS (23 assets checked)`.
- AC-6/AC-7 spot-check by the primary: `HubDoor.is_open()` is structurally
  always `false` (PROGRAM included); highlight is a constant emission energy
  (`emission_energy_for_highlighted`), never pulsing; a source grep of the hub
  scripts finds no `quit`/`timer`/`score` APIs and no banned pressure copy
  outside the `BANNED_WORDS` definition itself.
- Generated untracked `.png.import` sidecars under the archived RM-2
  verification directory were removed after verification to keep the tree
  clean; they are not tracked.
