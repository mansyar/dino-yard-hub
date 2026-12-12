# Dino Yard Hub — Product Guidelines

## Voice & Tone

- Two warm grown-up voices: Dad's real recorded voice (home language) + a calm generated narrator (slow, short, simple sentences; matches Dad's language where capable, else English). Never a shrill mascot voice.
- **Banned words** in signs and voices: *wrong, fail, game over, hurry, try harder*. Mistakes are a silly bump + "Oops! Try again." Praise is specific ("You turned left at the tree!").
- On-screen words are always **English** (WALK / TURN LEFT / TURN RIGHT / JUMP / GO) — the early-reading layer. Dad's narration carries meaning for the pre-reader.

## UX Principles

- Child input = **one stick + one button, period**. Cursor cycles card slots; one press chooses. Keyboard is Dad's-only and the gamepad can never quit/reach settings.
- Co-play pacing is **"I do, we do, you do"** for every new concept; every game also works solo.
- Planning happens from a **whole-path view**; GO uses a gentle follow camera (dino + next tiles in frame, card glows as it runs), then returns to the wide view. No fail states, no pressure timers, no punishing scores — debug by editing cards.
- The child picks near/far eggs (agency within adaptive difficulty). Every session ends with the **sunset goodbye ritual**, whatever was solved.

## Accessibility

- Parent-panel settings (keyboard-only, built in v1): remap the action button; swap stick axes; volume cap; voice on/off; gentle-glow toggle (steady highlight instead of pulsing — no strobe/flash anywhere).
- Redundant coding: every action = word + picture icon + consistent colour. Chunky rounded bold typeface for all child-facing words (Fredoka SemiBold/Bold, OFL — picked in the first track, `20261212-bootstrap-godot-project`, 2026-12-12; project default font, licence text kept in `assets/fonts/OFL.txt`).
- Audio-safe for children: conservative peaks, no sudden transients or harsh buzzes, success tones that ascend; tested at maximum device volume.

## Design System & Components

- Toy-like chunky low-poly world from Polyfork assets at real-metre scale, built large around a ~7.7 m T. rex; saturated friendly colours, clear silhouettes at desk distance.
- Reusable component families: station doors/signs (picture + word), step-card tray + slots, 3D tile paths, nest/baby display, sunset lighting rig (day → sunset → sleep), parent panel.
- **Scenery tone: mild adventure drama** — distant volcano/rumbles/darker corners allowed as backdrop only. Hard guardrails: nothing jumps out, no loud sudden sounds during planning, no peril/death framing, sunset always resolves calm. Parent panel toggles scenery/sound between *mild drama* and *pure cute*.

## Content & Terminology

- Fixed action vocabulary everywhere (hub signs, cards, voice prompts): WALK, TURN LEFT, TURN RIGHT, JUMP, GO. No synonyms taught to the child. Sentences short enough to repeat aloud.

## Platform Conventions

- Windows desktop, borderless fullscreen expected; gamepad-first for the child, keyboard-only for the parent; local save only.

## Internationalisation

- None in v1 (recorded decision): English signs fixed, Dad/generated voice in Dad's home language. A language toggle is a post-v1 candidate.

## Legal, Privacy & Compliance

- No accounts, telemetry, ads, or child-data collection of any kind. Never record/clone a child's voice.
- Parent-panel credits page: Polyfork asset credits (CC BY line) + AI-audio disclosure + generation log reference.

## Open Questions & Assumptions

- Follow-camera framing during turns is the top UX risk — verified in dad+son playtests, fixed by framing/framing-speed tweaks before any redesign.
- Chunky font: Fredoka SemiBold/Bold (OFL) decided in the first track (2026-12-12); desk-size legibility of the actual signs is confirmed at dad+son playtest time. Dad's home language recorded at audio-production time, not in repo docs.
