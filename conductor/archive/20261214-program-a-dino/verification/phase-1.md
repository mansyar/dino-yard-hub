# Phase 1 Verification — Route executor + lesson data

- Track: 20261214-program-a-dino — Program-a-Dino core loop: step cards/slots, GO run (glow + follow camera), turns/jump, silly-bump debug, handmade lessons
- Phase: 1 — Route executor + lesson data
- Date: 2026-12-14
- Branch: feat/20261214-program-a-dino
- Base commit: 9d8468cd6d34ab54ad4be3491e20fb9307505430
- Head commit (code verified): d39f4490fe3fcd9ae0b6ec61138ad691731eb7dc (this evidence file is committed on top of it)
- Result: **verified** — all acceptance criteria pass headlessly; the exact
  verification command's non-headless export step did **not** pass
  synchronously on the first attempt (recorded precisely below); its retry
  and the brief-sanctioned headless variant both produced the Windows export.

## What landed

- `scripts/program_executor.gd` (`ProgramExecutor`, RefCounted, pure static
  logic): `Card` (WALK/TURN LEFT/TURN RIGHT/JUMP), `Heading` (N/E/S/W),
  `Outcome` (EGG/BONK/OUT_OF_CARDS); `execute_step` (one card from a tile +
  heading) and `run_route` (sequence with stop-on-egg / stop-on-bonk,
  reporting outcome, `stop_index`, final tile/heading, and per-step records
  for Phase 2 replay); card cycle helpers (`next_card`, `card_name`) for the
  one-button cycle.
- `scripts/program_lessons.gd` (`ProgramLessons`, RefCounted): the three
  handmade lessons as plain Dictionaries Phase 2 can consume directly —
  `number`, `slot_count` (3/4/5), `start_tile`, `start_heading`,
  `path_tiles`, `egg_tile`, `log_tiles`, `solution` (test fixture only) —
  plus `default_cards` (all WALK, FR-3).
- `tests/test_program_executor.gd`, `tests/test_program_lessons.gd` (25 new
  tests), and the Godot `.uid` sidecars for the four new files (repo
  convention: existing scripts/tests track their `.uid`).

## Encoding decisions (recorded per brief)

- Grid: tile = `Vector2i(x, y)`, x grows east (+X), y grows south (+Z,
  toward the fixed camera). NORTH = (0,-1) = world −Z (away from camera,
  hub stick "up"), EAST = (1,0), SOUTH = (0,1), WEST = (−1,0). Headings run
  clockwise N→E→S→W from above, so TURN RIGHT = +1, TURN LEFT = −1 (mod 4).
  Phase 2 hint (also in the code header): place a tile at
  `Vector3(tile.x, 0, tile.y) * tile_size` and face the rex (model faces +Z
  locally) with `HubTrex.yaw_for_heading` on the step vector.
- Log (lesson 3): the log tile is an obstacle tile on the route that is
  **never landed on** and is excluded from `path_tiles` (listed separately in
  `log_tiles`). WALK into it bonks. JUMP while facing it clears it and lands
  on the tile **beyond** it (two tiles from take-off). JUMP with no log ahead
  hops exactly one tile (like a walk). Landing on a log tile (only possible
  past a double log) or off-path bonks. A bonk leaves the dino on its current
  tile (the bad tile is never entered) so Phase 2 can play a bump toward it
  and back. Turning in place never bonks. Unknown card values bonk; unknown
  headings face NORTH.
- Run stops the moment the egg tile is entered; remaining cards never
  execute. `stop_index` is the egg/bonk card index, or `cards.size()` when
  the cards simply ran out (`OUT_OF_CARDS`). No fail/score/timer state.

## Exact solvability solutions (all use every slot)

| Lesson | Slots | Solution cards | Route | Egg |
|---|---|---|---|---|
| 1 | 3 | WALK, WALK, WALK | (0,0) → (0,-1) → (0,-2) → (0,-3) | (0,-3) |
| 2 | 4 | WALK, WALK, TURN RIGHT, WALK | (0,0) → (0,-1) → (0,-2), turn east → (1,-2) | (1,-2) |
| 3 | 5 | WALK, JUMP, WALK, TURN RIGHT, WALK | (0,0) → (0,-1), jump log (0,-2) land (0,-3) → (0,-4), turn east → (1,-4) | (1,-4) |

## Bonk cases tested

- All-WALK in lesson 2: bonks at step index 2 (third WALK leaves the path
  heading north from (0,-2)); final tile (0,-2).
- All-WALK in lesson 3: bonks at step index 1 (WALK into the log tile
  (0,-2)); final tile (0,-1).
- WALK off-path bonks and the dino stays on its current tile.
- JUMP over a log onto a second log tile bonks (double-log fixture).
- Unknown card value bonks.
- TURN LEFT/RIGHT in place never bonks, including facing off-path.
- Stop-on-egg: cards after the egg step never execute (step records end at
  the egg card; `stop_index` = egg card index).
- OUT_OF_CARDS: a route that ends without egg/bonk reports
  `stop_index == cards.size()` (empty route included).
- Bare JUMP (no obstacle) hops exactly one tile; all-JUMP also solves
  lesson 1.

## Commands

Exact brief command (attempt 1, run synchronously at head
`d39f4490fe3fcd9ae0b6ec61138ad691731eb7dc`):

`gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --export-release "Windows Desktop" builds/dino-yard-hub.exe && Test-Path builds/dino-yard-hub.exe`

| Layer | Command | Exit | Summary |
|---|---|---|---|
| Lint | `gd-tools lint` | 0 | `[OK] No lint issues found.` |
| Format | `gd-tools format --check` | 0 | `[OK] All 21 file(s) are formatted.` (3 new files were formatted with `gd-tools format` before this run; only the new files changed) |
| Tests + coverage | `gd-tools test --coverage --min 80` | 0 | 99/99 passed (25 new tests); coverage 92.7% lines / 91.5% branches (gate 80%) |
| Import | `godot --headless --path . --import` | 0 | Godot 4.7.2 imported cleanly |
| Exact export (attempt 1) | `godot --export-release "Windows Desktop" builds/dino-yard-hub.exe` then `Test-Path builds/dino-yard-hub.exe` | **fail** | Non-headless Godot spawned detached (PID 18128, still running when the shell returned) and the shell continued immediately: `Test-Path` printed **False**, `builds/` empty at check time. The stray process was killed. **The exact command as written did not pass on attempt 1; this is not claimed as a pass.** |
| Exact export (retry, attempt 2) | `godot --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 (file present) | `Test-Path` True; `dino-yard-hub.exe` 109,268,480 bytes and `.pck` 5,738,312 bytes written — but a Godot process lingered and a 0-byte `.tmp` remained (async GUI export artifact). Process killed and `builds/*` removed before the clean headless run. |
| Headless fallback (brief-sanctioned) | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`, then poll until exe+pck exist and no Godot process remains | 0 | `export-complete=True`; `Test-Path` True; `dino-yard-hub.exe` 109,149,184 bytes, `dino-yard-hub.pck` 5,738,312 bytes (2026-12-14 00:35:31); no Godot process remaining. Note the headless launcher also returns before the export finishes on this box, so the completion poll is part of the honest evidence. |

## Acceptance criteria

| ID | Criterion | Evidence | Status |
|---|---|---|---|
| FR-2 | Lesson data: start tile + heading, egg tile, lesson-3 log, slot counts 3/4/5 | `ProgramLessons.get_lesson(1..3)`; tests assert exact paths/eggs/logs/solutions, slot counts 3/4/5, path includes start+egg and excludes logs, solutions use all slots, defaults all WALK, unknown lesson number falls back to 1 | pass |
| FR-5 | Step semantics WALK / TURN LEFT / TURN RIGHT / JUMP with bump detection | `ProgramExecutor.execute_step`; tests cover all cardinal heading steps, all left/right turns, one-tile walk, in-place turns never bonking, bare one-tile jump, jump-over-log landing beyond, jump onto egg, jump onto second log bonking, off-path walk bonking in place, unknown card bonking | pass |
| FR-6 | Stop-on-egg and bonk stop-reporting (outcome/step index; no fail/score/timer) | `ProgramExecutor.run_route`; tests assert egg stop skips remaining cards, `stop_index` for egg/bonk/out-of-cards, all-WALK lesson 2 bonks at index 2 and lesson 3 at index 1, all three lesson solutions reach the egg with `stop_index == cards.size() - 1` | pass |
| AC-4 | All lessons solvable headlessly with the exact solutions above | `test_all_lesson_solutions_reach_egg` + lesson data tests; 99/99 suite green | pass |
| AC-5 | Wrong routes (e.g. all-WALK in lesson 2) bonk at the expected step | All-WALK lesson 2 bonk index 2 final tile (0,-2); all-WALK lesson 3 bonk index 1 final tile (0,-1) (walk into log) | pass |
| NFR-4 | Deterministic, pure/headless-testable (no rendering dependency) | Both scripts are `RefCounted` with static helpers only; no scene/tree access | pass |

## Evidence paths

- This file: `conductor/tracks/20261214-program-a-dino/verification/phase-1.md`
- `scripts/program_executor.gd`, `scripts/program_lessons.gd`
- `tests/test_program_executor.gd`, `tests/test_program_lessons.gd`
- Export proof: `builds/dino-yard-hub.exe` + `builds/dino-yard-hub.pck`
  (build artifacts, not committed)
- Test run artifacts: `.gd-tools/artifacts/9075cda7f2734fdabdca75c4ecc68ccf/artifacts.json`
  (coverage run at head; not committed)

## Commits

- `00e2a55` feat(program-a-dino): add pure route executor with walk/turn/jump/bonk semantics (P1.T2)
- `ccbe2f1` feat(program-a-dino): add three handmade lesson grids with log jump (P1.T1)
- `985979c` test(program-a-dino): verify lesson solvability and bonk step indices (P1.T3)
- `d39f449` chore(program-a-dino): add Godot uid sidecars for new program-a-dino files
- This evidence file committed separately on top of `d39f449`.

## Deviations

- Export step: the exact brief command's non-headless export failed
  synchronously on attempt 1 (`Test-Path` False; detached GUI process) and
  was messy on retry (lingering process + 0-byte `.tmp`, cleaned up). The
  brief-sanctioned headless variant with a completion poll passed cleanly.
  The exact command is **not** claimed to have passed as written. All other
  layers (lint, format, coverage tests, import) passed within the exact
  chain run.
- `project.godot` shows as modified in the working copy after the
  import/export runs (Godot rewrote key order and dropped the `C#` feature
  string, adding `[dotnet] project/assembly_name`). This is a tool-run side
  effect, not a phase change: it was left uncommitted for the primary to
  judge (the export succeeded with it in place).
- Test/import runs generated untracked artifacts unrelated to this phase
  (archived-track `.png.import` sidecars and
  `conductor/tracks/20261212-retire-asset-risk/verification/probe-assets.json`
  from the asset-probe test). Left untouched and uncommitted.
- No files outside the brief's Touches list were intentionally changed; the
  four new files' `.gd.uid` sidecars follow the repo's tracked-`.uid`
  convention for scripts/tests.

## Primary verification (orchestrator, independent re-run)

Re-run by the primary agent at head `c0b2240` (before squash), then again
confirmed identical after squash to `cc0f819`:

- `gd-tools lint` — exit 0, no issues.
- `gd-tools format --check` — exit 0, 21 files formatted.
- `gd-tools test --coverage --min 80` — exit 0, 99/99 passed,
  92.7% lines / 91.5% branches.
- `godot --headless --path . --import` + headless export with completion
  poll — `dino-yard-hub.exe` (109,149,184 bytes) and `.pck`
  (5,738,312 bytes) produced. The exact non-headless export step remains
  an environment launcher quirk (returns before finishing); not claimed
  as passing as written.
- Scope check: diff from phase base touches only the four Touches files,
  their `.gd.uid` sidecars, and this evidence file. Tool-run side effects
  (`project.godot` rewrite, untracked `.png.import` sidecars) were
  reverted/cleaned by the primary.
- Task commits squashed (`can_squash` default) into one phase commit
  `cc0f819`; tree verified identical to the delegate head for all code
  files (`git diff` shows only the evidence file moved to the state commit).

## Notes

- Phase 2 consumption: `ProgramLessons.get_lesson(n)` →
  `ProgramLessons.default_cards(lesson)` for the card row;
  `ProgramExecutor.run_route(lesson, cards)` returns step records
  (`from_tile`/`to_tile`, `from_heading`/`to_heading`, `is_bonk`/`is_egg`/
  `is_jump`, `index`) for step-by-step replay with the active card glowing;
  stop the run on `is_egg`/`is_bonk`.
- Coverage gate 80% is met suite-wide (92.7% lines / 91.5% branches); every
  executor/lesson branch is exercised except trivial defensive fallbacks
  (unknown heading → NORTH, unknown lesson number → lesson 1), both of which
  are covered by tests.
