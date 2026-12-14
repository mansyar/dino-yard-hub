# Integrated Verification — track `20261214-nest-persistence`

- Date: 2026-12-15
- Branch: `t3/implement-nest-persistence-track`
- Head at verification: `50ec260` (R7 review fixes; state commit `7be80b0`)
- Final code checkpoint: `50ec260`
- Verdict: **PASS**

## Freshness / reuse

The originally integrated tree (`b898b1c`, code checkpoint `66efb1a`) passed
every layer. Review then produced F1–F3, fixed in Phase R7, so the chain was
re-run in full on the R7 tree (`50ec260`); all layers passed again and the
numbers below are from that run. Between R7 and this record only `conductor/`
state changed (`git status` clean, no further code commits).

## Layers

| Layer | Command | Exit | Result |
| --- | --- | --- | --- |
| Static (lint) | `gd-tools lint` | 0 | No lint issues |
| Static (format) | `gd-tools format --check` | 0 | All 37 files formatted |
| Unit + coverage | `gd-tools test --coverage --min 80` | 0 | **177/177 passed**, 0 failed, 0 skipped; coverage **82.0% lines / 84.2% branches** (gate 80%) |
| Typecheck / import | `godot --headless --path . --import` | 0 | Import OK (Godot 4.7.2.stable.mono) |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | **PASS** — 26 assets (rex 1, prehistoric-valley 22, baby-dinosaurs 3) |
| Build (export) | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | Export OK |
| Build assert | `Test-Path builds/dino-yard-hub.exe` | — | `True` |

Exported artifact: `builds/dino-yard-hub.exe` — 109,177,856 bytes,
mtime 2026-12-15 01:35:22, sha256
`D1810139EF8DDBF20AC422FB74F2757386806566789A161304F048B0DDA87F4D`
(the exe is the deterministic engine template; game data lives in the sibling
`builds/dino-yard-hub.pck`, 13,947,592 bytes, sha256
`92F78B929E8106B0144E8CDC5EEC4C19E9FD6474CD24D8862EA6C82B2C55D8F5`). The
pck now includes the R7 fixes; the playtested R6 build's pck differed only by
those review-fix changes (no feel/movement/nest change).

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

All configured verification layers pass on the final tree (including the R7
review fixes). The only non-automatable gate (dad+son playtest, AC-8) is
recorded as a pass with the dad's quoted verdicts in
`verification/phase-3.md`. Review round 1 found F1–F3 (two Medium, one Low),
all fixed in Phase R7 with tests proven to fail pre-fix
(`verification/phase-R7.md`). No blocking defects.
