# Phase 3 — Dad ear-pick hard gate — Verdict Sheet

- **Track:** `20261214-audio-production` (Audio production: full Kokoro voice core lines, jsfxr SFX spike, ACE-Step music spike, ffmpeg loudnorm + generation log)
- **Phase:** 3 — Dad ear-pick hard gate (AC-6)
- **Date recorded:** 2026-12-14
- **Branch:** `t3/audio-production-phase3-gate`
- **Base:** `f96d638` (Phase 2 checkpoint `e2616a5` + state commit)
- **Result:** **blocked** — awaiting dad listen-and-pick verdicts (hard human gate)

Nothing in Phases 1–2 was listened to by an agent; all quality
statements so far are measurements (LUFS/true-peak/duration) and
code/test evidence. Per spec FR-7/AC-6 and the track hard gate, this
track **stops here** until dad listens and records verdicts below.
Unlistened audio is not accepted audio.

## How to listen

Exported build (already built and verified in Phase 2; regenerable
any time with the Phase 2 export command):

- `C:\Users\Ansyar\.t3\worktrees\dino-yard-hub\t3-378dd53d-27374b42cc4ae6ea\builds\dino-yard-hub.exe`
  (with `dino-yard-hub.pck` beside it — keep them together)

Play the hub (music pad, door wiggle + door-name voices) and the
program station (press-GO line on entry, card-cycle tick, GO chime +
voice, bonk SFX + voice, egg celebration). Individual files can also
be played directly from `audio/voice/`, `audio/sfx/`, `audio/music/`
under the same worktree. Full per-file provenance, texts, and
measured levels: `audio/generation-log.md`.

## Verdicts needed from dad

Mark each row: **accept** / **reject — regenerate** / **reject —
fallback**. Overall loudness-comfort verdict at the end.

### Voice lines (`audio/voice/`, Kokoro `af_heart` @ 0.9, one voice)

| Asset | Text | Verdict |
| --- | --- | --- |
| `pick_a_card.ogg` | "Pick a card." | ☐ accept ☐ regenerate ☐ fallback |
| `press_go.ogg` | "Press go when you are ready." (regenerated 2026-12-14; input lowercased so Kokoro says the word GO, `ɡˌO`) | ☑ reject — regenerate (dad, 2026-12-14, via control tower): "the press go sound, spell the GO (G-O). it should say the word GO" — regenerated; ☑ **accept** on re-pick (dad, 2026-12-14): "the regenerated sound is good" |
| `go.ogg` | "Go!" | ☐ accept ☐ regenerate ☐ fallback |
| `bonk.ogg` | "Bonk! A silly bump. Let's try a different card." | ☐ accept ☐ regenerate ☐ fallback |
| `egg_found.ogg` | "You found the egg! Hooray!" | ☐ accept ☐ regenerate ☐ fallback |
| `next_lesson.ogg` | "You unlocked the next lesson!" | ☐ accept ☐ regenerate ☐ fallback |
| `lesson_one.ogg` | "Lesson one. Walk to the egg." | ☐ accept ☐ regenerate ☐ fallback |
| `lesson_two.ogg` | "Lesson two. Walk, then turn right." | ☐ accept ☐ regenerate ☐ fallback |
| `lesson_three.ogg` | "Lesson three. Jump over the log!" | ☐ accept ☐ regenerate ☐ fallback |
| `door_program.ogg` | "Program." | ☐ accept ☐ regenerate ☐ fallback |
| `door_trucks.ogg` | "Trucks." | ☐ accept ☐ regenerate ☐ fallback |
| `door_space.ogg` | "Space." | ☐ accept ☐ regenerate ☐ fallback |
| `door_farm.ogg` | "Farm." | ☐ accept ☐ regenerate ☐ fallback |
| `door_drive.ogg` | "Drive." | ☐ accept ☐ regenerate ☐ fallback |

Voice overall (warmth/intelligibility right for a 3-year-old?
): ☐ good as-is ☐ try another voice ☐ other: ______

### SFX (`audio/sfx/`; tick is jsfxr-generated, the rest ffmpeg-synth fallbacks — see generation log)

| Asset | Sound | Verdict |
| --- | --- | --- |
| `bonk.ogg` | silly-bump thump | ☐ accept ☐ regenerate ☐ fallback |
| `hop.ogg` | hop blip (shipped; wiring waits for RM-6) | ☐ accept ☐ regenerate ☐ fallback |
| `egg.ogg` | egg crackle | ☐ accept ☐ regenerate ☐ fallback |
| `chime.ogg` | success chime | ☐ accept ☐ regenerate ☐ fallback |
| `wiggle.ogg` | door wiggle | ☐ accept ☐ regenerate ☐ fallback |
| `tick.ogg` | card tick (jsfxr accept) | ☐ accept ☐ regenerate ☐ fallback |

### Music (`audio/music/`, procedural-pad fallback — ACE-Step was unavailable; see generation log)

| Asset | Loop | Verdict |
| --- | --- | --- |
| `hub_pad.ogg` | 64 s hub pad (C–Am–F–G) | ☐ accept ☐ regenerate ☐ fallback |
| `station_pad.ogg` | 64 s station pad (F–C–Dm–Bb) | ☐ accept ☐ regenerate ☐ fallback |

Music mood overall (gentle/calm enough? loop seam audible?): ☐ good ☐ too much ☐ too little ☐ other: ______

### Loudness comfort (all assets measured −18 LUFS voice/SFX, −24 LUFS music, TP ≤ −1 dBTP)

- Overall level comfortable for a small child at normal volume? ☐ yes ☐ too loud ☐ too quiet
- Any harsh/buzzy/piercing sounds? ☐ none heard ☐ list assets: ______
- Voice words clear over the music bed? ☐ yes ☐ no — adjust bus defaults

### Overall gate

- ☐ **PASS** — AC-6 satisfied; track may proceed to integrated verification, review, and PR.
- ☐ **PASS with listed rejects** — regenerate/fallback the marked rows within the fix allowance, then re-pick only those.
- ☐ **FAIL** — notes: ______

Notes: 2026-12-14 — dad verdicts recorded for `press_go.ogg` only:
regenerate ("the press go sound, spell the GO (G-O). it should say
the word GO"), regenerated same day, then accept on re-pick ("the
regenerated sound is good") — see voice table and
`audio/generation-log.md`. All other rows (13 voice lines, 6 SFX,
2 music pads), loudness-comfort questions, and the overall gate
remain outstanding. Gate remains blocked.

## After dad records verdicts

Rejects are regenerated or fallen back within the fix allowance
(single Phase 3 rework round), recording the outcome in this file.
Only then does the track continue: integrated verification →
doc sync → conductor-review → PR. Dad-recorded voice lines remain
out of scope (follow-up RM-16).

## Deviations

- None yet — this phase is the human gate itself; no agent-command
  verification exists for AC-6 (workflow manual exception: dad
  listen-and-pick / playtest).
