# Audio generation log

Per-file provenance for every shipped Phase 1 asset (track
`20261214-audio-production`, Phase 1, 2026-12-14). Regeneration
scripts (committed under `tools/`):

- `tools/audio_generate_voice.py` — Kokoro core voice lines
- `tools/audio_make_sfx.py` — SFX spike set (jsfxr accept + ffmpeg synth)
- `tools/audio_make_music.py` — procedural music pads (hub/station loops)
- `tools/audio_loudnorm.py` — trim + two-pass loudnorm to shipped Ogg

Raw WAV renders are kept under `.conductor/evidence/` (gitignored)
and are not shipped (NFR-5). Shipped files are mono libvorbis Ogg.

## Shared processing (all assets)

- Trim: `silenceremove` start/end at -50 dB (0.05 s), then mono.
- Loudnorm target: integrated **-18 LUFS**, true-peak cap **-1 dBTP**
  (tech-stack gentle levels; cap wins when both cannot hold).
  Two-pass ffmpeg loudnorm (`linear=true`, LRA 11) for assets at or
  above the BS.1770 400 ms gating block; RMS-based gain (LUFS ≈ RMS
  dBFS) peak-capped for the three sub-400 ms SFX, whose gated LUFS
  is undefined — their LUFS below is the 2 s-padded reading,
  labelled approximate, with RMS/peak recorded alongside.
- Encoder: ffmpeg 8.1.1 (`libvorbis`, `-q:a 4`).
- Voice sample rate 24000 Hz (Kokoro native); SFX 44100 Hz.

## Voice lines (FR-1)

Common parameters: model `hexgrad/Kokoro-82M` (**Apache-2.0**,
voices from the same repo), `kokoro` 0.7.16 + `misaki` 0.7.4
(Apache-2.0) + `phonemizer` 3.6.0 + espeak-ng 1.52.0 (G2P backend
only, no espeak audio shipped) + spaCy 3.8.21 / en_core_web_sm 3.8.0,
torch 2.10.0+cpu, Python 3.13.5, CPU device, lang `a` (en-US),
voice **`af_heart`** (one voice for the whole set), speed **0.9**.
Decision for every line: **accept** (Kokoro generation; dad ear-pick
is the Phase 3 gate). Line texts derive from game strings:
card-cycle/GO prompts and boards (`scripts/program_station.gd`),
the bonk bump (`scripts/program_executor.gd`), egg celebration and
`unlock_next` (station), lesson signs 1–3
(`scripts/program_lessons.gd`), and the five `SIGN_WORDS`
(`scripts/hub_door.gd`). Copy avoids `HubDoor.BANNED_WORDS`.

| Asset (`audio/voice/`) | Text (source) | Final LUFS | Final TP dBTP | Dur s |
| --- | --- | --- | --- | --- |
| pick_a_card.ogg | "Pick a card." (card-cycle prompt) | -18.16 | -4.28 | 0.824 |
| press_go.ogg | "Press go when you are ready." (GO prompt; lowercase input — see regeneration note) | -18.13 | -3.83 | 1.505 |
| go.ogg | "Go!" (GO board) | -18.10 | -5.18 | 0.530 |
| bonk.ogg | "Bonk! A silly bump. Let's try a different card." (bonk bump) | -18.79 | -1.19 | 2.894 |
| egg_found.ogg | "You found the egg! Hooray!" (egg celebration) | -18.07 | -3.55 | 1.482 |
| next_lesson.ogg | "You unlocked the next lesson!" (unlock_next) | -18.11 | -1.96 | 1.548 |
| lesson_one.ogg | "Lesson one. Walk to the egg." (lesson 1) | -18.17 | -2.72 | 1.863 |
| lesson_two.ogg | "Lesson two. Walk, then turn right." (lesson 2) | -18.11 | -2.27 | 2.338 |
| lesson_three.ogg | "Lesson three. Jump over the log!" (lesson 3) | -18.14 | -2.26 | 2.077 |
| door_program.ogg | "Program." (`SIGN_WORDS: PROGRAM`) | -18.04 | -5.29 | 0.761 |
| door_trucks.ogg | "Trucks." (`SIGN_WORDS: TRUCKS`) | -18.20 | -4.85 | 0.677 |
| door_space.ogg | "Space." (`SIGN_WORDS: SPACE`) | -18.13 | -5.26 | 0.735 |
| door_farm.ogg | "Farm." (`SIGN_WORDS: FARM`) | -18.16 | -1.99 | 0.636 |
| door_drive.ogg | "Drive." (`SIGN_WORDS: DRIVE`) | -18.15 | -5.59 | 0.690 |

Shipped durations are after silence trim; raw Kokoro renders were
0.53–3.63 s per line (see `tools/audio_generate_voice.py` output
records in the Phase 1 evidence). No asset exceeds the -1 dBTP cap.

**Regeneration (Phase 3 gate fix, 2026-12-14):** `press_go.ogg` was
regenerated after dad's ear-pick verdict — "the press go sound,
spell the GO (G-O). it should say the word GO". Root cause: misaki
phonemizes all-caps `GO` as `dʒiˈO` (the letters G-O); lowercase
`go` yields `ɡˌO` (the word). Input text changed to "Press go when
you are ready." (`tools/audio_generate_voice.py --only press_go`),
same Kokoro-82M / `af_heart` @ 0.9 / CPU, re-loudnormed with
`tools/audio_loudnorm.py` to the same targets (final -18.13 LUFS,
TP -3.83 dBTP, 1.505 s; pipeline phonemes
`pɹˈɛs ɡˌO wˌʌn ju ɑɹ ɹˈɛdi.`). Dad re-pick 2026-12-14: **accept**
— "the regenerated sound is good". No other line changed.

## SFX set (FR-2)

### jsfxr spike (bounded attempt, this phase)

jsfxr 1.4.1 (npm, Unlicense) via node v24.22.2; one candidate per
relevant preset generated into `.conductor/evidence/jsfxr-probe/`
and measured (44.1 kHz, 8-bit mono WAV):

| Preset (candidate for) | Dur s | Peak | Crest dB | Reading |
| --- | --- | --- | --- | --- |
| hitHurt (bonk) | 0.163 | 0.453 | 12.7 | zap timbre, not a low thump |
| jump (hop) | 0.429 | 0.367 | 3.3 | constant-level square sweep, buzzy |
| pickupCoin (chime) | 0.236 | 1.000 | 14.2 | full-scale square two-note |
| powerUp / tone | 0.074 / 1.000 | 0.297 / 1.000 | 2.5 / 7.9 | harsh full-level blips |
| blipSelect | 0.107 | 0.477 | 6.8 | usable blip, wrong job (not a tick) |
| click (tick) | 0.227 | 0.234 | 25.9 | short transient, usable tick |

### Per-sound decisions

All shipped SFX are < 1 s, mono, loudnormed as above.
ffmpeg-synth masters are procedural (sine/noise recipes in
`tools/audio_make_sfx.py`), generated locally with ffmpeg 8.1.1 —
no third-party samples. jsfxr output is Unlicense.

| Asset (`audio/sfx/`) | Decision | Method / recipe | Final LUFS | Final TP dBTP | Dur s | Licence |
| --- | --- | --- | --- | --- | --- | --- |
| bonk.ogg | fallback | ffmpeg synth: low sine thump, pitch 220→90 Hz, 0.28 s (jsfxr hitHurt zap rejected: wrong timbre for a soft bump) | -22.82* (RMS -17.95) | -8.43 | 0.280 | procedural synth |
| hop.ogg | fallback | ffmpeg synth: rising sine blip 300→700 Hz, 0.22 s (jsfxr jump rejected: crest 3.3 dB square buzz) | -22.21* (RMS -17.90) | -11.89 | 0.220 | procedural synth |
| egg.ogg | fallback | ffmpeg synth: highpass-filtered noise crackle, tremolo-chopped, 0.45 s (no jsfxr preset resembles a crackle) | -18.35 | -6.85 | 0.450 | procedural synth |
| chime.ogg | fallback | ffmpeg synth: two-note sine bell G5→C6, 0.9 s (jsfxr pickupCoin rejected: full-scale square) | -17.90 | -6.25 | 0.900 | procedural synth |
| wiggle.ogg | fallback | ffmpeg synth: FM-warbled sine sweep, 0.6 s (jsfxr tone rejected: 1.0 s full-scale square) | -17.79 | -12.14 | 0.600 | procedural synth |
| tick.ogg | **accept** | jsfxr 1.4.1 `click` preset, captured params (embedded in `tools/audio_make_sfx.py`) replayed deterministically via `sfxr.toWave` under node | -29.51* (RMS -26.62) | -1.84 | 0.197 | jsfxr Unlicense |

\* Sub-400 ms assets: LUFS gating undefined; value is the
2 s-padded BS.1770 reading (approximate). Gain was set by RMS
(≈ -18 dBFS RMS for bonk/hop) under the true-peak cap; tick is
peak-capped (a sparse click cannot reach -18 LUFS gated without
exceeding -1 dBTP, so the cap wins per spec and actuals are
recorded). No shipped asset exceeds -1 dBTP.

## Music loops (FR-3, Phase 2)

### ACE-Step spike (bounded probe, this phase)

Probed before generating: `comfy --json cloud whoami` reported
`signed_in: false`; `comfy --json model search --text ace` failed
with `server_not_running` (connection refused at 127.0.0.1:8188 —
no local ComfyUI server running); `comfy --json nodes search ace`
returned no ACE nodes from the cached catalog, and the cached
audio-node listing (`nodes ls --produces AUDIO`) showed no ACE-Step
nodes. Standing up a server plus installing the ACE-Step node pack
and multi-GB checkpoint was out of bounds for the spike, so the
brief's procedural fallback shipped instead: decision
**fallback** for both loops. Probe artifacts are kept unshipped
under `.conductor/evidence/` (`ace-nodes-search.json`,
`ace-audio-nodes.json`, `music-raw/`).

### Procedural pads

Synth: `tools/audio_make_music.py` (committed in R1.T4 from the
evidence-only `music_make_pad.py` probe; algorithm/params identical,
numpy 2.4.2, Python 3.13.5). Each pad is a 64 s stereo 44.1 kHz loop: four 16 s
chords with 4 s raised-cosine crossfades, segment envelopes placed
on circular time so the loop seam crossfades exactly like the
interior boundaries (complementary raised cosines sum to unity).
Tones are sine fundamentals plus low 2nd (0.22) / 3rd (0.07)
harmonics; the right channel is detuned +0.18% for width. Raw WAV
peak before loudnorm: 3.3761 linear (normalized to 0.6 peak on
render).

- `audio/music/hub_pad.ogg` — C–Am–F–G gentle hub loop.
  Raw: `.conductor/evidence/music-raw/hub_pad-raw.wav`.
- `audio/music/station_pad.ogg` — F–C–Dm–Bb station variant (same
  generator, different chord set).
  Raw: `.conductor/evidence/music-raw/station_pad-raw.wav`.

Loudnorm (documented direct two-pass ffmpeg; `tools/audio_loudnorm.py`
targets -18 LUFS with silence trim and is deliberately not reused —
trimming would break the loop seam). Target: integrated
**-24 LUFS**, true-peak cap **-1 dBTP**, kept stereo (no mono fold —
a stereo pad decorrelates at the seam), libvorbis `-q:a 4`.

Pass 1 (measurement, both files use `print_format=json`):

```
ffmpeg -hide_banner -i <raw.wav> -vn -af loudnorm=I=-24:TP=-1:LRA=11:print_format=json -f null -
```

| File | input_i | input_tp | input_lra | input_thresh | target_offset |
| --- | --- | --- | --- | --- | --- |
| hub_pad-raw.wav | -11.82 | -4.44 | 1.30 | -21.82 | 0.11 |
| station_pad-raw.wav | -11.89 | -4.44 | 1.50 | -21.89 | -0.08 |

Pass 2 (apply measured values, `linear=true`):

```
ffmpeg -hide_banner -y -i .conductor/evidence/music-raw/hub_pad-raw.wav -vn -af "loudnorm=I=-24:TP=-1:LRA=11:measured_I=-11.82:measured_LRA=1.30:measured_TP=-4.44:measured_thresh=-21.82:offset=0.11:linear=true" -c:a libvorbis -q:a 4 audio/music/hub_pad.ogg
ffmpeg -hide_banner -y -i .conductor/evidence/music-raw/station_pad-raw.wav -vn -af "loudnorm=I=-24:TP=-1:LRA=11:measured_I=-11.89:measured_LRA=1.50:measured_TP=-4.44:measured_thresh=-21.89:offset=-0.08:linear=true" -c:a libvorbis -q:a 4 audio/music/station_pad.ogg
```

Shipped measurements (fresh loudnorm analysis of the Ogg files):

| Asset (`audio/music/`) | Decision | Final LUFS | Final TP dBTP | LRA | Dur s | Licence |
| --- | --- | --- | --- | --- | --- | --- |
| hub_pad.ogg | fallback (ACE unavailable) | -23.99 | -16.32 | 1.30 | 64.0 | procedural synth |
| station_pad.ogg | fallback (ACE unavailable) | -24.00 | -16.32 | 1.50 | 64.0 | procedural synth |

Both sit on the -24 LUFS ambience/music-bed target with true peak
far under the -1 dBTP cap. Godot loops the whole file
(`AudioBuses.make_looping` enables whole-file looping on a
duplicate; Ogg Vorbis streams loop via `loop`/`loop_offset`).

## Tooling notes

- Kokoro install (bounded): `pip install kokoro==0.7.16` pins
  `numpy==1.26.4`, which has no CPython 3.13 wheel and fails to
  build, so the package was installed `--no-deps` into a
  `--system-site-packages` venv and its runtime deps were added at
  CPython 3.13-compatible versions (details in verification
  phase-1.md). Generation is local Kokoro-82M on CPU throughout;
  no substitute TTS was used (NFR-2).
- Loudnorm short-asset handling: ffmpeg loudnorm reports
  `input_i=-inf` below the 400 ms gate; `audio_loudnorm.py` falls
  back to RMS gain capped by peak headroom and records the padded
  reading as approximate.
- jsfxr reproducibility (R1.T4): the shipped tick is jsfxr-generated
  (see `tools/audio_make_sfx.py`). On a clean clone, install the
  pinned package with `npm install jsfxr@1.4.1` into
  `.conductor/evidence/jsfxr-probe/` (gitignored discovery path), or
  set `JSFXR_DIR` to an existing jsfxr package directory containing
  `sfxr.mjs` (Node.js required). Without either, `audio_make_sfx.py`
  falls back to a synth click and says so in its JSON record.
