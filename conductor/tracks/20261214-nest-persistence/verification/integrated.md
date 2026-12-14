# Integrated Verification — track `20261214-nest-persistence`

- Date: 2026-12-15
- Branch: `t3/implement-nest-persistence-track`
- Head at verification: `3c014a8`
- Final code checkpoint: `66efb1a` (Phase R6 fix; primary-verified on that tree)
- Verdict: **PASS**

## Freshness / reuse

`git diff --name-only 66efb1a..HEAD -- . ':!conductor'` is **empty** — no
production, test, tool, asset, or config file changed after the R6 code
checkpoint (`66efb1a`), only `conductor/**` state and evidence. The R6
primary verification already ran every configured layer on exactly this code
tree (`conductor/tracks/20261214-nest-persistence/verification/phase-R6.md`,
checkpoint `66efb1a`). Even so, the full chain was re-run once more on the
final tree for this record; every layer passed.

## Layers

| Layer | Command | Exit | Result |
| --- | --- | --- | --- |
| Static (lint) | `gd-tools lint` | 0 | No lint issues |
| Static (format) | `gd-tools format --check` | 0 | All 37 files formatted |
| Unit + coverage | `gd-tools test --coverage --min 80` | 0 | **173/173 passed**, 0 failed, 0 skipped; coverage **81.9% lines / 84.1% branches** (gate 80%) |
| Typecheck / import | `godot --headless --path . --import` | 0 | Import OK (Godot 4.7.2.stable.mono) |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | **PASS** — 26 assets (rex 1, prehistoric-valley 22, baby-dinosaurs 3) |
| Build (export) | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | Export OK |
| Build assert | `Test-Path builds/dino-yard-hub.exe` | — | `True` |

Exported artifact: `builds/dino-yard-hub.exe` — 109,177,856 bytes,
mtime 2026-12-15 01:23:29, sha256
`D1810139EF8DDBF20AC422FB74F2757386806566789A161304F048B0DDA87F4D`
(byte-identical sha256 to the R6 dad-playtested build; pck 13,943,668 bytes,
mtime 2026-12-15 01:23:30).

CI parity: `.github/workflows/verify.yml` runs lint, format check, coverage
tests, headless import, and the manifest gate on the PR — all of those just
passed locally; the Windows export is verified locally only (workflow note
in `conductor/workflow.md`).

## Acceptance criteria coverage

| AC | Evidence |
| --- | --- |
| AC-1 | `tests/test_save_service.gd` (fresh profile on missing file); existing hub/station suites still green in the full run |
| AC-2 | `tests/test_program_station.gd` / `tests/test_program_station_r5.gd` (hatch on lesson completion, follow); Phase 2 evidence `verification/phase-2.md` |
| AC-3 | `tests/test_nest_persistence.gd` (restart persistence), `tests/test_hub_nest.gd` (settle at saved spot); Phase 2 evidence |
| AC-4 | `tests/test_baby_dino.gd` (hop/wiggle), `tests/test_hub_nest.gd` (walk-up select + hop); dad verdict #4 "Yes, it hops" |
| AC-5 | `tests/test_save_service.gd` / station tests (cap 12: `add_baby` refuses past cap; celebration still plays, no baby added) |
| AC-6 | Manifest gate PASS (26 assets, three baby species with measured size/tris/licence) |
| AC-7 | `tests/test_save_service.gd` (corrupt/truncated/wrong-type/newer-schema → fresh profile, no crash) |
| AC-8 | `verification/phase-3.md` — dad+son verdict sheet, every check quoted with build fingerprints (#1 "yes", #2 station + hub pass, #3 "yees", #4 "Yes, it hops", size "Size is right now", child's words "The baby is walking") |
| AC-9 | `tests/test_save_service.gd` (`reset_profile` clears babies + unlocks and persists) |
| AC-10 | `tests/test_program_cards.gd` (durable unlocks adopted across a simulated restart) |

NFRs: NFR-1/AC-7 above; NFR-2 temp `user://` profile paths in every new test
(the real profile is never touched); NFR-3 no per-frame IO (save on change
only); NFR-4 this chain; NFR-5 `manifest.json` licence/credit lines, and
`POLYFORK_API_KEY` was environment-only (absent, unused — GLBs are key-free)
and never committed.

## Summary

All configured verification layers pass on the final tree. The only
non-automatable gate (dad+son playtest, AC-8) is recorded as a pass with the
dad's quoted verdicts in `verification/phase-3.md`. No blocking defects.
