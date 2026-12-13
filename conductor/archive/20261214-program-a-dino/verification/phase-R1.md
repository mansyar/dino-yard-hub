# Phase R1 — Review Fixes F1–F4

Branch: `feat/20261214-program-a-dino`. Review head: `3699e33`. Fixes exactly the
four BLOCK findings from the track review; no other behavior changed.

## F1 (High) — Phantom first-frame edge on entry

- Wrong: `ProgramStation._held_actions` started empty and `_poll_edge` defaulted
  held-before to false, so a stick/button still held from the PROGRAM door press
  registered as a fresh press on the first station `_process` (focus jump or
  card-0 cycle before the child acts).
- Fix (`scripts/program_station.gd`): at the end of `build_station()`,
  `_prime_held_actions()` copies the current `Input.is_action_pressed` state of
  all five polled actions into `_held_actions` without acting on it, so a held
  action must be released and re-pressed to count as an edge.
- Test: scenario folded into
  `test_movement_actions_drive_focus_and_interact_cycles`
  (`tests/test_program_station.gd`): press `move_right` before build, assert the
  first poll does not move focus, then release (poll) and re-press (poll) and
  assert focus moves.

## F2 (High) — Lesson unlocks reset on hub→station re-entry

- Wrong: `ProgramCards._unlocked` was per-instance, so re-entering the station
  in the same app session reset progress to lesson 1 only, against spec.md
  (unlocks persist within the session; only cross-session save is out of scope).
- Fix (`scripts/program_cards.gd`): unlock storage is now process-lifetime
  `static var _session_unlocked`, shared by every instance; `setup_lesson`
  deliberately does not reset it. Added static test hook
  `reset_session_unlocks_for_tests()`.
- Tests: new `tests/test_program_cards.gd` covers reset hook, persistence across
  instances and across `setup_lesson`, and sign state on a fresh instance; the
  station test helper resets fresh state via the hook so existing
  fresh-unlock-state assumptions stay deterministic; station-level re-entry
  assertions folded into
  `test_egg_run_unlocks_next_lesson_sign_and_resets_the_rex`.

## F3 (Medium) — `set_card` did not refresh board visuals

- Wrong: `ProgramStation.set_card()` changed card state without refreshing the
  board (the cycle path refreshed via `_refresh_card_visual`), so labels,
  colours and motifs could go stale.
- Fix (`scripts/program_station.gd:316` area): `set_card()` now calls
  `_refresh_card_visual(index)` on success (that helper already guards unbuilt
  label arrays).
- Test: assertions folded into
  `test_card_button_cycles_every_card_and_wraps_the_label`: after a station
  `set_card`, the card label text, material albedo and motif match the new card.
- Recaptures: the four run-state PNGs were regenerated with
  `tools/capture_program` (windowed foreground) and viewed:
  `run-mid-walk.png`, `run-jump-log.png`, `run-bonk.png`, `egg-celebration.png`.
  The posed solution cards now display correctly (e.g. WALK / JUMP / WALK /
  TURN RIGHT / WALK in `run-jump-log.png`); generated `.png.import` sidecars were
  removed and none are committed. The tool also regenerated the two planning
  PNGs; those were reverted so only the four required PNGs changed.

## F4 (Medium) — Degraded build never exercised through a run

- Wrong: the null egg/log prop (degraded) path was only tested at build time,
  never through a run/celebration.
- Test: folded into `test_unbuilt_and_degraded_station_behavior`
  (`tests/test_program_station.gd`): build with null egg and log props; run
  lesson 1's solution through `advance_run` past the celebration to editing and
  assert Rex reset and lesson 2 unlocked; also run lesson 2's egg and lesson 3's
  log jump with null props to editing. (The gd-tools file cap is 1000 lines, not
  500; scenarios were folded into existing test methods to respect the
  max-public-methods cap, with only whitespace-level compaction inside
  `build_station`.)

## Checks (full chain, synchronous)

- `gd-tools lint` — pass
- `gd-tools format --check` — pass
- `gd-tools test --coverage --min 80` — pass (123/123 tests; coverage gate met)
- `godot --headless --path . --import` — pass
- `godot --headless --path . -s tools/manifest_verify.gd` — pass
  (`manifest_verify: PASS (23 assets checked)`)

Re-export was not required (no export-path change) and no export evidence is
claimed. No `project.godot` side effects.

## Primary verification (orchestrator, independent re-run)

- Scope: diff c9f41d4..ca5785b matches R1 Touches exactly (5 code/test
  files + phase-R1.md + 4 PNGs); squashed to a58dbd0, tree-identical to
  ca5785b outside verification/.
- Diff spot-check: F2 static `_session_unlocked` + reset hook in
  program_cards.gd (`setup_lesson` no longer conceptually resets unlocks);
  F1 priming loop at end of `build_station()`; F3 `set_card` refreshes on
  success.
- `gd-tools lint` exit 0; `gd-tools format --check` exit 0 (29 files);
  `gd-tools test --coverage --min 80` exit 0 — 123/123 passed, 86.4% lines /
  86.0% branches; headless import OK; manifest_verify PASS (23 assets).
- Recaptured `run-jump-log.png` viewed by primary: posed cards now display
  WALK / JUMP (highlighted) / WALK / TURN RIGHT / WALK with the rex mid-jump
  over the log and the full card row + signs in frame.
