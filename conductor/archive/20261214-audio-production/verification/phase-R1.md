# Phase R1 (Review Fixes) — Verification Evidence

- Track: `20261214-audio-production`
- Phase: R1 (Review Fixes, findings F1–F4 from `review.md`)
- Date: 2026-12-14
- Branch: `t3/audio-production-phase3-gate`
- Base: `5ae8d395b5dcd9c5c17c5ed617192383da3497e5`
- Head (tasks): `c62b8acda8f7d2d72bf977801e00166fa671dc2c` (evidence commit follows on top)
- Result: **verified**

## Commands

| Command | Exit | Result |
|---|---|---|
| `git rev-parse HEAD` (start) | 0 | `5ae8d395b5dcd9c5c17c5ed617192383da3497e5` on `t3/audio-production-phase3-gate` |
| `gd-tools lint` | 0 | No lint issues found |
| `gd-tools format --check` | 0 | All 35 file(s) are formatted |
| `gd-tools test --coverage --min 80` | 0 | 139 passed / 0 failed / 0 skipped; coverage 86.2% lines, 85.5% branches (threshold 80%) |
| `godot --headless --path . --import` | 0 | Import completed (Godot 4.7.2.stable.mono) |
| `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | Export completed; `builds/dino-yard-hub.exe` exists (109,177,856 bytes) |
| `python .conductor/evidence/r1_craft_wavs.py` | 0 | Wrote `short_is_peak.wav` (0.305s) and `long_crest.wav` (4.0s), sample peak 0.7 |
| `python tools/audio_loudnorm.py .conductor/evidence/r1-crafted/short_is_peak.wav .conductor/evidence/r1-crafted/short_is_peak.ogg` | 0 | `gain_adjustments_db=[-2.41]`; final TP -1.03 dBTP (≤ -1), LUFS -19.86 |
| `python tools/audio_loudnorm.py .conductor/evidence/r1-crafted/long_crest.wav .conductor/evidence/r1-crafted/long_crest.ogg` | 0 | `gain_adjustments_db=[-0.74]`; final TP -1.39 dBTP (≤ -1), LUFS -20.65 |
| `python tools/audio_loudnorm.py .conductor/evidence/voice-raw/press_go.wav .conductor/evidence/r1-press_go.ogg` | 0 | Final -18.13 LUFS / -3.83 dBTP — matches shipped `audio/voice/press_go.ogg` (-18.13 / -3.83); shipped file not overwritten |
| `ffmpeg ... loudnorm=print_format=json` (independent re-measure of both crafted oggs, temp press_go ogg, shipped press_go ogg) | 0 | input_tp -1.03 (short), -1.39 (long), -3.83 (both press_go) — matches tool records |
| `python -u .conductor/evidence/r1_loudnorm_guard_unit.py` | 0 | `GUARD_UNIT_PASS`; stubbed non-converging TP sequence ends at 0.20 dBTP > -1.00 cap, `main()` returns 1 with `final true peak 0.20 dBTP exceeds cap -1.00 dBTP ... refusing to record success` |
| `python tools/audio_make_music.py --out-dir .conductor/evidence/r1-music-check` | 0 | Both pads rendered (`raw_peak` 3.3761); SHA-256 byte-identical to `.conductor/evidence/music-raw/` hub/station raws |
| `python -m py_compile tools/audio_loudnorm.py tools/audio_make_music.py tools/audio_make_sfx.py` | 0 | All compile (pycache byproduct removed) |
| `git diff --name-only <base> HEAD -- "audio/*.ogg" "audio/**/*.ogg"` | 0 | Empty — no shipped audio file changed |

## Findings

| Finding | Fix | Test / evidence |
|---|---|---|
| F1 (FR-6) Step-0 bonk silenced: `start_run()` played step-0 bonk via `_begin_step(0)`, then overwrote Sfx/Voice with GO chime/voice same-frame (`scripts/program_station.gd`) | `_begin_step` suppresses bonk sounds when `index == 0`; `_complete_step` is_bonk branch fires `play_bonk_sounds` at step index 0 (after the 0.53s GO voice, inside `STEP_DURATION` 0.9s). Later-step bonks keep playing at `_begin_step` (no double-fire). Doc comments shortened (header, yaw, switch-lessons) to hold the 1000-line cap; logic otherwise untouched | New `test_station_first_step_bonk_plays_after_go` in `tests/test_audio_wiring.gd`: synthetic first-step bonk (injected `_lesson`, WALK off a one-tile path), GO press asserts CHIME_SFX/GO_VOICE first, `advance_run(STEP_DURATION)` asserts BONK_SFX/BONK_VOICE. Existing later-step bonk test unchanged and passing. Commit `b0b7a38` |
| F2 (FR-4) Loudnorm true-peak cap not hard-enforced (`tools/audio_loudnorm.py`): short path looped on sample peak; neither path asserted final TP ≤ -1 dBTP | Short path now loops on `analyze(outp)["input_tp"]` like the long path; after both paths, final `input_tp > TARGET_TP` prints the measurement to stderr and exits 1 instead of recording success. Docstring documents the hard exit | Crafted case (a): 0.30s WAV, burst true peak exceeds sample peak ~3dB (trimmed input_tp 0.02 vs sample peak ≈ -3.1 dBFS); tool emitted TP -1.03 dBTP, exit 0 (old sample-peak loop would have shipped ≈ +1.26 dBTP). Case (b): 4.0s long WAV (crest 18.85dB > 17dB cap gap — -18 LUFS target cannot satisfy TP cap); loop applied -0.74dB reduction, emitted TP -1.39 dBTP. Hard-exit branch unit-verified with stubbed measurements (see Deviations). Commit `c2d75f5` |
| F3 (FR-5) `AudioBuses.ensure_player` returned existing player without applying `bus_name` (`scripts/audio_buses.gd`) | One line: `existing.bus = String(bus_name)` before returning; create-once reuse semantics kept | `test_ensure_player_creates_once_on_the_bus` extended: third call reuses the same player with `SFX_BUS`, asserts `bus == "SFX"` and still exactly one child. Commit `f8ec815` |
| F4 (FR-5) Music generator only in gitignored evidence; jsfxr reproducibility undocumented | Committed `tools/audio_make_music.py` from `.conductor/evidence/music_make_pad.py` with full module docstring (purpose, hub C-Am-F-G / station F-C-Dm-Bb 64s pads, direct two-pass -24 LUFS loudnorm commands with measured pass-1 values, raw WAVs unshipped); `tools/audio_make_sfx.py` docstring gains jsfxr install instruction (`npm install jsfxr@1.4.1` into `.conductor/evidence/jsfxr-probe/` or `JSFXR_DIR`, Node required, synth-click + JSON fallback note); `audio/generation-log.md` regeneration list adds the music tool, synth pointer corrected to the committed tool, Tooling note added for jsfxr | Committed tool re-run reproduces both evidence raws byte-identically (SHA-256 match). No shipped audio changed. Commit `c62b8ac` |

## Evidence paths

- This file: `conductor/tracks/20261214-audio-production/verification/phase-R1.md`
- `.conductor/evidence/r1-crafted/short_is_peak.wav/.ogg`, `long_crest.wav/.ogg` (gitignored)
- `.conductor/evidence/r1_craft_wavs.py`, `r1_hunt.py`, `r1_loudnorm_guard_unit.py` (gitignored)
- `.conductor/evidence/r1-short.log`, `r1-long.log`, `r1-press-go.log`, `r1-guard-unit.log`, `r1-craft.log` (gitignored)
- `.conductor/evidence/r1-press_go.ogg` (sanity re-run output; shipped `audio/voice/press_go.ogg` untouched)
- `.conductor/evidence/r1-music-check/` (byte-identical music raws from committed tool)
- `builds/dino-yard-hub.exe` (export artifact, gitignored)

## Deviations

- `tools/audio_make_music.py`: `repo_root` uses `parents[1]` instead of the evidence original's `parents[2]` — mechanical consequence of the committed location (`tools/` vs `.conductor/evidence/`). Algorithm and all params identical; proven by byte-identical re-rendered raws.
- F1 `_complete_step` bonk firing is guarded to `_step_index == 0`: unguarded firing would double-play later-step bonks (they already play at `_begin_step`), violating "later-step bonks keep current timing".
- F2 case (b): a hunt over 13 crafted variants found the 3-reduction TP loop converges to TP ≤ -1 dBTP for every natural WAV (codec/loudnorm dynamics are near scale-invariant at these levels), so the shipped long case demonstrates the loop and emits TP -1.39 dBTP (satisfying "exit non-zero **or** emit TP ≤ -1"). The hard-exit branch itself is verified by the labeled stub unit check `r1_loudnorm_guard_unit.py` (`main()` returns 1, measurement in stderr), not by a WAV.
- `scripts/program_station.gd` doc-comment shortening (header, `yaw_for_program_heading`, `select_lesson`) to offset the added guard lines at the 1000-line lint cap; meaning preserved, no logic changed.

## Notes

- Full-range diff vs base touches only the allowed files: `scripts/program_station.gd`, `scripts/audio_buses.gd`, `tests/test_audio_wiring.gd`, `tests/test_audio_buses.gd`, `tools/audio_loudnorm.py`, `tools/audio_make_music.py`, `tools/audio_make_sfx.py`, `audio/generation-log.md` (8 files, +218/-14 before this evidence file).
- Untracked `*.png.import` sidecars from the godot import step were left uncommitted, per brief.
- No commits pushed or merged; branch remains `t3/audio-production-phase3-gate` for the conductor to integrate.

## Primary Verification

Primary independently verified (2026-12-14) and squashed R1 to checkpoint `a885e65`:

- Code inspection: F1 diff (`_begin_step` suppresses bonk at index 0; `_complete_step` fires bonk at index 0 only; later-step timing unchanged, no double-fire); F2 diff (short path loops on `analyze()["input_tp"]`; post-loop hard exit at `tools/audio_loudnorm.py:224-231` returns 1 before any record); F3 one-liner `existing.bus = String(bus_name)`.
- Guard unit re-run by primary: `GUARD_UNIT_PASS`, `main()` returns 1 with the cap-exceeded message.
- Exact `verify_phase` chain re-run by primary: lint clean, format clean (35 files), **139 passed**, coverage 86.2% lines / 85.5% branches, import exit 0, Windows export exit 0 (exe present, fresh timestamp).
- `phase_guard.py --phase R1 --phase-base 5ae8d39`: committed files all within Touches, no state/secret violations, `can_squash: true`; only blocker was untracked import byproducts (cleaned before squash).
- No shipped audio changed in R1 (diff name-only confirms).
