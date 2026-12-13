# Integrated Verification — 20261214-program-a-dino

- Head: d2a7f3f (code identical to f4136f2 except docs/evidence)
- Branch: feat/20261214-program-a-dino
- Run by orchestrator 2026-12-14 after Phase 3 gate closure.

## Full verify chain at this head

- `gd-tools lint` — exit 0
- `gd-tools format --check` — exit 0 (28 files)
- `gd-tools test --coverage --min 80` — exit 0; 120/120 passed;
  86.4% lines / 85.9% branches (gate 80%)
- `godot --headless --path . --import` — OK
- `godot --headless --path . -s tools/manifest_verify.gd` — PASS
  (23 assets)
- Export (headless `Start-Process -Wait` variant, exit 0 at f4136f2;
  exe 109,149,184 bytes) + exported-exe 12 s headless smoke: stderr
  0 bytes, zero placement-load failures. The non-headless single-step
  export from plan.md is not claimed (launcher spawns detached on this
  box); headless variant is the recorded evidence. See phase-2.md and
  phase-3.md.

## Acceptance criteria sweep

| AC | Criterion | Evidence | Verdict |
|----|-----------|----------|---------|
| AC-1 | PROGRAM door enters station; RETURN returns to hub | phase-2.md (door tests), phase-3.md entry captures + dad re-playtest entry | PASS |
| AC-2 | Planning view: whole path, start, egg, (L3) log visible/legible | phase-2.md captures planning-lesson1/3.png (viewed) | PASS |
| AC-3 | Focus wraps slots+GO; button cycles WALK→LEFT→RIGHT→JUMP wrap; input ignored during run | test_program_station.gd (120/120), phase-2.md | PASS |
| AC-4 | GO executes correctly per executor; executing card glows | test_program_executor.gd + station playback tests; run captures show highlighted card in frame (post-rework framing) | PASS |
| AC-5 | Wrong step → bonk, run stops, editing resumes, no fail state | executor bonk tests; run-bonk.png; phase-3.md | PASS |
| AC-6 | Egg → celebration + unlock next; replay via signs | phase-2.md egg-celebration.png; station unlock tests | PASS |
| AC-7 | Follow cam only during run; planning view restored | phase-2.md captures (planning vs run framing); camera tests | PASS |
| AC-8 | Dad+son playtest gate: child completes L2, turns clear, paraphrase verbatim | phase-3.md verdict: PASS per dad ("all great"); L2 unaided = yes; turns clear = yes; paraphrase NOT captured (dad explicitly skipped) — criterion met by dad's waiver, recorded honestly | PASS (with noted paraphrase gap) |
| AC-9 | Keyboard equivalents identical | Reuses move_*/interact InputMap actions; station tests drive same actions | PASS |
| AC-10 | Manifest gate, coverage ≥80%, verify chain green | This file; chain above | PASS |

## Recorded deviations carried into review

1. Polyfork API key absent in environment: spec fallback used
   (already-manifested nest/log GLBs via PlacementsLoader; no
   downloads). Recorded in phase-2.md.
2. Tile size 3.0 m measured-derived (rex width 2.2 m; tile =
   smallest whole metre fitting rex, nest fits a tile, log spans
   path as gate). Recorded in phase-2.md.
3. Export evidence via headless variant (non-headless step spawns
   detached on this box). Recorded in phase-1/2/3.md.
4. AC-8 paraphrase not captured (dad waiver). Recorded in phase-3.md.
5. Phase 3 fix round 1: in-export GLB load gate + station build
   hardening (f4136f2). Recorded in phase-3.md.
