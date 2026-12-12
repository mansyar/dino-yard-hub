# Conductor Roadmap

<!-- next-rm-id: 15 -->

> Planned and future work. The roadmap stores **intent** — ordering, priority,
> and dependencies — not live state. `conductor-status` joins every entry whose
> `track` column is filled to that track's real metadata and registry state, so
> this file never has to be kept in sync by hand. Reorder rows within a bucket
> to set sequence. The roadmap is forward-looking: when a track completes, the
> completion commit removes its row — there is no Done bucket. Abandoned tracks
> move to `Dropped` with an `abandoned after <track-id>` reason. Use
> `conductor-roadmap` to add, refine, promote, or drop items; do not hand-edit
> the `id` or `track` columns.

## Now

| id | title | type | priority | depends_on | track | origin |
| --- | --- | --- | --- | --- | --- | --- |
| RM-1 | Bootstrap Godot project: gd-tools init, Windows export preset, chunky font, verify chain green | chore | high | — | 20261212-bootstrap-godot-project | user |
| RM-2 | Retire asset risk: Polyfork manifest/placements loader, coordinate conversion, T. rex scale + walk-cycle decision | feature | high | RM-1 | — | user |

## Next

| id | title | type | priority | depends_on | track | origin |
| --- | --- | --- | --- | --- | --- | --- |
| RM-3 | Bounded yard hub: stick + one-button T. rex, station doors/word signs, locked future doors | feature | high | RM-2 | — | user |
| RM-4 | Program-a-Dino core loop: step cards/slots, GO run (glow + follow camera), turns/jump, silly-bump debug, handmade lessons | feature | high | RM-3 | — | user |
| RM-9 | Hybrid audio production: dad lines + Kokoro narration, jsfxr/generated SFX spike, ACE-Step music, ffmpeg loudnorm + generation log | chore | high | RM-4 | — | user |
| RM-5 | Adaptive endless egg hunts: near/far egg choice, clean-run ramp rules (playtest-tuned) | feature | medium | RM-4 | — | user |
| RM-6 | Nest persistence: baby hatching, `user://` JSON save, parent reset | feature | medium | RM-4 | — | user |
| RM-7 | Sunset ritual: parent-set 5/10/15 timer, dim-to-sleep goodbye | feature | medium | RM-6 | — | user |
| RM-8 | Parent panel: keyboard-only settings (remap, axes, volume/voice, glow, scenery, difficulty caps, credits) | feature | medium | RM-6 | — | user |

## Later

| id | title | type | priority | depends_on | track | origin |
| --- | --- | --- | --- | --- | --- | --- |
| RM-10 | Construction-vehicles station door | feature | low | RM-4 | — | user |
| RM-11 | Space base & satellites station door | feature | low | RM-4 | — | user |
| RM-12 | Farm animals station door | feature | low | RM-4 | — | user |
| RM-13 | Driving courses station door | feature | low | RM-4 | — | user |
| RM-14 | Sign-language toggle for child-facing words | feature | low | RM-9 | — | user |

## Dropped

| id | title | reason |
| --- | --- | --- |
