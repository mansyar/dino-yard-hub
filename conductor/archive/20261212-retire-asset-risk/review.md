# Review — Retire asset risk (20261212-retire-asset-risk)

- Reviewed: `7f86e7dd120a9b6e390eb61fe1159405635428ea..7c3a9aa` on `feat/20261212-retire-asset-risk`
- Reviewer: `conductor-reviewer` subagent (read-only), per-phase checkpoint diffs + cross-phase pass
- Reviewer verdict hint: PASS WITH FINDINGS (0 Critical, 0 High, 4 Medium, 1 Low)
- Primary validation: all five findings confirmed against the cited lines before fixing
- Fix rounds: 1 (strict mode — all findings fixed; no deferrals available)
- Final verdict: **PASS**

## Findings

| ID | Sev | Location | Finding | Disposition |
| --- | --- | --- | --- | --- |
| F1 | Medium | `conductor/workflow.md:35-36`; phase-1/2/3 export rows | Export chain did not create `builds/` or assert the exe; Phase 1–3 evidence recorded export success while the export was failing (builds/ missing) | **Fixed**: build/verify_phase commands now create `builds/` before exporting and assert `builds/dino-yard-hub.exe` exists; prose + example chains updated; correction notes added to phase-1/2/3.md export rows pointing at integrated.md. Proven by clean-tree re-run (`builds/` removed → chain recreates it → exe asserted on disk). |
| F2 | Medium | `scripts/proof_yard.gd:31-32` (pre-fix) | `build_proof()` dereferenced a possibly-null PackedScene and coerced placements load failure (-1) to 0, masking it in the return value | **Fixed**: existence-check + null/instantiate guards with printerr and `-1` return; placements failure propagates as `-1`; loader reuse + `_placements_loaded` guard prevent double-spawn on retry. Tests: `test_proof_yard_missing_inputs_return_failure` (missing T. rex GLB and missing placements both return -1, no T. rex). |
| F3 | Medium | `scripts/placements_loader.gd:37-38, 59-62` (pre-fix) | Non-Dictionary entries silently skipped (no failure record/signal); unchecked `position` indexing crashed on malformed entries | **Fixed**: non-object entries record a failure and emit `placement_failed`; `position` validated (Array, ≥3 numeric components) before use, else recorded failure + null. Tests: updated `test_load_placements_skips_non_object_entries` (asserts one recorded failure) and new `test_spawn_entry_malformed_position_records_failure` (short / non-array / non-numeric positions). |
| F4 | Medium | `conductor/tech-stack.md:12` | Polyfork vertex colours not applied as albedo — models rendered white/gray in-game | **Fixed**: `PlacementsLoader.apply_vertex_color_materials` enables `vertex_color_use_as_albedo` on spawned models' StandardMaterial3D surfaces (process-local, shared imports never saved); applied in `spawn_entry` and to the T. rex in `build_proof`. Test: `test_spawned_instance_uses_vertex_color_as_albedo`. Visual proof: `verification/playtest-proof-yard-colored.png` (coloured T. rex/trees/bones vs the white/gray `playtest-proof-yard.png`). Note: no FR/AC required colour; fixed anyway under strict mode because the proof yard is the hub track's foundation. |
| F5 | Low | `verification/phase-1.md:29-31`; `verification/integrated.md:29-30` | AC-1/AC-2 criterion text swapped/skewed vs spec.md:96-97 in two evidence documents | **Fixed**: rows realigned to spec wording (AC-1 manifests, AC-2 paths resolve, AC-3 placements with fallback note) in both documents. |

No findings were raised (reviewer explicitly cleared) on: the `printerr`-instead-of-`push_error` deviation (justified: gd-tools escalates engine ERROR lines; behaviour preserved via failures record + signal), the AC-3 fallback downgrade (spec-sanctioned, recorded, not claimed as full-kit), the user-directed main-scene switch to `scenes/proof_yard.tscn` (documented; placeholder retained and path-tested), binary GLBs, or secret material (none in diff).

## Requirements coverage (with reviewer corrections accepted)

| Req | Status |
| --- | --- |
| FR-1 / AC-1 manifests | Covered |
| FR-2 / AC-2 paths resolve | Covered |
| FR-3 / AC-3 loader spawns placements + T. rex | **Partial (spec-sanctioned fallback)**: hand-authored 26-entry placements subset; full-kit composed fetch not achieved (no API key, kit uncomposed) and not claimed. Spec Edge Cases downgrade AC-3 to the authored subset. |
| FR-4 / AC-4 identity mapping | Covered (per-entry 0.001 assertions) |
| FR-5 / AC-5 T. rex scale vs catalogue | Covered (measured = catalogue exactly) |
| FR-6 / AC-6 probe + walk decision | Covered (Walk clip wired looped, tests) |
| FR-7 / AC-7 manifest hard gate | Covered (incl. negative cases) |
| FR-8 / AC-8 coverage gate 80 committed | Covered (84.5% lines integrated) |
| FR-9 / AC-9 dad+son playtest verdict | Covered ("looks good" + screenshot; coloured re-capture added in F4 fix) |
| NFR-1 no secrets | Covered |
| NFR-2 GDScript only, pins unchanged | Covered |
| NFR-3 honest verification | **Partial (history)**: Phase 1–3 export claims were false at the time; final integrated chain passes on final code with exe asserted on disk, chain hardened (F1), phase rows corrected. |
| NFR-4 credit lines | Covered |
| NFR-5 headless deterministic (only FR-9 manual) | Covered |

## Checks (reviewer-reused integrated results + post-fix re-run)

- Integrated at `bcc5899`: lint 0, format 0, tests 17/17, coverage 84.5%/85.9%, import/export+exe assertion OK, manifest gate PASS (23). Freshness verified (no non-conductor diff `bcc5899..HEAD` at review time).
- Post-fix re-verification (round 1): lint 0, format 0, tests 20/20, coverage 84.5%/86.2%, import 0, clean-tree export with exe asserted (104.1 MB), gate PASS. Recorded in `verification/integrated.md` (Post-review re-verification section).
- Caveat recorded: harness-filtered (RTK) godot invocations can mask native exit codes and preset quoting; all export proofs therefore assert the exe on disk.

## Sign-off

- [x] Reviewer findings validated by primary
- [x] All Critical/High: none
- [x] All Medium/Low fixed in round 1 (F1–F5; strict mode, no deferrals)
- [x] Post-fix verification re-run green
- [x] Coverage corrections (FR-3 partial-fallback, NFR-3 partial-history) accepted and carried into the PR description
- Verdict: **PASS** — cleared for PR.
