# Spike: Nano Banana spectrogram SFX via Antigravity — Specification

> Requirements are stable. Once an `FR`, `NFR`, or `AC` ID is approved, do not
> renumber it. If a requirement is removed, mark it `Withdrawn` instead of
> deleting it.

## Overview

Test whether Nano Banana 3 (Google's Gemini image model, reached here via the
Antigravity provider in T3 Code) can produce useful kid-game sound effects by
drawing spectrograms that are converted back to WAV. Four candidate sounds are
generated, converted, loudness-normalized, and taken to a dad ear gate for a
keep/drop verdict per sound. This is a spike: its deliverable is assets plus a
verdict, not game wiring.

## Problem / Motivation

RM-9 (audio production) uses jsfxr for SFX. jsfxr excels at blips and bonks but
cannot make organic/textural sounds (crackling eggshell, birdsong). Spectrogram
painting couples a promptable image model with a well-known conversion (inverse
STFT / Griffin–Lim), which may cover those organic sounds cheaply. Without a
dated, evidence-backed spike, the technique stays a viral curiosity instead of
a decided yes/no for this project's SFX toolbox.

## Goals & Success Metrics

- **Goal:** Produce 4 playable candidate SFX WAVs from Nano Banana spectrograms
  and record a dad keep/drop verdict for each.
- **Metric:** 4 WAVs generated + loudnormed with archived spectrogram PNGs and
  a complete generation log; verdict sheet (AC-4) filled with keep/drop per
  sound. A "drop all" outcome with evidence still counts as spike success.

## Scope

### In Scope

- Generate 4 spectrogram images via Antigravity (Gemini 4 Hydrogen, Nano
  Banana integrated) in T3 Code: egg-hatch crackle, silly bonk, happy arpeggio
  ding, dawn birdsong. Prompts describe shapes (lines, chirps, durations),
  not sounds.
- Convert each spectrogram PNG to WAV locally (invert colormap/frequency
  scale, Fast Griffin–Lim phase rebuild); ffmpeg loudnorm + peak ceiling.
- Archive WAVs under `assets/audio/sfx/spike-nanobanana/`, spectrogram PNGs
  alongside, and a generation log (prompt, model, date, conversion settings)
  appended to `docs/audio-generation-log.md` (created if RM-9 has not yet).
- Dad ear gate: listen to all 4, record keep/drop + notes in the Phase 2
  verdict sheet. Keepers are noted as wiring candidates for RM-9/follow-up.

### Out of Scope

- Wiring sounds into scenes, buses, or code (RM-9 / follow-up owns wiring).
- Voice lines and music (RM-9 owns both).
- API automation, API keys, or paid generation pipelines; generation happens
  through Antigravity in T3 Code.
- Sprite-sheet-plus-spectrogram combined generation.

## Functional Requirements

| ID | Requirement | Priority |
| --- | --- | --- |
| FR-1 | Four spectrogram PNGs are generated via Antigravity/Nano Banana (egg-hatch crackle, silly bonk, happy arpeggio, dawn birdsong), each prompted with shape descriptions | must |
| FR-2 | Each PNG is converted to a playable WAV (phase rebuilt, duration and top-frequency recorded) | must |
| FR-3 | Each WAV is loudnormed with ffmpeg to the gentle project target; no clipping | must |
| FR-4 | Generation log records prompt, model, date, and conversion settings for every sound | must |
| FR-5 | Dad listens to all four WAVs and records a keep/drop verdict with a one-line note per sound | must |

## Non-Functional Requirements

| ID | Requirement |
| --- | --- |
| NFR-1 | No secrets committed; no API keys anywhere in the repo (Antigravity generation only) |
| NFR-2 | Conversion is a local, re-runnable script committed under `tools/`; re-running it on the archived PNGs reproduces equivalent WAVs |
| NFR-3 | Google-generated content provenance is logged (model + date + prompt); no ownership/copyright claim is made over purely generated output |
| NFR-4 | Full workflow verify chain stays green; no production GDScript changes in this spike |

## Acceptance Criteria

| ID | Criterion | Verifies |
| --- | --- | --- |
| AC-1 | 4 spectrogram PNGs exist under `assets/audio/sfx/spike-nanobanana/` matching the four named sounds | FR-1 |
| AC-2 | 4 playable WAVs exist beside them; each opens in ffmpeg/ffprobe with sane duration (0.3–20 s) | FR-2 |
| AC-3 | Loudnorm report per WAV shows no clipping; peaks ≤ −1 dBTP | FR-3 |
| AC-4 | Generation log lists prompt/model/date/settings for all 4 sounds | FR-4 |
| AC-5 | Verdict sheet records dad keep/drop + note for each of the 4 sounds (hard human gate) | FR-5 |

## Edge Cases

- Antigravity image generation unavailable or refuses: record the failure with
  evidence and finish the spike as blocked — do not silently substitute another
  generator.
- Converted audio is metallic/unusable: keep the WAV anyway, verdict = drop,
  note the artifact; the spike's job is the attempt plus evidence.
- A PNG generates at unexpected size/scale: record actual axes in the log and
  convert with matched settings; do not redraw by hand.

## Dependencies

- **Tracks:** none (runs parallel to RM-6/RM-9; verdict ideally lands before
  RM-9's ear gate so keepers can join its comparison set)
- **External:** Antigravity provider in T3 Code (Gemini 4 Hydrogen); ffmpeg
  (already in toolchain); Python conversion stack (numpy/scipy; librosa if
  available, else a small self-contained Griffin–Lim implementation)

## Open Questions & Assumptions

- **Assumption:** Antigravity's Gemini 4 Hydrogen session can generate images
  (Nano Banana 3) directly in T3 Code, per user direction. If the thread finds
  no image-generation capability there, it escalates blocked with evidence.
- **Assumption:** Gentle project loudness target = RM-9's (loudnorm to roughly
  −16 LUFS integrated with −1 dBTP ceiling for short SFX); exact figure is
  recorded in the generation log.

## References

- Roadmap item RM-17; user direction 2026-12-14 ("lets have a spike track")
- spectrogramtoaudio.com — browser conversion workflow this spike replicates locally
- Sonic Field, "Drawing spectrograms and sound together with Nano Banana 3" (2026-12-10)
