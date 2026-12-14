"""Procedural pad loops for Phase 2 (P2.T1 fallback); committed in
R1.T4 from the evidence-only ``music_make_pad.py`` probe script.

Purpose: render the two shipped music pads deterministically with
numpy (no model runtime, no network): 64 s stereo 44.1 kHz WAV loops
of four 16 s chords with 4 s raised-cosine crossfades between
chords. Segment envelopes sit on circular time, so the loop seam
(last chord -> first chord) crossfades exactly like the interior
boundaries. Tones are sine fundamentals plus low 2nd/3rd harmonics
(amps 1.0/0.22/0.07); chord tone amps are [1.0, 0.8, 0.8, 0.6]; the
right channel is detuned +0.18% for width; the stereo mix is peak
normalized to 0.6 before int16 WAV write.

Params used for the shipped assets (see CHORDS/ORDER below):

- ``hub_pad``: C-Am-F-G (C4 chord tones 130.81/164.81/196.00/261.63,
  Am 110.00/130.81/164.81/220.00, F 87.31/110.00/130.81/174.61,
  G 98.00/123.47/146.83/196.00) -> ``audio/music/hub_pad.ogg``
- ``station_pad``: F-C-Dm-Bb (Dm 73.42/110.00/146.83/174.61,
  Bb 116.54/146.83/174.61/233.08, F/C as above) ->
  ``audio/music/station_pad.ogg``

Raw WAV renders land in ``.conductor/evidence/music-raw/`` (gitignored,
unshipped, NFR-5); only the loudnormed Ogg files ship. The pads are
loudnormed with direct two-pass ffmpeg at the -24 LUFS music-bed
target (NOT ``tools/audio_loudnorm.py``, which trims silence and
targets -18 LUFS) — pass 1 analysis values are those recorded in
``audio/generation-log.md``:

  ffmpeg -hide_banner -y -i .conductor/evidence/music-raw/hub_pad-raw.wav -vn -af "loudnorm=I=-24:TP=-1:LRA=11:measured_I=-11.82:measured_LRA=1.30:measured_TP=-4.44:measured_thresh=-21.82:offset=0.11:linear=true" -c:a libvorbis -q:a 4 audio/music/hub_pad.ogg
  ffmpeg -hide_banner -y -i .conductor/evidence/music-raw/station_pad-raw.wav -vn -af "loudnorm=I=-24:TP=-1:LRA=11:measured_I=-11.89:measured_LRA=1.50:measured_TP=-4.44:measured_thresh=-21.89:offset=-0.08:linear=true" -c:a libvorbis -q:a 4 audio/music/station_pad.ogg

Stereo is preserved (no mono fold-down, no trim) so the loop seam
stays decorrelated. Usage: ``python tools/audio_make_music.py
[--out-dir DIR]`` prints one JSON record per render.
"""

import argparse
import json
import wave
from pathlib import Path

import numpy as np

SR = 44100
LOOP_S = 64.0
SEG_S = 16.0
XF_S = 4.0

CHORDS = {
    "hub_pad": {
        "C": [130.81, 164.81, 196.00, 261.63],
        "Am": [110.00, 130.81, 164.81, 220.00],
        "F": [87.31, 110.00, 130.81, 174.61],
        "G": [98.00, 123.47, 146.83, 196.00],
    },
    "station_pad": {
        "F": [87.31, 110.00, 130.81, 174.61],
        "C": [130.81, 164.81, 196.00, 261.63],
        "Dm": [73.42, 110.00, 146.83, 174.61],
        "Bb": [116.54, 146.83, 174.61, 233.08],
    },
}
ORDER = {
    "hub_pad": ["C", "Am", "F", "G"],
    "station_pad": ["F", "C", "Dm", "Bb"],
}
TONE_AMPS = [1.0, 0.8, 0.8, 0.6]
HARMONICS = [(1.0, 1.0), (2.0, 0.22), (3.0, 0.07)]


def segment_signal(freqs: list[float], detune: float) -> np.ndarray:
    """One chord over its support window [-XF/2, SEG+XF/2) with raised-cosine edges."""
    support_s = SEG_S + XF_S
    count = int(round(support_s * SR))
    u = -XF_S / 2.0 + np.arange(count) / SR  # seconds from segment start
    half = XF_S / 2.0
    weight = np.ones(count)
    fade_in = u < half
    weight[fade_in] = 0.5 - 0.5 * np.cos(np.pi * (u[fade_in] + half) / XF_S)
    fade_out = u > SEG_S - half
    weight[fade_out] = 0.5 + 0.5 * np.cos(np.pi * (u[fade_out] - (SEG_S - half)) / XF_S)
    signal = np.zeros(count)
    for freq, amp in zip(freqs, TONE_AMPS):
        for ratio, harm_amp in HARMONICS:
            signal += amp * harm_amp * np.sin(2.0 * np.pi * freq * ratio * detune * u)
    return signal * weight


def render(name: str, out_dir: Path) -> dict:
    total = int(round(LOOP_S * SR))
    seg_idx = int(round(SEG_S * SR))
    half_xf_idx = int(round(XF_S / 2.0 * SR))
    support = int(round((SEG_S + XF_S) * SR))
    channels = []
    for detune in (1.0, 1.0018):
        mix = np.zeros(total)
        for seg_i, chord_name in enumerate(ORDER[name]):
            seg = segment_signal(CHORDS[name][chord_name], detune)
            start = seg_i * seg_idx - half_xf_idx
            indices = (start + np.arange(support)) % total
            np.add.at(mix, indices, seg)
        channels.append(mix)
    stereo = np.column_stack(channels)
    peak = float(np.max(np.abs(stereo)))
    stereo *= 0.6 / peak
    pcm = (stereo * 32767.0).astype(np.int16)
    wav_path = out_dir / f"{name}-raw.wav"
    with wave.open(str(wav_path), "wb") as handle:
        handle.setnchannels(2)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        handle.writeframes(pcm.tobytes())
    return {
        "asset": name,
        "wav": str(wav_path),
        "chords": ORDER[name],
        "loop_s": LOOP_S,
        "segment_s": SEG_S,
        "crossfade_s": XF_S,
        "raw_peak": round(peak, 4),
    }


def main() -> int:
    repo_root = Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--out-dir",
        default=str(repo_root / ".conductor" / "evidence" / "music-raw"),
        help="directory for raw WAV renders",
    )
    args = parser.parse_args()
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    for name in ("hub_pad", "station_pad"):
        print(json.dumps(render(name, out_dir)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
