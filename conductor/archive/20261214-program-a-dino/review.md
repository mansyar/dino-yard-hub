# Review: 20261214-program-a-dino (Program-a-Dino core loop)

- Track: `20261214-program-a-dino` — Add the Program-a-Dino core loop to the bounded-yard hub (feature)
- Branch: `feat/20261214-program-a-dino`
- Range: `de94541a183cbea3135dc9509ce1dc9252315f28..HEAD`
- Date: 2026-12-14
- Verdict: **PASS**
- Doc sync: updated (post-review sync already applied to `conductor/product.md` Delivered notes)

## Summary

Round 1 returned BLOCK with two High and two Medium findings (F1 phantom
first-frame input edge on station entry; F2 lesson unlocks resetting on
hub→station re-entry against the spec's in-session persistence; F3
`set_card` not refreshing board visuals, which made posed captures lie; F4
degraded null-prop build untested through a run/celebration). Phase R1 fixed
all four at the root with tests; the delta re-review confirmed each fix in
code, found no regressions, and returned PASS with no findings. The
export-only station-blanking defect found by the dad playtest (GLB spawns
gated on a raw-file existence check that is always false inside the PCK) was
diagnosed with an in-export probe, fixed in `PlacementsLoader`
(`ResourceLoader.exists`), hardened in `ProgramStation.build_station`, and
proven by entry-path captures plus a clean exported-exe smoke. AC-8 passed
on the dad+son re-playtest after that fix.

## Verification

| Layer | Command | Result | Evidence |
|---|---|---|---|
| Lint | `gd-tools lint` | exit 0 | phase-1/2/3, phase-R1 (primary re-runs) |
| Format | `gd-tools format --check` | exit 0 (29 files) | same |
| Unit/integration | `gd-tools test --coverage --min 80` | 123/123 passed; 86.4% lines / 86.0% branches | same |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | PASS (23 assets) | same |
| Import | `godot --headless --path . --import` | exit 0 | same |
| Export smoke | headless `--export-release` + exported exe stderr check | exit 0; exe 109,149,184 B; zero placement-failure stderr | phase-3.md fix round 1 |
| Human gate | dad+son playtest of exported build | PASS (recorded 2026-12-14) | phase-3.md |

Freshness: integrated verification ran at 840d080; the only code change after
it is Phase R1, which was fully re-verified (chain above) and delta-reviewed.

## Requirements

| Req | Implementation | Verification | Status |
|---|---|---|---|
| FR-1 station accessible from PROGRAM door, RETURN exits | `scenes/program_a_dino.tscn`, `HubDoor` open for PROGRAM, station RETURN | hub/station tests; entry captures; AC-8 playtest | covered |
| FR-2 3D tile path planning view; tile size measured | 3.0 m tiles from measured rex width 2.2 m (`TILE_SIZE_M`) | executor/station tests; planning captures | covered |
| FR-3 card slots per lesson with word + icon | `ProgramCards` slots, `ProgramStation` boards | station tests; captures (F3 fixed posed labels) | covered |
| FR-4 stick focus + one-button cycle, wrap, input ignored during run | `ProgramCards` focus model; station edge polling consumed during runs; F1 entry priming | station/cards tests incl. held-through-entry | covered |
| FR-5 GO sequential playback, active-card glow, follow camera in frame of cards | `ProgramStation` playback; follow camera keeps card row visible | station tests (NDC framing check); run captures | covered |
| FR-6 silly bonk stops run, resumes editing, no fail state | executor bonk outcome + bump presentation | executor/station tests; bonk capture | covered |
| FR-7 egg celebration; next lesson unlocks; replayable | egg wiggle + `unlock_next`; F2 session-persistent unlocks | station/cards tests incl. re-entry persistence | covered |
| FR-8 lesson signs select unlocked lessons; locked wiggle once | sign state + wiggle | station tests; planning captures | covered |
| FR-9 keyboard arrows + Space equivalents | existing InputMap actions reused, no project.godot change | station tests (keyboard-equivalent paths) | covered |
| NFR-1 manifested Polyfork assets only (fallback recorded) | nest/log via placements pipeline; no downloads (no API key) | manifest_verify PASS; phase-2 deviation | covered |
| NFR-2 deterministic headless stepping for tests | pure helpers + `advance_run` stepping | 123/123 headless tests | covered |
| NFR-3/4/5 style/perf/robustness | code styleguides; degraded-build hardening | lint/format; F4 degraded run tests | covered |
| AC-1..AC-7, AC-9, AC-10 | as above | integrated.md sweep PASS | covered |
| AC-8 dad+son playtest verdict | exported build playtested twice (needs-work → fix → re-playtest) | phase-3.md PASS; paraphrase gap accepted by dad (explicit skip, recorded honestly — not an override of a code finding) | covered |

## Findings

None remaining.

Round 1 (BLOCK):

- F1 (High) — phantom first-frame edge from a held door press. Fixed in R1:
  `_held_actions` primed at end of `build_station()`; test holds actions
  across build and asserts no edge until re-press.
- F2 (High) — unlocks reset on station re-entry. Fixed in R1: unlocks are
  process-lifetime static state on `ProgramCards` adopted by every instance
  (`setup_lesson` does not reset them), with a test reset hook and a
  re-entry persistence test.
- F3 (Medium) — `set_card` did not refresh visuals. Fixed in R1: refresh on
  success; visual assertions added; run PNGs recaptured truthfully.
- F4 (Medium) — degraded null-prop path untested through runs. Fixed in R1:
  null-prop celebration/unlock and log-jump tests.

## Plan compliance

- Phases 1, 2, 3 (incl. fix round 1) and R1 complete; all 26 checkboxes done.
- Final diff stays within the union of phase Touches plus recorded
  deviations: `scripts/hub.gd` + PROGRAM-only assertions in
  `tests/test_hub_doors.gd` (door wiring), `tools/capture_*`/`probe_export`
  (evidence tooling), `scripts/placements_loader.gd` (Phase 3 export fix),
  generated `.uid` sidecars.
- AC-8 closed only after the dad re-playtest PASS on the fixed exported
  build; the needs-work round and its fix are recorded in phase-3.md.

## Out of scope

- Cross-session unlock persistence/save (RM-6 per spec).
- New Polyfork downloads (no API key in environment; manifested-asset
  fallback per spec, recorded deviation).
- Other hub doors remain locked (future tracks).

## Debt

- AC-8 paraphrase criterion: dad explicitly waived recording a verbatim
  child paraphrase ("Skip — none recorded"); lesson completion unaided and
  turn clarity were answered yes. Accepted by the gate owner; recorded in
  phase-3.md. No issue filed (human-gate evidence shape, not code debt).
- Cosmetic: phase-R1.md prose names a `_prime_held_actions()` helper; the
  code inlines the priming loop. Behavior as specified; not worth a churn
  commit.

## History

| Round | Verdict | Counts | Fixed |
|---|---|---|---|
| 1 | BLOCK | 2 High, 2 Medium | — |
| R1 fix phase | — | F1–F4 fixed with tests | F1, F2, F3, F4 |
| 2 (delta) | PASS | 0 findings | all verified in code |

## Overrides

None.
