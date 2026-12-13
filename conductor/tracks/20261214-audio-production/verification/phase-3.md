# Phase 3 — Dad ear-pick hard gate — Verdict Sheet

- **Track:** `20261214-audio-production` (Audio production: full Kokoro voice core lines, jsfxr SFX spike, ACE-Step music spike, ffmpeg loudnorm + generation log)
- **Phase:** 3 — Dad ear-pick hard gate (AC-6)
- **Date recorded:** 2026-12-14
- **Branch:** `t3/audio-production-phase3-gate`
- **Base:** `f96d638` (Phase 2 checkpoint `e2616a5` + state commit)
- **Result:** **verified (PASS)** — dad listened to all assets and
  accepted them (AC-6); gate completed 2026-12-14

Nothing in Phases 1–2 was listened to by an agent; all quality
statements before this gate were measurements (LUFS/true-peak/
duration) and code/test evidence. Per spec FR-7/AC-6 and the track
hard gate, the track stopped here until dad listened and recorded
verdicts. One reject (`press_go.ogg`) was regenerated and accepted
on re-pick before dad's final all-assets verdict below.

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

## Dad verdicts (recorded 2026-12-14)

Mark each row: **accept** / **reject — regenerate** / **reject —
fallback**. Overall loudness-comfort verdict at the end.

### Voice lines (`audio/voice/`, Kokoro `af_heart` @ 0.9, one voice)

| Asset | Text | Verdict |
| --- | --- | --- |
| `pick_a_card.ogg` | "Pick a card." | ☑ accept (dad, 2026-12-14) |
| `press_go.ogg` | "Press go when you are ready." (regenerated 2026-12-14; input lowercased so Kokoro says the word GO, `ɡˌO`) | ☑ reject — regenerate (dad, 2026-12-14, via control tower): "the press go sound, spell the GO (G-O). it should say the word GO" — regenerated; ☑ **accept** on re-pick (dad, 2026-12-14): "the regenerated sound is good" |
| `go.ogg` | "Go!" | ☑ accept (dad, 2026-12-14) |
| `bonk.ogg` | "Bonk! A silly bump. Let's try a different card." | ☑ accept (dad, 2026-12-14) |
| `egg_found.ogg` | "You found the egg! Hooray!" | ☑ accept (dad, 2026-12-14) |
| `next_lesson.ogg` | "You unlocked the next lesson!" | ☑ accept (dad, 2026-12-14) |
| `lesson_one.ogg` | "Lesson one. Walk to the egg." | ☑ accept (dad, 2026-12-14) |
| `lesson_two.ogg` | "Lesson two. Walk, then turn right." | ☑ accept (dad, 2026-12-14) |
| `lesson_three.ogg` | "Lesson three. Jump over the log!" | ☑ accept (dad, 2026-12-14) |
| `door_program.ogg` | "Program." | ☑ accept (dad, 2026-12-14) |
| `door_trucks.ogg` | "Trucks." | ☑ accept (dad, 2026-12-14) |
| `door_space.ogg` | "Space." | ☑ accept (dad, 2026-12-14) |
| `door_farm.ogg` | "Farm." | ☑ accept (dad, 2026-12-14) |
| `door_drive.ogg` | "Drive." | ☑ accept (dad, 2026-12-14) |

Voice overall (warmth/intelligibility right for a 3-year-old?
): ☑ good as-is (dad, 2026-12-14) ☐ try another voice ☐ other: ______

### SFX (`audio/sfx/`; tick is jsfxr-generated, the rest ffmpeg-synth fallbacks — see generation log)

| Asset | Sound | Verdict |
| --- | --- | --- |
| `bonk.ogg` | silly-bump thump | ☑ accept (dad, 2026-12-14) |
| `hop.ogg` | hop blip (shipped; wiring waits for RM-6) | ☑ accept (dad, 2026-12-14) |
| `egg.ogg` | egg crackle | ☑ accept (dad, 2026-12-14) |
| `chime.ogg` | success chime | ☑ accept (dad, 2026-12-14) |
| `wiggle.ogg` | door wiggle | ☑ accept (dad, 2026-12-14) |
| `tick.ogg` | card tick (jsfxr accept) | ☑ accept (dad, 2026-12-14) |

### Music (`audio/music/`, procedural-pad fallback — ACE-Step was unavailable; see generation log)

| Asset | Loop | Verdict |
| --- | --- | --- |
| `hub_pad.ogg` | 64 s hub pad (C–Am–F–G) | ☑ accept (dad, 2026-12-14) |
| `station_pad.ogg` | 64 s station pad (F–C–Dm–Bb) | ☑ accept (dad, 2026-12-14) |

Music mood overall (gentle/calm enough? loop seam audible?): ☑ good (dad, 2026-12-14) ☐ too much ☐ too little ☐ other: ______

### Loudness comfort (all assets measured −18 LUFS voice/SFX, −24 LUFS music, TP ≤ −1 dBTP)

- Overall level comfortable for a small child at normal volume? ☑ yes (dad, 2026-12-14) ☐ too loud ☐ too quiet
- Any harsh/buzzy/piercing sounds? ☑ none heard ☐ list assets: ______
- Voice words clear over the music bed? ☑ yes ☐ no — adjust bus defaults

### Overall gate

- ☑ **PASS** — AC-6 satisfied; track may proceed to integrated verification, review, and PR.
- ☐ **PASS with listed rejects** — regenerate/fallback the marked rows within the fix allowance, then re-pick only those.
- ☐ **FAIL** — notes: ______

Notes: 2026-12-14 — dad first rejected `press_go.ogg` ("the press
go sound, spell the GO (G-O). it should say the word GO"); it was
regenerated (word GO) and accepted on re-pick ("the regenerated
sound is good"). Dad then listened to all remaining assets and
gave the final completing verdict (via control tower), recorded
verbatim: "i have listened to all. all are good" — accepted: the
other 13 voice lines, all 6 SFX, both music pads, voice overall,
music mood overall, and loudness comfort. AC-6 = PASS.

## After dad records verdicts

Rejects are regenerated or fallen back within the fix allowance
(single Phase 3 rework round), recording the outcome in this file.
Only then does the track continue: integrated verification →
doc sync → conductor-review → PR. Dad-recorded voice lines remain
out of scope (follow-up RM-16).

## Deviations

- Gate completed by dad listen-and-pick on 2026-12-14 (manual
  exception per workflow: dad voice picks by ear / playtest); no
  agent-command verification exists for AC-6. The single reject
  (`press_go.ogg`) was regenerated within the fix allowance and
  accepted on re-pick before the final PASS.
