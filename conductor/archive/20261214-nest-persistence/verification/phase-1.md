# Phase 1 Verification — Nest Persistence

- Track: `20261214-nest-persistence`
- Phase: 1 (P1.T1–P1.T3)
- Date: 2026-12-14
- Branch: `t3/implement-nest-persistence-track`
- Base: `f622b04` (chore(conductor): mark 20261214-nest-persistence in_progress)
- Head: `e7e8a17` (feat(program): persist lesson unlocks via SaveService)
- Result: **PASS** — full verification chain green; all Phase 1 acceptance
  criteria below verified headlessly.

Commits in this phase (one per task):

| Task | Commit |
| --- | --- |
| P1.T1 SaveService | `487061b` feat(save): add SaveService with corruption-safe profile IO |
| P1.T2 baby species manifests | `8aac96c` feat(assets): manifest three baby dino species |
| P1.T3 persisted unlocks | `e7e8a17` feat(program): persist lesson unlocks via SaveService |

## Commands

The brief's verification chain, run once at head `e7e8a17` (no retries needed):

| Layer | Command | Exit | Summary |
| --- | --- | --- | --- |
| Lint | `gd-tools lint` | 0 | No lint issues found |
| Format | `gd-tools format --check` | 0 | All 31 file(s) are formatted |
| Tests + coverage | `gd-tools test --coverage --min 80` | 0 | 143 passed / 0 failed / 0 skipped; coverage 86.7% lines, 86.8% branches (gate 80%) |
| Import | `godot --headless --path . --import` | 0 | Godot 4.7.2.stable.mono import completed; chain proceeded to next step |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | PASS (26 assets checked): tyrannosaurus-rex 1, prehistoric-valley 22, baby-dinosaurs 3 |

## Acceptance criteria

| AC | Criterion | Evidence | Verdict |
| --- | --- | --- | --- |
| AC-1 | Fresh boot with no save file starts a fresh profile; hub and station play normally | `test_save_service.gd::test_missing_file_loads_fresh_profile` (empty babies, lesson 1 unlocked); full 143-test suite green including hub/station tests | PASS |
| AC-6 | Manifest gate passes including the three baby species entries with measured values | `godot --headless --path . -s tools/manifest_verify.gd` → `OK .../baby-dinosaurs/manifest.json (3 assets)`, PASS 26 assets; measured values in species table below | PASS |
| AC-7 | A deliberately corrupted save file boots to a fresh profile with no crash | `test_corrupt_json_loads_fresh_without_crashing`, `test_truncated_json_loads_fresh_without_crashing`, `test_newer_schema_version_loads_fresh`, `test_non_object_json_loads_fresh`, `test_malformed_entries_are_sanitized_on_load` | PASS |
| AC-9 | Reset restores a fresh profile in headless tests (babies and unlocks cleared) | `test_reset_returns_to_fresh_profile` (clears babies and lesson 3 unlock, reload confirms `[1]`) | PASS |
| AC-10 | Lesson unlocks earned in one launch are still unlocked after a simulated restart | `test_program_cards.gd::test_unlocks_persist_across_simulated_restart_via_save_service` (new SaveService + new ProgramCards on same temp path after fresh statics) and `test_attach_adopts_previously_saved_unlocks` | PASS |

Additional NFR coverage in `tests/test_save_service.gd` (17 tests): round-trip
through a new instance on the same path, written file carries
`schema_version: 1`, sequential nest-spot assignment without overlap,
explicit-spot/taken-spot rejection, 12-baby cap rejection, empty-species
rejection, unwritable path reports failure without crashing (NFR-3), and
every test uses its own temporary `user://` path cleaned up afterwards so
the real player profile is never touched (NFR-2).

## Species probe notes (P1.T2)

Catalogue probed via Polyfork search/get_asset; six rigged candidates were
downloaded and inspected (all carry Idle/Walk/Run clips): triceratops-base,
compsognathus-base, velociraptor-base, stegosaurus-base, ankylosaurus-base,
parasaurolophus-base. Chosen three are distinct silhouettes, one mapped per
lesson (any mapping satisfies FR-6). Measured size/triangles/bones/clips
below were measured from the fetched GLBs in Godot via the existing
`measure_glb` helper (`tools/manifest_verify.gd`, exercised through
`tests/test_asset_probe.gd::test_probe_all_glbs_writes_probe_json`), not
copied from catalogue sizes. GLBs sit in
`assets/polyfork/baby-dinosaurs/` with one `manifest.json` whose entries
carry the lesson mapping (`lesson` field), `source_url`
`https://polyfork.dev/cdn/<asset_id>.glb`, credit line, and licence
`CC BY 4.0`. `POLYFORK_API_KEY` was absent from the environment; the
individual GLBs are key-free from the CDN, so no key was needed or used.

| Lesson | asset_id | Title | Measured size (m) | Triangles | Bones | Clips |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `triceratops-base` | Triceratops | 2.004 × 3.647 × 6.26 | 2700 | 24 | Idle 6.000s, Walk 1.400s, Run 0.720s (loop_mode 0) |
| 2 | `compsognathus-base` | Compsognathus | 0.228 × 0.7 × 0.998 | 3226 | 23 | Idle 6.000s, Walk 0.800s, Run 0.500s (loop_mode 0) |
| 3 | `stegosaurus-base` | Stegosaurus | 1.853 × 3.82 × 6.491 | 2858 | 24 | Idle 9.000s, Walk 2.400s, Run 1.000s (loop_mode 0) |

All three are rigged (skeleton + AnimationPlayer) with Idle/Walk/Run clips,
following the T. rex manifest pattern; full bone lists are recorded in each
entry's `rig_notes`. `SaveService.LESSON_SPECIES` stores these asset_ids as
the baby `species`, so saved babies round-trip through the manifest without
a translation table. Adult catalogue sizes are as-manifested; baby scale is
a Phase 2 spawn decision (FR-7).

## Deviations

- `tools/manifest_verify.gd`: added
  `res://assets/polyfork/baby-dinosaurs/manifest.json` to `MANIFEST_PATHS`
  (brief-allowed recorded deviation) so the gate covers the new kit.
- `tests/test_asset_probe.gd`: counts-only update (brief-allowed recorded
  deviation) — added `baby-dinosaurs` to `KIT_DIRS`/`EXPECTED_COUNTS` (3)
  and an expected count of 3 for that manifest in
  `test_manifests_verify_clean`, which the 3-asset manifest otherwise breaks.
- Test-run generated files were cleaned up, not committed: the asset probe
  test rewrites an untracked `probe-assets.json` under the archived
  20261212 track folder, and Godot import/test runs generate untracked
  `*.png.import` sidecars under `conductor/archive/**/verification/`.
  Both were removed after verification so the committed diff stays within
  the brief's allowed files. No measured values were invented and no
  fallback species were needed.

## Notes

- Interim parent reset (FR-8): the service-level reset exists and is tested
  (`SaveService.reset_profile()`), but there is no parent-facing UI yet.
  Until the Phase 2 parent panel lands, the interim manual reset is to
  delete the save file at `user://dino_yard_profile.json`; the next load
  then starts a fresh profile (lesson 1 unlocked, no babies).
- This evidence file was left uncommitted for the parent agent, per the
  phase brief; the primary commits it with the plan state commit.

## Primary verification

Independent re-run by the primary at squashed checkpoint `1e7f756`
(same tree as the subagent's `e7e8a17`):

| Layer | Command | Exit | Summary |
| --- | --- | --- | --- |
| Lint | `gd-tools lint` | 0 | No lint issues found |
| Format | `gd-tools format --check` | 0 | All 31 file(s) are formatted |
| Tests + coverage | `gd-tools test --coverage --min 80` | 0 | 143 passed / 0 failed; coverage 86.7% lines, 86.8% branches (gate 80%) |
| Import | `godot --headless --path . --import` | 0 | OK (Godot 4.7.2.stable.mono) |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | PASS (26 assets checked) |

Guard (`phase_guard.py`, phase base `f622b04`): commits match the
subagent report, `can_squash: true`, no state-file or secret
violations. Outside-Touches files are the GLB/`.import`/`.uid`
companions of in-Touches files plus the two brief-allowed deviations
(`tools/manifest_verify.gd` MANIFEST_PATHS, `tests/test_asset_probe.gd`
counts) — accepted. Test-run generated artifacts (probe-assets.json,
`*.png.import` sidecars) were removed before the state commit.
