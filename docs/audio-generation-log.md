# Audio Generation Log

Every generated sound in this project is logged here with its prompt, model,
date, conversion settings, and measured loudness, so any asset can be
reproduced or audited. No secrets or API keys are involved in any entry:
generation happens in-session (see each entry's model), conversion is the
local script `tools/spectrogram_to_audio.py`.

## 2026-12-14 — Track 20261214-nano-banana-sfx-spike (Phase 1)

Nano Banana spectrogram SFX spike. Four spectrogram images were generated
in-session by the Antigravity (Gemini 4 Hydrogen) `image-generator`
subagent (Nano Banana integrated image generation) using shape-only prompts
(zero sound words, zero text/axes/borders), archived losslessly as PNGs, and
converted locally to WAV with `tools/spectrogram_to_audio.py`:
luminance gated at the threshold (black background → exact silence), mel
frequency mapping (image top = 8000 Hz, bottom = 80 Hz), Fast Griffin–Lim
phase rebuild (scipy STFT/ISTFT, Hann, seed 42), 10 ms fade-in / 20 ms
fade-out, then ffmpeg two-pass loudnorm `I=-16:TP=-1.0:LRA=11` with a
post-pass true-peak check (peak ≤ −1.0 dBTP, no clipping).

**Model:** Antigravity Gemini 4 Hydrogen — Nano Banana integrated
image-generator
**Date:** 2026-12-14
**Provenance / license note (NFR-3):** Google-generated spike content; no
ownership/copyright claim is made over purely generated output.

Shared conversion settings for all four sounds below (per-sound
`duration_s` differs):

| Setting | Value |
| --- | --- |
| `sr` | 44100 |
| `n_fft` | 2048 |
| `hop_length` | 256 |
| `freq_scale` | mel |
| `f_min` | 80.0 Hz |
| `f_max` | 8000.0 Hz |
| `db_range` | 60.0 |
| `threshold` | 0.03 |
| `griffin_lim_iters` | 80 |
| `momentum` | 0.99 |
| `seed` | 42 |
| loudnorm | `I=-16:TP=-1.0:LRA=11` (ffmpeg two-pass) |

Measured columns below: `input_i` / `input_tp` are the pre-loudnorm
intermediate measurements from the converter's loudnorm analysis pass;
final `output_i` / `output_tp` are independent ffprobe/ffmpeg re-measurements
of the shipped WAV (integrated loudness / true peak). Sample peak is
ffmpeg `volumedetect` `max_volume`; every WAV has sample peak < 0 dBFS and
true peak ≤ −1.0 dBTP (no clipping). All WAVs: `pcm_s16le`, 44100 Hz, mono.

### egg-hatch-crackle

- PNG: `assets/audio/sfx/spike-nanobanana/egg-hatch-crackle.png`
  (original generated image 1344×756)
- WAV: `assets/audio/sfx/spike-nanobanana/egg-hatch-crackle.wav`
- `duration_s`: 2.0
- Measured (ffprobe): duration 2.000 s, 44100 Hz, 1 channel
- Loudnorm: input_i −16.12, input_tp 0.02, output_i −17.17, output_tp −1.0 dBTP;
  sample peak −1.0 dBFS (no clipping)
- Prompt (verbatim):

> "A full-bleed, edge-to-edge 2D spectrogram pattern on a pure pitch-black background (#000000), with zero text, zero axis labels, zero numbers, zero gridlines, and zero borders. Across the horizontal axis from left to right, draw 14 to 18 crisp, tiny bright white speckles, short jagged diagonal micro-arcs, and scattered high-contrast thin vertical spike streaks concentrated in the middle-to-upper vertical half of the canvas, clustered into three brief bursts with pure black gaps between them, tapering in brightness toward the right edge. Pure black empty space everywhere else."

### silly-bonk

- PNG: `assets/audio/sfx/spike-nanobanana/silly-bonk.png`
  (original generated image 1152×864)
- WAV: `assets/audio/sfx/spike-nanobanana/silly-bonk.wav`
- `duration_s`: 0.6
- Measured (ffprobe): duration 0.600 s, 44100 Hz, 1 channel
- Loudnorm: input_i −10.89, input_tp −0.0, output_i −15.99, output_tp −5.11 dBTP;
  sample peak −5.1 dBFS (no clipping)
- Prompt (verbatim):

> "A full-bleed, edge-to-edge 2D spectrogram pattern on a pure pitch-black background (#000000), with zero text, zero axis labels, zero numbers, zero gridlines, and zero borders. Near the left third of the horizontal axis and concentrated exclusively in the bottom quarter of the canvas, draw one thick, smooth, bright white rounded dome arc that rises steeply from the bottom edge, peaks slightly, and curves downward to taper out toward the right, accompanied by two fainter parallel curved arcs stacked just above it in the lower half. Pure black empty space across the entire upper half and right half of the canvas."

### happy-arpeggio-ding

- PNG: `assets/audio/sfx/spike-nanobanana/happy-arpeggio-ding.png`
  (original generated image 1344×756)
- WAV: `assets/audio/sfx/spike-nanobanana/happy-arpeggio-ding.wav`
- `duration_s`: 2.2
- Measured (ffprobe): duration 2.200 s, 44100 Hz, 1 channel
- Loudnorm: input_i −7.12, input_tp −0.0, output_i −15.98, output_tp −8.89 dBTP;
  sample peak −8.9 dBFS (no clipping)
- Prompt (verbatim):

> "A full-bleed, edge-to-edge 2D spectrogram pattern on a pure pitch-black background (#000000), with zero text, zero axis labels, zero numbers, zero gridlines, and zero borders. From left to right across the canvas, draw four distinct, evenly spaced bright white horizontal glowing bars arranged like ascending staircase steps moving upward from the lower-middle band toward the upper-middle band. Each glowing horizontal bar has a crisp bright left tip that tapers smoothly into a faint fading horizontal tail toward the right, with two thin fainter parallel horizontal lines stacked evenly above each main bar. Pure black empty space everywhere else."

### dawn-birdsong

- PNG: `assets/audio/sfx/spike-nanobanana/dawn-birdsong.png`
  (original generated image 1024×1024)
- WAV: `assets/audio/sfx/spike-nanobanana/dawn-birdsong.wav`
- `duration_s`: 5.5
- Measured (ffprobe): duration 5.500 s, 44100 Hz, 1 channel
- Loudnorm: input_i −15.18, input_tp 0.01, output_i −15.93, output_tp −1.0 dBTP;
  sample peak −1.0 dBFS (no clipping)
- Prompt (verbatim):

> "A full-bleed, edge-to-edge 2D spectrogram pattern on a pure pitch-black background (#000000), with zero text, zero axis labels, zero numbers, zero gridlines, and zero borders. Concentrated exclusively in the upper third of the canvas and spaced organically from left to right, draw five small groups of delicate bright white curved strokes, upward-sweeping hooks, short wavy S-curves, and tiny V-shaped chevrons separated by wide black gaps, with faint parallel echo curves slightly above the main strokes. The bottom two-thirds of the canvas is completely pure pitch-black empty space."
