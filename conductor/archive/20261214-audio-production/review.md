# Review: Audio production: full Kokoro voice core lines, jsfxr SFX spike, ACE-Step music spike, ffmpeg loudnorm + generation log

- **Track:** `20261214-audio-production`
- **Type:** `chore`
- **Branch:** `t3/audio-production-phase3-gate`
- **Range:** `89ef73b9ed6f8017173ec7d61b068b12503b634a..e654d37`
- **Date:** 2026-12-14
- **Verdict:** `PASS` (round 1: PASS WITH FINDINGS; round 2 delta re-review: PASS)

## Summary

The track delivers its spec: all 22 shipped assets (14 Kokoro voice
lines, 6 SFX, 2 music pads) match the generation log, buses are
applied idempotently with gentle defaults, hub/station events are
wired, and the dad ear gate passed verbatim ("i have listened to
all. all are good") with the single `press_go` reject regenerated
and re-accepted. No Critical or High findings. Two Medium latent
gaps (a first-step bonk that shipped lesson data cannot trigger,
and loudnorm regeneration tooling that does not hard-enforce the
true-peak cap) and two Low nits (a bus-reuse footgun, regeneration
reproducibility docs) remain; under `review.strict=true` all four
are assigned to the Phase R1 fix round before PR. Shipped audio is
unaffected by any finding.

## Verification

Checks reused from `verification/integrated.md` (commit `2e7bf90`);
zero non-conductor code changed since, per freshness rule.
Reviewer additionally spot-checked assets/grep read-only.

| Layer | Command | Result | Evidence |
| --- | --- | --- | --- |
| test | `gd-tools test --coverage --min 80` (in `verify_phase`) | pass — 138 passed, 0 failed | `verification/integrated.md` |
| coverage | same run, gate 80% | pass — 86.2% lines / 85.5% branches | `verification/integrated.md` |
| lint | `gd-tools lint` | pass — no issues | `verification/integrated.md` |
| format | `gd-tools format --check` | pass — 35 files | `verification/integrated.md` |
| typecheck | `godot --headless --path . --import` | pass — exit 0 | `verification/integrated.md` |
| build | Windows export + exe assertion (in `verify_phase`) | pass — exit 0; PCK contains 22/22 audio assets | `verification/integrated.md` |

## Requirements

| ID | Implemented by | Verified by | Status |
| --- | --- | --- | --- |
| FR-1 | P1.T1 | `verification/phase-1.md`; `audio/generation-log.md` voice table; integrated PCK 14/14 | covered |
| FR-2 | P1.T2 | `verification/phase-1.md` jsfxr spike; generation-log SFX decisions | covered |
| FR-3 | P2.T1 | `verification/phase-2.md`; generation-log ACE probe + pad loudnorm | covered |
| FR-4 | P1.T3, P2.T1 | generation-log measurement tables (all 22); integrated spot re-measures | covered |
| FR-5 | P1.T3, P2.T1 | `audio/generation-log.md` | covered |
| FR-6 | P2.T2, P2.T3 | `verification/phase-2.md`; `tests/test_audio_buses.gd`; `tests/test_audio_wiring.gd` | covered |
| FR-7 | P3.T1 | `verification/phase-3.md` dad verdicts + press_go re-pick | covered |
| NFR-1 | P1.T1, P1.T2, P2.T1 | `tools/audio_*.py` (local subprocess only, no secrets/network) | covered |
| NFR-2 | P1.T1 | `tools/audio_generate_voice.py` kokoro.KPipeline only | covered |
| NFR-3 | P2.T2, P2.T3 | `verification/integrated.md` verify_phase chain | covered |
| NFR-4 | P2.T3 | integrated export + PCK 22/22; phase-3 exported-build playtest | covered |
| NFR-5 | P1.T1, P1.T3 | asset inventory (22 ogg); raw WAVs gitignored under `.conductor/evidence/` | covered |
| AC-1 | P1.T1 | `verification/phase-1.md`; generation-log voice table | covered |
| AC-2 | P1.T2 | `verification/phase-1.md`; generation-log SFX table | covered |
| AC-3 | P2.T1, P2.T3 | `verification/phase-2.md` loop tests; `verification/phase-3.md` music accept | covered |
| AC-4 | P1.T3 | generation-log all-asset tables; integrated spot re-measures | covered |
| AC-5 | P2.T2, P2.T3 | `verification/phase-2.md`; integrated export + PCK; `tests/test_audio_wiring.gd` | covered |
| AC-6 | P3.T1 | `verification/phase-3.md` PASS + verbatim dad quote | covered |
| AC-7 | P2.T3 | `verification/integrated.md` chain exit 0, coverage 86.2%/85.5% | covered |

Caveat (no downgrade): F1 is a latent first-step-bonk ordering
flaw that shipped lesson data cannot trigger (verified by reviewer
against executor/lessons); FR-6/AC-5 remain covered for shipped
lessons.

## Findings

### Critical

- <none>

### High

- <none>

### Medium

- **F1 — Step-0 bonk silenced by same-frame GO overwrite (latent)**
  - **File:** `scripts/program_station.gd:393-395` (with `:596`, `:623-625`)
  - **What:** `start_run()` calls `_begin_step(0)` — which plays bonk
    SFX+voice via `AudioBuses.play_bonk_sounds` — then immediately
    overwrites the same Sfx/Voice players with GO chime + GO voice,
    so a first-step bonk would be silenced same-frame. Unreachable
    with shipped lessons 1–3 (every valid first card lands on a
    path tile or turns; first possible bonk is lesson 3 step 1,
    after the 0.53 s GO voice inside the 0.9 s step), but any future
    lesson starting one tile from an obstacle/log breaks the
    generic executor contract.
  - **Why:** Bonk feedback (FR-6) silently depends on lesson data
    never bonking at step 0; a future lesson would ship a silent
    bonk with tests still green.
  - **Fix:** Sequence step-0 bonk after the GO announcement:
    suppress bonk sounds in `_begin_step` when index == 0 and fire
    them from the `is_bonk` branch of `_complete_step`, after the
    GO voice has finished inside `STEP_DURATION`; later-step bonks
    keep current timing.
  - **Requirement:** FR-6
  - **Test gap:** Synthetic first-step-bonk test: press GO, assert
    chime/go initially, advance one step, assert bonk SFX/voice
    assigned.
  - **Round 2:** closed — Phase R1 (`a885e65`): `_begin_step`
    suppresses bonk at index 0, `_complete_step` fires it at index 0;
    `test_station_first_step_bonk_plays_after_go` covers sequencing,
    later-step bonk/egg tests unchanged.

- **F2 — Loudnorm tool does not hard-enforce true-peak cap on regeneration**
  - **File:** `tools/audio_loudnorm.py:187-219`
  - **What:** The sub-400 ms path loops on astats sample peak, not
    true peak; neither path asserts final measured true peak
    ≤ TARGET_TP before exiting 0 (long path stops after 3
    gain-reduction tries and records whatever TP resulted). All 22
    shipped assets measure ≤ −1 dBTP, so shipped FR-4 holds; only
    future regenerations can silently exceed the cap.
  - **Why:** Spec edge case says the peak cap always wins; the
    guaranteeing tool can exit success while recording an over-cap
    asset (sample peak under-reads true peak by the intersample
    margin).
  - **Fix:** Loop the short path on `analyze()` true peak like the
    long path; after both loops, exit non-zero if final TP >
    TARGET_TP instead of only recording it.
  - **Requirement:** FR-4
  - **Test gap:** Run tool on a crafted short WAV whose true peak
    exceeds its sample peak (and a long forced-over-cap case);
    assert output TP ≤ −1 dBTP or non-zero exit.
  - **Round 2:** closed — Phase R1 (`a885e65`): short path loops on
    true peak; shared post-loop guard returns 1 above cap. Crafted
    WAVs emit −1.03/−1.39 dBTP; hard-exit proven by guard unit check
    (`main()` returns 1, freshest TP in message).

### Low

- **F3 — `ensure_player` reuse does not apply requested bus**
  - **File:** `scripts/audio_buses.gd:82-84`
  - **What:** Returns an existing player without applying
    `bus_name`; a later caller reusing a name with a different bus
    silently plays on the wrong bus. No current caller triggers
    this.
  - **Why:** Latent API footgun in the shared helper.
  - **Fix:** Set `existing.bus = String(bus_name)` before returning
    it (one line), keeping reuse semantics.
  - **Requirement:** FR-6
  - **Test gap:** Extend `test_ensure_player_creates_once_on_the_bus`:
    reuse same name with a second bus, assert bus updates.
  - **Round 2:** closed — Phase R1 (`a885e65`):
    `existing.bus = String(bus_name)` on reuse; extended test asserts
    Music→SFX change with exactly one child.

- **F4 — Regeneration reproducibility gaps in committed docs**
  - **File:** `audio/generation-log.md:135-149`; `tools/audio_make_sfx.py:112`
  - **What:** Music pad generator lives only in gitignored
    `.conductor/evidence/music_make_pad.py` (log gives prose recipe
    + loudnorm commands, no committed script), and
    `audio_make_sfx.py` discovers jsfxr under gitignored evidence
    `node_modules` with no committed install instruction
    (`JSFXR_DIR` supported but undocumented; on a clean clone the
    tick silently becomes the synth fallback).
  - **Why:** A future maintainer cannot bit-reproduce the two pads
    or the jsfxr tick from the repo alone, weakening FR-5
    provenance intent; shipped assets unaffected.
  - **Fix:** Commit `tools/audio_make_music.py`; document
    `npm install jsfxr@1.4.1` / `JSFXR_DIR` in the
    `audio_make_sfx.py` docstring and the log's Tooling notes.
  - **Requirement:** FR-5
  - **Test gap:** none
  - **Round 2:** closed — Phase R1 (`a885e65`):
    `tools/audio_make_music.py` committed (byte-identical re-render
    proven); jsfxr install/`JSFXR_DIR` documented in tool docstring +
    generation-log Tooling note.

## Overrides

- <none>

## Plan compliance

All phases verified with Result/Checkpoint/Evidence:
`206250d` (P1), `e2616a5` (P2), `a952382` (P3 gate fix). All 7
tasks `[x]` with evidence files present; no task silently dropped.
Final diff stays within the union of phase Touches except reported
deviations (recorded in phase evidence): ACE-Step procedural
fallback, five ffmpeg-synth SFX fallbacks, sub-400 ms RMS-gain
loudnorm labeling, station doc-line shortenings (comment-only,
meaning preserved), and the Phase 3 `press_go` regeneration also
touching `tools/audio_generate_voice.py` (outside P3's literal
Touches; necessary, disclosed in log/commit a952382). Conductor
prose nits noted by reviewer (plan header branch still
`chore/20261214-audio-production`, P1.T2 subtask mislabelled
`P2.T2.1`) are not findings; fix at post-review doc sync.

## Out of scope

- Dad-recorded voice lines (RM-16), parent-panel audio settings
  (RM-8), sign-language audio (RM-14): follow-up tracks.
- Baby-hop SFX wiring: conditional on RM-6 nest persistence,
  not on this base.
- Adaptive music / per-door stingers beyond the core set.

## Debt

- <none deferred — `review.strict=true`: F1–F4 all assigned to
  Phase R1 (fix round 1) before PR; no issues created.>

## Doc sync

`updated` — pre-review sync (`e654d37`); post-review: F4 committed
the music tool + jsfxr tooling notes (generation log, tool
docstrings), and plan prose nits fixed (branch header
`t3/audio-production-phase3-gate`, `P1.T2.1` subtask label).

## History

| Round | Verdict | Critical | High | Medium | Low | Fixed |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | PASS WITH FINDINGS | 0 | 0 | 2 | 2 | 0 (Phase R1 assigned) |
| 2 | PASS | 0 | 0 | 0 | 0 | 4 (F1–F4 closed in Phase R1 `a885e65`; no new findings) |
