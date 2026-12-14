"""Produce the six core SFX as raw WAV renders (Phase 1, P1.T2).

Spike outcome (measured on jsfxr 1.4.1 candidates generated in
.conductor/evidence/jsfxr-probe/): the square/noise-wave presets are
wrong timbre for gentle under-3 comfort -- hitHurt (bonk candidate)
is a 0.163 s zap, jump (hop candidate) has crest 3.3 dB over 0.429 s,
pickupCoin (chime candidate) peaks at 1.0 full scale, powerUp/tone
are harsh full-level blips, and no preset resembles an egg crackle.
Those five sounds therefore ship the recorded ffmpeg-synth fallback
(sine/noise recipes below, per the phase brief). The click preset
measured usable for the card tick (short transient, 0.227 s), so
tick ships jsfxr-generated from the captured params embedded below
(redrawn deterministically via node + the jsfxr package); if node or
jsfxr is unavailable the script falls back to a synth click and says
so in its JSON record.

jsfxr install (for bit-reproducing the jsfxr tick on a clean clone):
run ``npm install jsfxr@1.4.1`` into
``.conductor/evidence/jsfxr-probe/`` (the default discovery path,
which is gitignored), or point JSFXR_DIR at an existing jsfxr
package directory (it must contain sfxr.mjs; ``find_jsfxr`` also
checks ``node_modules/jsfxr`` at the repo root). Node.js is required
either way. If neither location is available the synth-click
fallback above is used and noted in the JSON record.

Raw renders land in .conductor/evidence/sfx-raw/; shipped Ogg is
produced by tools/audio_loudnorm.py.
"""

import argparse
import base64
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SAMPLE_RATE = 44100

# Captured jsfxr 1.4.1 "click" preset params (spike probe, see docstring).
# Replayed through sfxr.toWave() so regeneration is deterministic.
CLICK_PARAMS = {
    "oldParams": True,
    "wave_type": 0,
    "p_env_attack": 0.2912822662023447,
    "p_env_sustain": 0.014289657792582146,
    "p_env_punch": 0,
    "p_env_decay": 0.12177966015868287,
    "p_base_freq": 0.769642797467769,
    "p_freq_limit": 0,
    "p_freq_ramp": -0.3994570829470934,
    "p_freq_dramp": 0,
    "p_vib_strength": 0,
    "p_vib_speed": 0,
    "p_arp_mod": 0,
    "p_arp_speed": 0,
    "p_duty": 0.49836446673581947,
    "p_duty_ramp": 0,
    "p_repeat_speed": 0,
    "p_pha_offset": 0,
    "p_pha_ramp": 0,
    "p_lpf_freq": 1,
    "p_lpf_ramp": 0,
    "p_lpf_resonance": 0,
    "p_hpf_freq": 0.9100261097206224,
    "p_hpf_ramp": 0,
    "sound_vol": 0.25,
    "sample_rate": 44100,
    "sample_size": 8,
}

# ffmpeg synth recipes: (ffmpeg source/filter string, description).
# aevalsrc expressions: phase is the integral of the intended
# frequency sweep so pitch moves are smooth; envelopes keep attacks
# click-free. Amplitudes are pre-loudnorm headroom, final level is
# set by tools/audio_loudnorm.py.
SYNTH = {
    "bonk": (
        "aevalsrc='0.55*exp(-8*t)*sin(2*PI*(220*t-232*t*t))':d=0.28:s=44100",
        "low sine thump, pitch drops 220->90 Hz over 0.28 s",
    ),
    "hop": (
        "aevalsrc='0.45*sin(PI*t/0.22)*sin(2*PI*(300*t+909*t*t))':d=0.22:s=44100",
        "rising sine blip 300->700 Hz over 0.22 s",
    ),
    "egg": (
        "anoisesrc=d=0.45:c=white:r=44100:a=0.55,"
        "highpass=f=1000,tremolo=f=14:d=0.85,afade=t=in:st=0:d=0.01,"
        "afade=t=out:st=0.32:d=0.13,volume=0.6",
        "filtered-noise crackle burst 0.45 s, tremolo-chopped",
    ),
    "chime": (
        "aevalsrc='0.32*exp(-4*t)*sin(2*PI*784*t)"
        "+if(gte(t,0.25),0.32*exp(-4*(t-0.25))*sin(2*PI*1047*(t-0.25)),0)':d=0.9:s=44100",
        "gentle two-note sine bell (G5 then C6) 0.9 s",
    ),
    "wiggle": (
        "aevalsrc='0.42*sin(PI*t/0.6)*sin(2*PI*520*t+2.2*sin(2*PI*9*t))':d=0.6:s=44100",
        "warbly FM sine sweep 0.6 s",
    ),
    "tick_fallback": (
        "aevalsrc='0.4*exp(-90*t)*sin(2*PI*1800*t)':d=0.06:s=44100",
        "very short 1.8 kHz sine click 0.06 s",
    ),
}


def ffmpeg_version() -> str:
    out = subprocess.run(
        ["ffmpeg", "-version"], capture_output=True, text=True, check=True
    ).stdout
    return out.splitlines()[0] if out else ""


def find_jsfxr(repo_root: Path) -> Path | None:
    env_dir = os.environ.get("JSFXR_DIR", "")
    candidates = [
        Path(env_dir) if env_dir else None,
        repo_root / ".conductor" / "evidence" / "jsfxr-probe" / "node_modules" / "jsfxr",
        repo_root / "node_modules" / "jsfxr",
    ]
    for candidate in candidates:
        if candidate is not None and (candidate / "sfxr.mjs").is_file():
            return candidate
    return None


def jsfxr_tick(jsfxr_dir: Path, wav_path: Path) -> bool:
    """Render the captured click params deterministically via node."""
    node = shutil.which("node")
    if node is None:
        return False
    runner = (
        "import { sfxr } from %r;\n"
        "import { readFileSync, writeFileSync } from 'node:fs';\n"
        "const params = JSON.parse(readFileSync(process.argv[2], 'utf8'));\n"
        "const wave = sfxr.toWave(params);\n"
        "writeFileSync(process.argv[3], Buffer.from(wave.dataURI.split(',')[1], 'base64'));\n"
    ) % (jsfxr_dir / "sfxr.mjs").as_uri()
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        script = tmp_path / "tick.mjs"
        params_path = tmp_path / "params.json"
        script.write_text(runner)
        params_path.write_text(json.dumps(CLICK_PARAMS))
        result = subprocess.run(
            [node, str(script), str(params_path), str(wav_path)],
            capture_output=True,
            text=True,
        )
    return result.returncode == 0 and wav_path.is_file()


def synth(name: str, wav_path: Path) -> None:
    filter_string, _ = SYNTH[name]
    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error",
            "-f", "lavfi", "-i", filter_string,
            "-ac", "1", "-ar", str(SAMPLE_RATE), str(wav_path),
        ],
        check=True,
    )


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--out-dir",
        default=str(repo_root / ".conductor" / "evidence" / "sfx-raw"),
        help="directory for raw WAV renders (default: .conductor/evidence/sfx-raw)",
    )
    args = parser.parse_args()
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    records = []
    for name in ["bonk", "hop", "egg", "chime", "wiggle"]:
        wav_path = out_dir / f"{name}.wav"
        synth(name, wav_path)
        records.append(
            {
                "sfx": name,
                "decision": "fallback",
                "method": "ffmpeg-synth",
                "recipe": SYNTH[name][1],
                "wav": str(wav_path),
            }
        )

    tick_path = out_dir / "tick.wav"
    jsfxr_dir = find_jsfxr(repo_root)
    if jsfxr_dir is not None and jsfxr_tick(jsfxr_dir, tick_path):
        records.append(
            {
                "sfx": "tick",
                "decision": "accept",
                "method": "jsfxr",
                "recipe": "jsfxr 1.4.1 click preset, captured params replayed via sfxr.toWave",
                "jsfxr_dir": str(jsfxr_dir),
                "wav": str(tick_path),
            }
        )
    else:
        synth("tick_fallback", tick_path)
        records.append(
            {
                "sfx": "tick",
                "decision": "fallback",
                "method": "ffmpeg-synth",
                "recipe": SYNTH["tick_fallback"][1]
                + " (node/jsfxr unavailable at render time)",
                "wav": str(tick_path),
            }
        )

    for record in records:
        print(json.dumps(record))
    summary = {
        "tool": "ffmpeg + jsfxr spike",
        "ffmpeg_version": ffmpeg_version(),
        "node_version": subprocess.run(
            ["node", "--version"], capture_output=True, text=True
        ).stdout.strip()
        if shutil.which("node")
        else None,
        "jsfxr_version": "1.4.1 (tick accept path only)"
        if jsfxr_dir is not None
        else None,
        "sounds": len(records),
    }
    print(json.dumps({"summary": summary}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
