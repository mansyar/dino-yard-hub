# Phase R7 — Review Fixes verification

- **Track:** `20261214-nest-persistence`
- **Phase:** R7 (review fixes F1, F2, F3)
- **Branch:** `t3/implement-nest-persistence-track`
- **Code commit:** `9ca464a` — `fix(persistence): resolve review findings F1-F3 for nest persistence` (one combined commit; the F1/F3 changes share `scripts/save_service.gd` and the new F1+F2 test file, so per-finding commits would have split coupled hunks)
- **This file:** uncommitted evidence record, per the phase brief.

## Findings → fixes → tests

### F1 (Medium) — union attach resurrects unlocks after an in-process reset

- **Fix:** `scripts/save_service.gd` tracks whether the held state is backed
  by a valid on-disk profile (`_loaded_from_disk`, cleared in `_set_fresh()`,
  set by a successful `load_profile()` parse and by a successful
  `save_profile()`; exposed as `is_durable_profile()`).
  `scripts/program_cards.gd` `attach_save_service()` captures that flag
  before its loop: when durable, the session statics are superseded exactly
  from the service (saved lessons only — FR-9); when fresh/missing/
  unwritable, the previous union-persist behaviour is kept, so a failed
  save keeps the session unlock (NFR-1). Capturing the flag before the loop
  matters because a union `unlock_lesson()` save flips the flag mid-loop.
- **Test:** `test_reset_then_rebuild_does_not_resurrect_unlocked_lesson`
  (`tests/test_persistence_review_fix.gd`): unlock lesson 2 through a
  station celebration on a temp profile, `reset_profile()` on its
  `cards_state.save_service`, rebuild the station on the same path, assert
  `is_unlocked(2) == false`, lesson 1 still unlocked, and a fresh
  `SaveService` on the path reports `unlocked_lessons() == [1]`.
- **Fails pre-fix why:** the old attach always unioned — after
  `reset_profile()` the process statics still held lesson 2, so the rebuilt
  station's attach re-persisted it (`is_unlocked(2)` true, disk `[1, 2]`).

### F2 (Medium) — hatch conflates save failure with nest full

- **Fix:** `scripts/baby_dino.gd` `hatch_following` now gates only on the
  real blockers — mapped species non-empty
  (`service.species_for_lesson(active_lesson_number())`) and
  `service.baby_count() < SaveService.MAX_BABIES` — then calls
  `add_baby_for_lesson()` ignoring its save boolean (SaveService already
  `push_warning`s on write failure) and spawns the follower + hop as before.
- **Test:** `test_celebration_on_unwritable_profile_still_hatches_following_baby`
  (`tests/test_persistence_review_fix.gd`): station celebration driven on an
  unwritable profile path still records one in-memory baby
  (`save_service.baby_count() == 1`), spawns exactly one station baby, and
  that baby `is_following()` and `is_hopping()`.
- **Fails pre-fix why:** the old gate returned `null` on any `false` from
  `add_baby_for_lesson()`; on an unwritable path `add_baby()` appends in
  memory then returns the failed save result, so the celebration spawned
  zero babies (`station_baby_count == 0`).

### F3 (Low) — non-integral floats truncated instead of rejected

- **Fix:** `scripts/save_service.gd` `_is_json_int()` accepts `int`, or a
  `float` that is finite, equal to its `floorf`, and within the exact-integer
  bound 2^53−1 (`9007199254740991.0`). Integral floats (`3.0`, `-1.0`) stay
  accepted; `1.9`, `2.7`, `1.5` are rejected instead of being truncated by
  downstream `int()` casts.
- **Tests:** `test_non_integral_floats_are_dropped_on_load` and
  `test_non_integral_schema_version_loads_fresh`
  (`tests/test_save_service.gd`): babies with `nest_spot` 2.7 dropped while
  3.0 is kept at spot 3; unlocked lessons `[1.5, 2.5, 3.0]` sanitise to
  `[1, 3]` (lesson 1 restored, no crash); `schema_version` 1.9 loads fresh.
- **Fails pre-fix why:** the old `_is_json_int` accepted any float, so 2.7
  became spot 2, 1.5/2.5 became lessons 1/2, and schema 1.9 loaded as v1
  with its babies/lessons intact — all opposite to the new assertions.

## Pre-fix failure evidence

With only the three script files stashed (`git stash push -- scripts/save_service.gd
scripts/program_cards.gd scripts/baby_dino.gd`, tests kept) and
`gd-tools test` re-run on the pre-fix code: **4 failed, 173 passed** — exactly
the four new tests above fail and no pre-existing test breaks. The stash was
then popped and the working tree restored before the chain below.

## Verification chain

Exact chain from the phase brief:

```
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 &&
godot --headless --path . --import &&
godot --headless --path . -s tools/manifest_verify.gd &&
godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe &&
pwsh -NoProfile -Command "Test-Path builds/dino-yard-hub.exe"
```

Result: **exit 0**, all steps green.

| Step | Result |
| --- | --- |
| `gd-tools lint` | `[OK] No lint issues found.` |
| `gd-tools format --check` | `[OK] All 38 file(s) are formatted.` |
| `gd-tools test --coverage --min 80` | **177/177 passed**, 0 failed/skipped; coverage **82.0% lines / 84.2% branches** (threshold 80%) |
| `godot --headless --path . --import` | pass (Godot 4.7.2.stable.mono) |
| `godot --headless --path . -s tools/manifest_verify.gd` | `manifest_verify: PASS (26 assets checked)` |
| Export `Windows Desktop` | pass |
| `Test-Path builds/dino-yard-hub.exe` | `True` |

### Build artifact

- exe: `builds/dino-yard-hub.exe` (absolute:
  `C:\Users\Ansyar\.t3\worktrees\dino-yard-hub\t3-0e8b37ae-c1d30c63ba9d0534\builds\dino-yard-hub.exe`)
- size: 109,177,856 B
- mtime: 2026-12-15 01:35:22 (local)
- sha256 (exe): `D1810139EF8DDBF20AC422FB74F2757386806566789A161304F048B0DDA87F4D`
  (the exe is the deterministic engine template; the game data lives in the
  sibling `builds/dino-yard-hub.pck`, 13,947,592 B, sha256
  `92F78B929E8106B0144E8CDC5EEC4C19E9FD6474CD24D8862EA6C82B2C55D8F5`)

## Deviations / notes

- `SaveService` also marks the profile durable on a *successful*
  `save_profile()`, not only on `load_profile()` parse. Reason:
  `reset_profile()` persists the fresh state through `save_profile()`, so a
  same-instance re-attach after a reset supersedes too; `attach_save_service`
  captures the flag before its loop, so the fresh-profile union path is
  unaffected (verified by the existing
  `test_unwritable_save_service_keeps_in_session_unlock` and
  `test_unlocks_persist_across_simulated_restart_via_save_service`, both green).
- `tests/test_persistence_review_fix.gd.uid` is the Godot-generated companion
  UID for the new test file, committed alongside it like every other test.
- Godot's import/test runs regenerate `*.png.import` sidecars under
  `conductor/` and `conductor/tracks/20261212-retire-asset-risk/verification/probe-assets.json`;
  these untracked byproducts were cleaned (`git clean -f -- conductor`) and
  are not part of the commit. `scripts/program_station.gd` and
  `tests/test_program_station.gd` were not touched.
- No existing assertion was weakened or deleted; the suite grew 173 → 177.

## Primary verification (20261215)

Independently re-run by the primary on the final tree (`50ec260` squash
checkpoint, code identical to `9ca464a`), exact brief chain, one pass:

| Step | Result |
| --- | --- |
| `gd-tools lint` | `[OK] No lint issues found.` |
| `gd-tools format --check` | `[OK] All 38 file(s) are formatted.` |
| `gd-tools test --coverage --min 80` | **177/177 passed**; **82.0% lines / 84.2% branches** |
| `godot --headless --path . --import` | pass |
| `godot --headless --path . -s tools/manifest_verify.gd` | `PASS (26 assets checked)` |
| Export `Windows Desktop` | pass |
| `Test-Path builds/dino-yard-hub.exe` | `True` |

Artifacts re-exported by the primary: exe 109,177,856 B, mtime
2026-12-15 01:35:22, sha256 `D1810139…`; pck 13,947,592 B, sha256
`92F78B92…` — identical to the delegate's build, so the shipped bytes are
what was verified. Guard (`phase_guard.py --phase R7 --phase-base c94c7aa
--reported-commits 9ca464a`): `ok: true`, `can_squash: true`, no state/secret
violations; the only outside-Touches files are the brief-authorized new test
file (+`.uid`). Generated `*.png.import` sidecars removed, never committed.
Squashed to checkpoint `50ec260`.

