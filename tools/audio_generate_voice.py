"""Generate the Kokoro core voice line set (Phase 1, P1.T1).

One warm voice (af_heart) at a gentle speed speaks every line; raw
24 kHz WAV renders land in .conductor/evidence/voice-raw/ and are
loudnormed to shipped Ogg by tools/audio_loudnorm.py. Line texts are
derived from real game strings: the card-cycle prompt and GO board in
scripts/program_station.gd, the silly bump in
scripts/program_executor.gd, the egg celebration and next-lesson
unlock in the station, the three lesson signs in
scripts/program_lessons.gd, and the five hub door sign words in
scripts/hub_door.gd (SIGN_WORDS). Copy stays free of the HubDoor
BANNED_WORDS pressure/failure language.

Kokoro-82M only: no other TTS engine is substituted if this fails
(spec NFR-2). Run with the kokoro venv python, e.g.
  C:\\...\\kokoro-venv\\Scripts\\python.exe tools/audio_generate_voice.py
"""

import argparse
import importlib.metadata
import json
import os
import platform
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

VOICE = "af_heart"
SPEED = 0.9
LANG_CODE = "a"  # American English (misaki.en + Kokoro-82M)
MODEL_REPO = "hexgrad/Kokoro-82M"
SAMPLE_RATE = 24000

# (line_id, spoken text, source in game strings)
LINES = [
    ("pick_a_card", "Pick a card.", "station card-cycle prompt"),
    # Lowercase "go": misaki phonemizes all-caps "GO" as the letters
    # dʒiˈO; lowercase yields the word ɡˌO (dad ear-pick fix, 2026-12-14).
    ("press_go", "Press go when you are ready.", "GO board prompt"),
    ("go", "Go!", "GO board"),
    ("bonk", "Bonk! A silly bump. Let's try a different card.", "executor bonk bump"),
    ("egg_found", "You found the egg! Hooray!", "egg celebration"),
    ("next_lesson", "You unlocked the next lesson!", "unlock_next on egg"),
    ("lesson_one", "Lesson one. Walk to the egg.", "lesson 1 sign"),
    ("lesson_two", "Lesson two. Walk, then turn right.", "lesson 2 sign"),
    ("lesson_three", "Lesson three. Jump over the log!", "lesson 3 sign"),
    ("door_program", "Program.", "SIGN_WORDS: PROGRAM"),
    ("door_trucks", "Trucks.", "SIGN_WORDS: TRUCKS"),
    ("door_space", "Space.", "SIGN_WORDS: SPACE"),
    ("door_farm", "Farm.", "SIGN_WORDS: FARM"),
    ("door_drive", "Drive.", "SIGN_WORDS: DRIVE"),
]


def setup_espeak() -> str:
    """Point phonemizer at the local espeak-ng shared library.

    misaki only hardcodes the Program Files location; also accept the
    scoop install used in this environment (and $ESPEAK_NG_DLL).
    Returns the library path chosen, or "" if none was found (the
    phonemizer default search then applies).
    """
    home = Path.home()
    candidates = [
        os.environ.get("ESPEAK_NG_DLL", ""),
        r"C:\Program Files\eSpeak NG\libespeak-ng.dll",
        str(home / "scoop" / "apps" / "espeak-ng" / "current" / "libespeak-ng.dll"),
    ]
    data_dirs = [
        str(home / "scoop" / "apps" / "espeak-ng" / "current"),
        r"C:\Program Files\eSpeak NG",
    ]
    if "ESPEAK_DATA_PATH" not in os.environ:
        for data_dir in data_dirs:
            if Path(data_dir, "espeak-ng-data").is_dir():
                os.environ["ESPEAK_DATA_PATH"] = data_dir
                break
    for candidate in candidates:
        if candidate and Path(candidate).is_file():
            from phonemizer.backend.espeak.wrapper import EspeakWrapper

            if not EspeakWrapper._ESPEAK_LIBRARY:
                EspeakWrapper.set_library(candidate)
            return candidate
    return ""


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--out-dir",
        default=str(repo_root / ".conductor" / "evidence" / "voice-raw"),
        help="directory for raw WAV renders (default: .conductor/evidence/voice-raw)",
    )
    parser.add_argument(
        "--only",
        default="",
        help="render only the named line_id (single-line regeneration)",
    )
    args = parser.parse_args()
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    espeak_library = setup_espeak()

    import kokoro
    import torch
    from kokoro import KPipeline

    pipeline = KPipeline(lang_code=LANG_CODE, device="cpu")
    lines = [
        entry for entry in LINES if not args.only or entry[0] == args.only
    ]
    if not lines:
        print(json.dumps({"error": f"no line_id matches --only {args.only!r}"}))
        return 1
    results = []
    for line_id, text, source in lines:
        segments = []
        phonemes = []
        for result in pipeline(text, voice=VOICE, speed=SPEED, split_pattern=None):
            if result.output is not None and result.output.audio is not None:
                segments.append(np.asarray(result.output.audio, dtype=np.float32))
                phonemes.append(result.phonemes)
        if not segments:
            print(json.dumps({"line_id": line_id, "error": "no audio generated"}))
            return 1
        audio = np.concatenate(segments)
        wav_path = out_dir / f"{line_id}.wav"
        sf.write(str(wav_path), audio, SAMPLE_RATE, subtype="PCM_16")
        record = {
            "line_id": line_id,
            "text": text,
            "source": source,
            "voice": VOICE,
            "speed": SPEED,
            "lang_code": LANG_CODE,
            "model_repo": MODEL_REPO,
            "sample_rate": SAMPLE_RATE,
            "samples": int(len(audio)),
            "duration_s": round(len(audio) / SAMPLE_RATE, 3),
            "phonemes": " ".join(phonemes),
            "wav": str(wav_path),
        }
        results.append(record)
        print(json.dumps(record))
    summary = {
        "tool": "kokoro",
        "kokoro_version": kokoro.__version__,
        "misaki_version": importlib.metadata.version("misaki"),
        "torch_version": torch.__version__,
        "python_version": platform.python_version(),
        "voice": VOICE,
        "speed": SPEED,
        "model_repo": MODEL_REPO,
        "espeak_library": espeak_library,
        "lines": len(results),
    }
    print(json.dumps({"summary": summary}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
