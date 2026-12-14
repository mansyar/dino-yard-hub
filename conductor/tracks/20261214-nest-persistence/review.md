# Review — track `20261214-nest-persistence`

- **Track:** `20261214-nest-persistence` (feature)
- **Branch:** `t3/implement-nest-persistence-track`
- **Range:** `306a8bd49bd3b2d05f0499980cd87a9b53d385a3..cb1af11` (`-- . ':!conductor'`; phase-wise, large)
- **Date:** 2026-12-15
- **Round:** 1
- **Verdict:** **PASS WITH FINDINGS** (no Critical/High; three Medium/Low findings, strict mode fixes all before PR)

## Summary

Large track (34 files, +3235/−16 excluding `conductor/`), reviewed phase-wise
A (save/unlocks/assets), B (hatch/nest/hub), C (R1–R6 levers) plus a
cross-phase pass. The SaveService profile contract, one-species-per-lesson
manifest mapping, cap-12 celebration-only path, settle/follow stepping and the
R1–R6 levers are implemented as specified and guarded by non-tautological
tests (absolute cadence bands, foot-bone travel thresholds, hysteresis
dead-bands, transition counts that fail against pre-fix behaviour). Every
recorded deviation was verified against the diff rather than accepted on
claim. The AC-8 dad+son hard gate is evidenced verbatim in
`verification/phase-3.md` with no waiver.

No Critical or High findings. Three findings remain (F1/F2 Medium contract
warts around reset/save-failure semantics; F3 Low float truncation); since
`review.strict: true`, Phase R7 fixes all three before the PR.

Reviewer: read-only subagent (`role: review`, same provider/model as the
primary via `agents.reviewer: inherit`), 2026-12-15.

## Verification

| Layer | Command | Result | Evidence |
| --- | --- | --- | --- |
| Lint | `gd-tools lint` | pass | `verification/integrated.md` |
| Format | `gd-tools format --check` | pass (37 files) | `verification/integrated.md` |
| Tests + coverage | `gd-tools test --coverage --min 80` | pass — 173/173, 81.9% lines / 84.1% branches | `verification/integrated.md` |
| Import | `godot --headless --path . --import` | pass | `verification/integrated.md` |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | PASS — 26 assets | `verification/integrated.md` |
| Build | export `Windows Desktop` + exe assert | pass — 109,177,856 B, sha256 `D1810139…` | `verification/integrated.md` |

Checks were reused from `integrated.md` (commit `b898b1c`, code checkpoint
`66efb1a`): `git diff --name-only b898b1c..HEAD -- . ':!conductor'` is empty,
so no application/test code changed after the integrated run.

## Requirements coverage

| Req | Status | Evidence (implementation → verification) |
| --- | --- | --- |
| FR-1 | covered (F2/F3 warts) | `scripts/save_service.gd` → `tests/test_save_service.gd` (missing/corrupt/truncated/newer/non-object → fresh; round-trip species+spots; save-on-change) |
| FR-2 | covered | `BabyDino.hatch_following` + LESSON_SPECIES → `tests/test_nest_persistence.gd` (hatch at egg, replay hatches again, follows rex); dad check #1/#2 |
| FR-3 | covered | `Hub.load_saved_babies` → `tests/test_nest_persistence.gd::test_rebuild_restores_saved_babies_at_their_spots`, `tests/test_hub_nest.gd` |
| FR-4 | covered | settle wander/dwell + hop → `tests/test_baby_dino.gd`, `tests/test_hub_nest.gd`; dad check #4 "Yes, it hops" |
| FR-5 | covered | cap-12 → `tests/test_save_service.gd`, `tests/test_nest_persistence.gd::test_full_nest_blocks_station_hatch` (celebration runs, no baby) |
| FR-6 | covered | `assets/polyfork/baby-dinosaurs/manifest.json` (3 measured species) → `tests/test_asset_probe.gd`, manifest gate |
| FR-7 | covered | `scripts/baby_dino.gd` (~1.35 m) + Blender Walk clips → `tests/test_baby_dino.gd` (foot travel, cadence band, duty cycle) |
| FR-8 | **partial — F1** | `SaveService.reset_profile` → `tests/test_save_service.gd` (data layer); in-process reset undone by union re-attach |
| FR-9 | **partial — F1** | `ProgramCards` adopt/restart → `tests/test_program_cards.gd`; supersede-on-successful-load fails after in-process reset |
| NFR-1 | covered (F2 wart) | save-service missing/corrupt/unwritable never crashes; hatch-under-save-failure tracked as F2 |
| NFR-2 | covered | temp `user://` profiles in all new tests; pre-existing hub/station test edits are isolation-only, zero assertion changes |
| NFR-3 | covered | writes only in `add_baby`/`unlock_lesson`/`reset_profile`; `MAX_BABIES` caps loops |
| NFR-4 | covered | `integrated.md` (173/173, 81.9%/84.1%); CI runs the same gates |
| NFR-5 | covered | manifest gate PASS 26 assets; CC BY 4.0 credits; no secrets in the non-conductor diff |
| AC-1 | covered | save round-trip + hatch survives restart |
| AC-2 | covered | `test_hatch_survives_restart_at_egg`; dad `"yes"` |
| AC-3 | covered | rebuild restores 12 babies at unique settled spots |
| AC-4 | covered | settle/hop tests; `test_hub_nest`; dad `"Yes, it hops"` |
| AC-5 | covered | `test_full_nest_blocks_station_hatch` |
| AC-6 | covered | phase-3 verdict sheet, 9 sessions, dad quotes |
| AC-7 | covered | child verbatim `"The baby is walking"` |
| AC-8 | covered | station (R5 build) + hub settle (R6 build) pass, no waiver; R1–R6 each machine-verified before re-test |
| AC-9 | covered (F1 integration gap) | `test_reset_profile_persists_fresh_state` |
| AC-10 | covered | `tests/test_program_cards.gd` restart simulation; per-entry fresh service |

## Findings

### F1 — Medium — union attach resurrects unlocks after an in-process reset

- **File:** `scripts/program_cards.gd:45-49`
- **What:** `attach_save_service()` unions statics into the profile
  (`elif _session_unlocked[number]: save_service.unlock_lesson(number)`).
- **Why:** After `SaveService.reset_profile()` (or deleting the save file
  mid-session) the next station build attaches a fresh service holding only
  lesson 1, but the process-lifetime statics still hold 2/3, so attach
  re-persists them. Reset therefore never clears unlocks in-process,
  contradicting FR-9's supersede-on-successful-load and weakening FR-8 for the
  future RM-8 panel. Works today only because the interim reset deletes the
  file before launch.
- **Fix:** Track in `SaveService` whether the profile was genuinely loaded from
  a valid on-disk file; when true, `attach_save_service()` supersedes the
  statics exactly (saved lessons only). Keep union-persist for
  fresh/missing/unwritable profiles. Add the reset-then-reattach station test.
- **Requirement:** FR-8, FR-9
- **Test gap:** no reset-then-reattach case through `ProgramCards`.

### F2 — Medium — hatch conflates save failure with nest full

- **File:** `scripts/baby_dino.gd:401` (`hatch_following`)
- **What:** any `false` from `add_baby_for_lesson()` is treated as "nest full"
  and spawns nothing, but `add_baby()` appends in-memory before saving and
  returns the save result (`scripts/save_service.gd:144-145`).
- **Why:** On a disk-write failure the celebration plays with no baby in the
  station this session, while the baby is already counted in-memory and will
  be persisted by the next successful save — a ghost nest baby next launch
  that never visibly hatched. Inconsistent with the unlock path, where the
  session unlock stands despite a failed save.
- **Fix:** Gate the hatch on real blockers only (mapped species non-empty and
  `baby_count() < MAX_BABIES`), call `add_baby_for_lesson()` ignoring its save
  boolean (the service logs failures), and spawn regardless. Add a station
  test with an unwritable profile asserting one following baby is recorded
  in-memory and spawned.
- **Requirement:** FR-1 (disk-write-failure edge), NFR-1
- **Test gap:** no hatch-under-unwritable-save test.

### F3 — Low — non-integral floats truncated instead of rejected

- **File:** `scripts/save_service.gd:203` (`_is_json_int`)
- **What:** accepts any float; `int()` truncation silently reinterprets values
  (`schema_version` 1.9 → v1, `nest_spot` 2.7 → 2, lesson 2.5 → 2).
- **Why:** A corrupt/newer-schema profile should fall back to fresh rather than
  silently reinterpret; a float-tagged future version would load as v1 and be
  overwritten by the next save.
- **Fix:** Integral-only check (`int` or a float equal to its integer cast),
  keeping integral floats like `3.0` accepted; add a sanitize negative case.
- **Requirement:** FR-1
- **Test gap:** no non-integral negative case.

## Plan compliance

- Every phase has `Result`; every verified phase has `Checkpoint` and
  `Evidence` (`verification/phase-1.md`, `phase-2.md`, `phase-3.md`,
  `phase-R1.md` .. `phase-R6.md`).
- Every `[x]` task is implemented; none silently dropped.
- Diff stays within the union of phase Touches except the recorded deviations,
  each verified in the diff: `tools/manifest_verify.gd` MANIFEST_PATHS and
  `tests/test_asset_probe.gd` (+3) required for the new kit;
  `tests/test_nest_persistence.gd` and `tests/test_program_station_r5.gd` are
  the spec-mandated restart/R5 regression suites; `tests/test_hub_nest.gd`
  falls under the planned `tests/test_hub*.gd` glob; `tools/walk_demo.gd` is a
  documented diagnostic using temp profiles only; pre-existing hub/station test
  edits are temp-profile isolation with zero assertion changes; `.glb`,
  `.import`, `.uid` are companions of planned manifested assets. No
  scene/project/preset changes.
- No opportunistic refactors.

## Out of scope

Parent-panel UI (RM-8), sunset (RM-7), audio hooks (RM-9), naming/accounts/
cloud/multi-profile, baby growth/eviction, station camera reframing (deferred
to a future playtest decision).

## Debt

- F1/F2/F3 are in scope and fixed in Phase R7 (strict mode: no deferrals).
- No accepted deferred findings; no issues filed.

## History

| Round | Verdict | Critical | High | Medium | Low | Fixed |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | PASS WITH FINDINGS | 0 | 0 | 2 | 1 | F1 F2 F3 → Phase R7 |

## Doc sync

`updated` — `tech-stack.md` Persistence note (commit `cb1af11`); `product.md`
"Delivered" bullet intentionally not added (product-doc changes require
explicit user approval; offered at handoff).
