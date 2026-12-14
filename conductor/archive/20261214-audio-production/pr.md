## Summary

First shipped audio for the game: 14 Kokoro voice lines, 6 SFX, and 2 gentle music pads, all ffmpeg-loudnormed to child-comfort levels (−18 LUFS voice/SFX, −24 LUFS music, true-peak cap −1 dBTP) with a committed per-asset generation log. Audio plays through new Master/Music/SFX/Voice Godot buses with fixed gentle defaults, wired into hub door names/locked-door wiggle and the program station (card tick, GO chime+voice, bonk, egg celebration). The dad ear-pick gate passed, including one regenerated `press_go` line (GO now pronounced as the word).

## Track

- **ID:** `20261214-audio-production`
- **Type:** `chore`
- **Spec:** [`conductor/archive/20261214-audio-production/spec.md`](conductor/archive/20261214-audio-production/spec.md)
- **Plan:** [`conductor/archive/20261214-audio-production/plan.md`](conductor/archive/20261214-audio-production/plan.md)
- **Review:** [`conductor/archive/20261214-audio-production/review.md`](conductor/archive/20261214-audio-production/review.md)

## What happened

| Phase | Goal | Result | Checkpoint | Notes |
| --- | --- | --- | --- | --- |
| 1: Voice and SFX production pipeline | Kokoro core lines + jsfxr/fallback SFX set, loudnormed with generation log | verified | `206250d` | Kokoro installed locally (numpy pin workaround, same engine); jsfxr accepted only for tick, five recorded ffmpeg-synth fallbacks |
| 2: Music, buses, and event wiring | Music loop, gentle buses, hub/station event wiring, export proof | verified | `e2616a5` | ACE-Step unavailable → procedural pads per FR-3 fallback; baby hop unwired (RM-6 not on base) |
| 3: Dad ear-pick hard gate | AC-6 listen-and-pick on the exported build | verified | `a952382` | `press_go` regenerated once (word GO), re-accepted; dad: "i have listened to all. all are good" |
| R1: Review fixes | Resolve F1–F4 from review round 1 | verified | `a885e65` | Step-0 bonk sequencing, loudnorm true-peak hard cap, bus-on-reuse, committed music generator + jsfxr docs |

## Requirements

- [x] `FR-1` — Kokoro core voice lines under `res://audio/voice/` (test: `verification/phase-1.md`)
- [x] `FR-2` — Core SFX set with recorded jsfxr-accept/fallback decisions (test: `verification/phase-1.md`)
- [x] `FR-3` — Gentle hub music loop (procedural fallback recorded) (test: `tests/test_audio_buses.gd`)
- [x] `FR-4` — Every shipped asset loudnormed, true peaks capped, measurements recorded (test: `verification/phase-1.md`, `audio/generation-log.md`)
- [x] `FR-5` — Committed generation log covering every asset (test: `audio/generation-log.md`)
- [x] `FR-6` — Gentle-default buses; hub/station events play through them (test: `tests/test_audio_wiring.gd`)
- [x] `FR-7` — Dad ear-pick gate recorded; reject regenerated and re-accepted (test: `verification/phase-3.md`)
- [x] `NFR-1` — Local/offline production; no secrets committed
- [x] `NFR-2` — Kokoro used (local install); no silent TTS substitution
- [x] `NFR-3` — Lint/format clean; coverage 86.2% ≥ 80% gate
- [x] `NFR-4` — Exported Windows build PCK contains all audio (smoke-checked)
- [x] `NFR-5` — Shipped assets are short mono Ogg one-shots/loops; raw masters not shipped
- [x] `AC-1`…`AC-7` — all covered (see `review.md` requirements matrix)

## Verification

| Layer | Command | Result | Evidence |
| --- | --- | --- | --- |
| unit | `gd-tools test --coverage --min 80` | pass (139 tests, 86.2% lines / 85.5% branches) | `conductor/archive/20261214-audio-production/verification/integrated.md` |
| lint | `gd-tools lint` | pass (clean) | `conductor/archive/20261214-audio-production/verification/phase-R1.md` |
| format | `gd-tools format --check` | pass (35 files) | `conductor/archive/20261214-audio-production/verification/phase-R1.md` |
| build | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | pass (exe + PCK audio smoke) | `conductor/archive/20261214-audio-production/verification/integrated.md` |
| human | dad ear-pick session | PASS | `conductor/archive/20261214-audio-production/verification/phase-3.md` |

## Review

- **Verdict:** `PASS`
- **Rounds:** 2
- **Fixed:** 4 findings (round 2 delta re-review PASS, F1–F4 closed)
- **Accepted/deferred:** 0 (see `review.md`)

## Deviations and risks

- ACE-Step unavailable in this environment → procedural-pad music shipped under the FR-3 recorded fallback; probe rationale in `audio/generation-log.md`.
- jsfxr spike accepted only the tick; five SFX use recorded ffmpeg-synth fallbacks per FR-2.
- Kokoro pip install required a `--no-deps` install with manually versioned CPython 3.13 dependencies (same local Kokoro-82M engine; no TTS substitution; documented in `verification/phase-1.md`).
- Sub-400 ms SFX use RMS-gain under the true-peak cap (gated LUFS undefined below 400 ms); actuals recorded, cap wins.
- Baby-hop SFX shipped but unwired: RM-6 nest persistence is not on this base (spec-conditional).

## Follow-ups

- RM-16 dad-recorded voice lines (roadmap).
- RM-8 parent-panel audio settings UI (roadmap).

## Rollback

```bash
# Merge commit
git revert --no-edit -m 1 <merge-commit>

# Squash commit
git revert --no-edit <squash-commit>
```

Reverting removes the audio assets, tools, buses, and wiring; previous silent behavior is restored. No migrations or feature flags involved.
