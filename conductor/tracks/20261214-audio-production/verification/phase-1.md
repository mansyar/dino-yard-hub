# Phase 1 — Voice and SFX production pipeline — Evidence

- **Track:** `20261214-audio-production` (Audio production: full Kokoro voice core lines, jsfxr SFX spike, ACE-Step music spike, ffmpeg loudnorm + generation log)
- **Phase:** 1 — Voice and SFX production pipeline
- **Date:** 2026-12-14
- **Branch:** `t3/audio-production-phase3-gate`
- **Base:** `6c09775238a3e091173cfae7451983c708689fc2`
- **Head (product commits):** `6dee110d2f356e2608f5717dafbfb9a4a8056819` (P1.T1), `81ab77973f5245183e5d6c63e22d52764dbb5c3a` (P1.T2), `2a555d974b37efc62961b11c5b80ff876347627a` (P1.T3). This evidence file is committed on top as a fourth docs commit (see final report for its SHA).
- **Result:** **verified**

Kokoro core lines (14) and the six-sound SFX set exist as committed,
loudnormed mono Ogg under `audio/voice/` and `audio/sfx/`, with a
complete per-asset generation log (`audio/generation-log.md`) and
reproducible scripts under `tools/audio_*`. No substitute TTS was
used (NFR-2): generation is local `hexgrad/Kokoro-82M` on CPU.
Timbre/loudness-comfort quality by ear remains the Phase 3 dad gate;
this phase verified generation, format, and measured levels only —
the agent cannot listen.

## Commands

| Layer | Command | Exit | Summary |
| --- | --- | --- | --- |
| setup | `python -m venv --system-site-packages C:\Users\Ansyar\AppData\Local\Temp\opencode\kokoro-venv` | 0 | Venv reuses system torch 2.10.0+cpu / transformers 4.57.6 / numpy 2.4.2 |
| setup | `pip install kokoro "misaki[en]" soundfile` (venv) | 1 | FAIL as first attempted: kokoro pins `numpy==1.26.4` (no CPython 3.13 wheel; Meson build fails "NumPy requires GCC >= 8.4"). Evidence retained in session log. |
| setup | `pip install --no-deps kokoro==0.7.16 soundfile`, then `loguru`, `scipy` (system), `misaki==0.7.4 --no-deps`, `num2words spacy phonemizer` (spaCy 3.8.21 cp313 wheel), `spacy download en_core_web_sm` (3.8.0) | 0 | Same Kokoro/misaki engine at 3.13-compatible dep versions. `misaki[en]` full install fails (old spaCy/thinc/blis build on 3.13), hence the manual dep set. |
| setup | `scoop install espeak-ng` | 0 | espeak-ng 1.52.0; DLL at `~/scoop/apps/espeak-ng/current/libespeak-ng.dll` (script also accepts the Program Files path and `$ESPEAK_NG_DLL`) |
| audio | `python tools/audio_generate_voice.py` (kokoro venv) | 0 | 14/14 lines generated, voice `af_heart`, speed 0.9, lang `a`, CPU. Summary record: kokoro 0.7.16, misaki 0.7.4, torch 2.10.0+cpu, Python 3.13.5, model `hexgrad/Kokoro-82M`, espeak DLL found. Raw renders 1.425–3.625 s. |
| audio | `npm install jsfxr` + probe `gen.mjs` (jsfxr 1.4.1, node v24.22.2) | 0 | Candidates for hitHurt/jump/pickupCoin/powerUp/blipSelect/click/tone generated with params captured to `params.json`; measured durations/peaks/crests in generation log. |
| audio | `python tools/audio_make_sfx.py` | 0 | tick **accept** (jsfxr click params replayed deterministically); bonk/hop/egg/chime/wiggle **fallback** ffmpeg-synth recipes. ffmpeg 8.1.1. |
| audio | `python tools/audio_loudnorm.py` × 20 (first batch) | 1 | 17/20 OK; bonk/hop/tick SFX failed: sub-400 ms assets gate to `measured_I=-inf` (`Value -inf for parameter 'measured_I' out of range`). |
| audio | `python tools/audio_loudnorm.py` × 20 (after RMS-gain short-asset path + peak-cap safety margin) | 0 | `failures=0 records=20`; every shipped file re-measured, all true peaks ≤ -1 dBTP. Records in `.conductor/evidence/loudnorm-records.jsonl`. |
| audio | ffprobe codec/channel sweep over `audio/voice/*.ogg` + `audio/sfx/*.ogg` | 0 | 20/20 `vorbis`, 1 channel (mono) |
| static | `gd-tools lint` | 0 | No lint issues |
| static | `gd-tools format --check` | 0 | All 29 files formatted |
| unit | `gd-tools test --coverage --min 80` | 0 | 123 passed, 0 failed; coverage 86.4% lines / 86.0% branches (gate 80%) |
| smoke | `godot --headless --path . --import` | 0 | Headless import clean (Godot 4.7.2.stable.mono); generated `.ogg.import` sidecars committed with assets |

Phase verification command exactly as written in plan.md —
`gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import` — ran as one chain and exited **0**.

### Loudnorm summary (final shipped measurements)

Target integrated -18 LUFS, true-peak cap -1 dBTP, trim -50 dB,
mono libvorbis. Sub-400 ms SFX marked † were gain-set by RMS
(LUFS ≈ RMS dBFS; BS.1770 gating undefined below 400 ms) and their
LUFS is the labelled 2 s-padded approximation.

| Asset | LUFS | TP dBTP | Dur s |
| --- | --- | --- | --- |
| voice/pick_a_card.ogg | -18.16 | -4.28 | 0.824 |
| voice/press_go.ogg | -18.26 | -1.40 | 1.613 |
| voice/go.ogg | -18.10 | -5.18 | 0.530 |
| voice/bonk.ogg | -18.79 | -1.19 | 2.894 |
| voice/egg_found.ogg | -18.07 | -3.55 | 1.482 |
| voice/next_lesson.ogg | -18.11 | -1.96 | 1.548 |
| voice/lesson_one.ogg | -18.17 | -2.72 | 1.863 |
| voice/lesson_two.ogg | -18.11 | -2.27 | 2.338 |
| voice/lesson_three.ogg | -18.14 | -2.26 | 2.077 |
| voice/door_program.ogg | -18.04 | -5.29 | 0.761 |
| voice/door_trucks.ogg | -18.20 | -4.85 | 0.677 |
| voice/door_space.ogg | -18.13 | -5.26 | 0.735 |
| voice/door_farm.ogg | -18.16 | -1.99 | 0.636 |
| voice/door_drive.ogg | -18.15 | -5.59 | 0.690 |
| sfx/bonk.ogg † | -22.82† (RMS -17.95) | -8.43 | 0.280 |
| sfx/hop.ogg † | -22.21† (RMS -17.90) | -11.89 | 0.220 |
| sfx/egg.ogg | -18.35 | -6.85 | 0.450 |
| sfx/chime.ogg | -17.90 | -6.25 | 0.900 |
| sfx/wiggle.ogg | -17.79 | -12.14 | 0.600 |
| sfx/tick.ogg † | -29.51† (RMS -26.62) | -1.84 | 0.197 |

Voice lines all land within 0.8 LU of target; no asset exceeds the
-1 dBTP cap. tick is peak-capped (sparse click cannot reach
-18 gated LUFS under the cap; actuals recorded per spec edge case).

## Acceptance criteria

| ID | Criterion | Evidence | Status |
| --- | --- | --- | --- |
| AC-1 | Core Kokoro lines exist under `res://audio/voice/` with complete log entries | 14 `.ogg` committed in `6dee110`; per-line text/source/voice/speed/tool versions/licence/LUFS/TP in `audio/generation-log.md`; script `tools/audio_generate_voice.py` | PASS |
| AC-2 | Every core SFX exists with jsfxr-accept or fallback decision recorded | 6 `.ogg` committed in `81ab779`; tick accept (jsfxr click, captured params), five recorded ffmpeg-synth fallbacks with measured rejection reasons in generation log; script `tools/audio_make_sfx.py` | PASS |
| AC-4 | Loudnorm measurements recorded for all shipped assets; none exceeds true-peak cap | Table above + `audio/generation-log.md` + `.conductor/evidence/loudnorm-records.jsonl`; max TP -1.19 dBTP (voice/bonk), all ≤ -1.0 (tick -1.84) | PASS |

## Evidence paths

- `audio/generation-log.md` — committed per-asset log (tool/version, params/text, licence, accept/fallback, measured LUFS/TP)
- `.conductor/evidence/loudnorm-records.jsonl` — machine-readable loudnorm records for the final 20-asset run
- `.conductor/evidence/voice-raw/` — raw Kokoro WAV renders (not shipped, NFR-5)
- `.conductor/evidence/sfx-raw/` — raw SFX WAV renders (not shipped)
- `.conductor/evidence/jsfxr-probe/` — jsfxr candidates (`*.wav`), captured `params.json`, probe scripts (not committed)
- Commits: `6dee110` (voice), `81ab779` (SFX), `2a555d9` (loudnorm + log), plus this evidence commit

## Deviations

- **Kokoro install shape:** `pip install kokoro` fails on this host (numpy==1.26.4 pin, no CPython 3.13 wheel). Installed `kokoro==0.7.16 --no-deps` into the brief's venv plus manually versioned runtime deps (loguru, phonemizer 3.6.0, num2words, spaCy 3.8.21 + en_core_web_sm 3.8.0, misaki 0.7.4 --no-deps; kokoro metadata asks misaki>=0.7.16, unavailable from the configured index — 0.7.4's `G2P` signature matches kokoro 0.7.16's call). Same Kokoro-82M model/engine throughout; **no TTS substitution** (NFR-2). espeak-ng came from scoop (brief's first choice); `audio_generate_voice.py` locates its DLL explicitly (misaki hardcodes only the Program Files path).
- **Short-asset loudnorm path:** three SFX < 400 ms cannot take two-pass loudnorm (`measured_I=-inf`). `audio_loudnorm.py` sets those gains from trimmed RMS under the peak cap and records padded approximations — a deviation in method, recorded in the log; the -1 dBTP cap holds for every asset and any sub-target LUFS is reported as actuals.
- **jsfxr accept scope:** only tick shipped jsfxr-generated; the other five presets measured as harsh/wrong-timbre for gentle under-3 use (full-scale square waves, crest 2.5–14.2 dB) and ship sine/noise ffmpeg fallbacks per the brief's recorded-fallback rule. Dad ear gate (Phase 3) is the final arbiter.
- **Name collision (cosmetic):** `audio/voice/bonk.ogg` is the spoken silly-bump line; `audio/sfx/bonk.ogg` is the bonk SFX. Distinct directories; Phase 2 wiring must keep the paths distinct.
- **Import sidecar byproducts (not committed):** the required headless import generated untracked `*.png.import` files under `conductor/archive/*/verification/` and `conductor/tracks/20261212-retire-asset-risk/` (outside Touches). Left untracked intentionally; the twenty `audio/**/*.ogg.import` sidecars *are* committed with their assets.

## Notes

- Voice choice `af_heart` @ speed 0.9 is provisional per brief; Phase 3 dad listen-and-pick can regenerate with another voice by re-running `tools/audio_generate_voice.py` (one-line change) and re-running the loudnorm batch.
- Line texts were authored for this phase from real game strings (no spoken lines existed in code beyond GO/RETURN, door sign words, and card names); sources are recorded per line in the generation log for dad review in Phase 3.
- Nothing was listened to by the agent; all quality statements above are measurements (duration, peak, RMS, crest, ZCR). AC-6 (dad ear gate) is Phase 3.
- The kokoro venv and HF model cache live outside the repo (temp dir / user cache) and are not committed; raw renders stay under gitignored `.conductor/evidence/`.

## Primary Verification

Primary agent independently re-ran the exact Phase 1 verification chain
(`gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import`) foreground on 2026-12-14: all exit 0 (123 tests passed, 86.4% line coverage). Independent spot-checks: committed tree filter reported no state/secret violations and all changed files within Touches; `tools/audio_generate_voice.py` imports local `kokoro.KPipeline` (no edge_tts/pyttsx3/SAPI substitution, NFR-2 held); ffmpeg loudnorm re-measurement of shipped `audio/voice/bonk.ogg` reproduced -18.79 LUFS / -1.19 dBTP and `audio/sfx/tick.ogg` true peak -1.84 dBTP, matching `audio/generation-log.md`. Phase commits squashed per `phase_squash: true` into checkpoint `206250d`. Untracked Godot `.png.import` sidecars regenerated by import under `conductor/archive/*/verification/` were removed as regenerable byproducts (not committed, consistent with prior tracks).

**Result:** verified
**Checkpoint:** 206250d
