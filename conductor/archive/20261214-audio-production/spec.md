# Audio production: full Kokoro voice core lines, jsfxr SFX spike, ACE-Step music spike, ffmpeg loudnorm + generation log — Specification

> Requirements are stable. Once an `FR`, `NFR`, or `AC` ID is approved, do not
> renumber it. If a requirement is removed, mark it `Withdrawn` instead of
> deleting it.

## Overview

Produce the game's first shipped audio locally and offline: a full-Kokoro
voice core line set, a jsfxr-spiked SFX set with recorded fallbacks, one
gentle music loop from an ACE-Step spike (procedural fallback recorded),
with every asset ffmpeg-loudnormed to gentle child-comfort levels and a
committed generation log. Wire everything through Godot audio buses into the
hub and station, and gate acceptance on a dad listen-and-pick session.

## Problem / Motivation

The game is currently silent. Product risk #4 (voice production) is the
longest production pole: recording/generation plus ear review takes calendar
time no code track can compress. Starting the pipeline now de-risks every
later door (RM-10–RM-13) and the adaptive loop, and establishes the
generation-log discipline before asset counts grow.

## Goals & Success Metrics

- **Goal:** A small, complete, gentle audio set ships in the exported build
  and passes a dad ear-pick.
- **Metric:** Generation log covers every shipped asset; dad ear gate (AC-6)
  passes on voice quality, music mood, and loudness comfort.

## Scope

### In Scope

- Kokoro (full generated voice for now) core line set: ~10–15 short lines —
  station prompts (pick a card, press GO), silly bonk, egg celebration,
  next-lesson cue, hub door names.
- jsfxr SFX spike set: bonk, hop, egg crack/wiggle, success chime, door
  wiggle, card tick — each with a recorded ffmpeg-synth fallback where the
  jsfxr output is rejected or unavailable.
- ACE-Step music spike: one gentle hub loop (plus a soft station variant if
  feasible), with a recorded procedural-pad fallback.
- ffmpeg loudnorm on every shipped asset to gentle levels with capped true
  peaks; measurements recorded.
- Committed generation log: per asset — tool and version, prompt/params/seed,
  source text (voice), licence/attribution, loudnorm result, accept/fallback
  decision.
- Godot buses (Master/Music/SFX/Voice) with fixed gentle defaults; hub and
  station events wired (door wiggle, card cycle, GO, bonk, egg celebration).
- Dad ear gate: listen-and-pick session recorded as phase evidence.

### Out of Scope

- Dad-recorded voice lines (follow-up RM-16).
- Parent-panel volume/voice settings UI (RM-8; buses and defaults ship now).
- Adaptive/evolving music, per-door stingers beyond the core set.
- Baby-hop sound unless RM-6 has merged into this track's base before
  implementation (recorded assumption below).
- Sign-language audio description (RM-14).

## Functional Requirements

| ID | Requirement | Priority |
| --- | --- | --- |
| FR-1 | Kokoro generates the core line set (station prompts, GO, silly bonk, egg celebration, next-lesson cue, door names; ~10–15 lines) stored under `res://audio/voice/` | must |
| FR-2 | SFX set (bonk, hop, egg, success chime, door wiggle, card tick) produced via a jsfxr spike, each sound carrying an accept or recorded-fallback decision | must |
| FR-3 | One gentle music loop for the hub (soft station variant if feasible) from an ACE-Step spike, with a recorded procedural fallback if unavailable or rejected | must |
| FR-4 | Every shipped asset is ffmpeg-loudnormed to gentle child-comfort levels with capped true peaks; measurements are recorded in the log | must |
| FR-5 | A generation log is committed covering every shipped asset: tool/version, parameters/seed, source text, licence, loudnorm result, accept/fallback decision | must |
| FR-6 | Godot buses Master/Music/SFX/Voice exist with fixed gentle defaults; hub/station events (door wiggle, card cycle, GO, bonk, egg) play through them | must |
| FR-7 | Dad ear-pick gate: voice, music mood, and loudness comfort are accepted by ear; rejects are regenerated or fall back within the track's fix allowance | must |

## Non-Functional Requirements

| ID | Requirement |
| --- | --- |
| NFR-1 | All generation is local/offline; no secrets in the repo; API keys (if any tool needs one) stay environment-only |
| NFR-2 | If Kokoro is unavailable in the implementation environment, escalate as blocked with evidence — no silent substitution of a different TTS |
| NFR-3 | New GDScript passes the workflow gates (lint, format, coverage ≥ 80%) |
| NFR-4 | The exported Windows build contains and plays the audio (PCK packaging proven by smoke evidence, not assumed) |
| NFR-5 | Audio asset sizes stay sane for the exported build (no multi-minute raw masters shipped) |

## Acceptance Criteria

| ID | Criterion | Verifies |
| --- | --- | --- |
| AC-1 | Core Kokoro lines exist under `res://audio/voice/` with complete log entries | FR-1, FR-5 |
| AC-2 | Every core SFX exists with its jsfxr-accept or fallback decision recorded | FR-2, FR-5 |
| AC-3 | A gentle music loop exists (ACE-Step or recorded fallback) and loops cleanly in the hub | FR-3 |
| AC-4 | Loudnorm measurements are recorded for all shipped assets; none exceeds the true-peak cap | FR-4 |
| AC-5 | Buses exist with gentle defaults and the exported build plays wired event sounds (smoke evidence) | FR-6, NFR-4 |
| AC-6 | Dad ear gate recorded PASS (voice quality, music mood, loudness comfort) with any rejects handled | FR-7 |
| AC-7 | Workflow verify chain green including coverage ≥ 80% for new code | NFR-3 |

## Edge Cases

- Kokoro / jsfxr / ACE-Step unavailable locally: FR-2/FR-3 fall back as specified; Kokoro absence blocks with evidence (NFR-2).
- A generated asset reads harsh or frightening at desk distance: rejected at the ear gate, regenerated or fallen back — never shipped unlistened.
- Loudnorm target unreachable without distortion: lower the asset gain instead; peak cap always wins.
- Parallel RM-6 merge changes station/hub scripts: wire against the base as-is; baby-hop sound is out of scope unless RM-6 lands first (assumption below).

## Dependencies

- **Tracks:** `20261212-bootstrap-godot-project`, `20261212-retire-asset-risk`, `20261212-bounded-yard-hub`, `20261214-program-a-dino` (all complete and merged)
- **External:** Local Kokoro, jsfxr, ACE-Step and ffmpeg tooling (availability probed in Phase 1); no network services required

## Open Questions & Assumptions

- **Assumption:** Full Kokoro voice (no dad lines) is the v1 baseline per dad's direct decision on 2026-12-14; dad-recorded lines are tracked as RM-16.
- **Assumption:** If RM-6 (nest persistence) merges into `main` before this track's implementation reaches wiring, the baby-hop event is wired too; otherwise it is a post-merge follow-up, not a scope change.
- **Assumption:** Exact loudnorm targets are chosen in Phase 1 (gentle integrated loudness, true-peak cap) and recorded in the generation log; the ear gate (AC-6) is the arbiter.

## References

- `conductor/product.md` — voice production risk, hybrid audio assumption (superseded for v1 by full Kokoro, see Assumptions)
- `conductor/tech-stack.md` — local-first audio pipeline (Kokoro, ACE-Step, jsfxr, ffmpeg loudnorm)
- `conductor/roadmap.md` — RM-9 (and follow-up RM-16 captured from this track)
