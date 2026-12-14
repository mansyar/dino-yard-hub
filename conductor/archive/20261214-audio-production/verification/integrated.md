# Integrated verification — Audio production track

- **Track:** `20261214-audio-production` (Audio production: full Kokoro voice core lines, jsfxr SFX spike, ACE-Step music spike, ffmpeg loudnorm + generation log)
- **Phase:** integrated (all 3 phases verified; tree at head below)
- **Date:** 2026-12-14
- **Branch:** `t3/audio-production-phase3-gate`
- **Base:** `main` @ `89ef73b`
- **Head:** `1ebb693` (Phase 3 closure) + this record
- **Result:** **verified** — full `verify_phase` chain green on the
  current tree; AC-1…AC-7 PASS (see table)

## Commands

| Command | Exit | Result |
| --- | --- | --- |
| `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds \| Out-Null && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe; if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }` (workflow `verify_phase`) | 0 | lint clean; format clean (35 files); **138 passed, 0 failed**; coverage **86.2% lines / 85.5% branches** (gate 80%); import + Windows export OK; exe assertion passed |
| `python .conductor/evidence/check_pck_audio.py` (byte-search every shipped audio path in `builds/dino-yard-hub.pck`) | 0 | **22/22** audio assets present in PCK (10,070,672 B); exe 109,177,856 B |
| `ffmpeg -i audio/voice/press_go.ogg -af loudnorm=print_format=json` (spot re-measure, regenerated line) | 0 | **-18.13 LUFS / -3.83 dBTP** (matches generation log) |
| `ffmpeg -i audio/music/hub_pad.ogg -af loudnorm=print_format=json` (spot re-measure, music target -24) | 0 | **-23.99 LUFS / -16.32 dBTP** (matches generation log) |
| Asset inventory `audio/voice/*.ogg` + `audio/sfx/*.ogg` + `audio/music/*.ogg` | 0 | **22 files** (14 voice + 6 SFX + 2 music), mono libvorbis Ogg |

## Acceptance criteria

| AC | Verdict | Evidence |
| --- | --- | --- |
| AC-1 Kokoro core lines under `res://audio/voice/`, complete logs | PASS | `verification/phase-1.md`; `audio/generation-log.md` voice table (14 lines, `af_heart` @ 0.9, texts/sources/measurements); PCK contains 14/14 voice files |
| AC-2 Every core SFX present with jsfxr-accept/fallback decision | PASS | `verification/phase-1.md` jsfxr spike; generation-log SFX section (tick jsfxr-accepted; bonk/hop/egg/chime/wiggle recorded ffmpeg-synth fallbacks) |
| AC-3 Gentle music loop exists and loops cleanly in hub | PASS | `verification/phase-2.md` (64 s pads, whole-file loop via `loop`/`loop_offset`); dad accept in `verification/phase-3.md`; ACE-Step unavailable → procedural fallback recorded in generation log (FR-3) |
| AC-4 Loudnorm measurements for all assets; none exceeds true-peak cap | PASS | Generation-log tables for all 22 assets (voice/SFX ≈ -18 LUFS, music ≈ -24 LUFS, TP ≤ -1 dBTP); current-tree spot re-measures above |
| AC-5 Buses with gentle defaults; exported build plays wired sounds (smoke) | PASS | `verification/phase-2.md` (bus defaults + export); this run's export + PCK 22/22 containment; wiring/unit tests in the 138-test suite; dad listened and played the exported build at the Phase 3 gate. No automated playback-sample assertion exists beyond wiring tests + containment + the human playtest (workflow manual exception) |
| AC-6 Dad ear gate PASS recorded; rejects handled | PASS | `verification/phase-3.md` — "i have listened to all. all are good"; `press_go` regenerated (word GO) and accepted on re-pick |
| AC-7 Workflow verify chain green, coverage ≥ 80% new code | PASS | This run: chain exit 0, 138 passed, 86.2% lines / 85.5% branches |

## Evidence paths

- `conductor/tracks/20261214-audio-production/verification/phase-1.md`
- `conductor/tracks/20261214-audio-production/verification/phase-2.md`
- `conductor/tracks/20261214-audio-production/verification/phase-3.md`
- `audio/generation-log.md` (per-asset provenance for all 22 assets)
- `.conductor/evidence/check_pck_audio.py`,
  `.conductor/evidence/integrated-loudnorm-press_go.txt`,
  `.conductor/evidence/integrated-loudnorm-hub_pad.txt` (gitignored)

## Deviations

- ACE-Step unavailable in this environment (no cloud sign-in/local
  server/cached node) → procedural-pad music per FR-3 fallback,
  probe + rationale recorded in the generation log.
- jsfxr spike accepted only `tick`; five SFX ship recorded
  ffmpeg-synth fallbacks per FR-2.
- `press_go.ogg` regenerated once at the Phase 3 gate (all-caps GO
  phonemized as letters; lowercase input yields the word GO) and
  accepted on dad re-pick.
- Baby-hop SFX shipped but unwired: RM-6 nest persistence is not on
  this base (spec conditional).

## Notes

- Dad-recorded voice lines remain out of scope (follow-up RM-16);
  parent-panel audio settings UI remains out of scope (RM-8).
- `builds/` artifacts are gitignored and regenerable; the exported
  build was produced and smoke-checked from this tree.

## Post-Review Addendum (Phase R1, 2026-12-14)

Phase R1 changed non-conductor code after the integrated run above,
so the primary re-ran the exact `verify_phase` chain on the final
tree (recorded in `verification/phase-R1.md` Primary Verification):
lint/format clean, 139 tests passed, coverage 86.2%/85.5%, import +
Windows export exit 0. PCK audio byte-search re-run on the fresh
export: `audio/voice/go.ogg`, `audio/voice/press_go.ogg`,
`audio/music/hub_pad.ogg`, `audio/music/station_pad.ogg`,
`audio/sfx/bonk.ogg`, `audio/sfx/tick.ogg`,
`audio/voice/egg_found.ogg` all present. No shipped audio changed in
R1, so prior loudnorm measurements stand. Delta re-review round 2:
PASS, F1–F4 closed (see `review.md`).
