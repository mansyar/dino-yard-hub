"""Two-pass ffmpeg loudnorm for shipped Phase 1 assets (P1.T3).

Pipeline per tech-stack: trim leading/trailing silence -> two-pass
loudnorm (integrated -18 LUFS, true-peak cap -1 dBTP for voice/SFX)
-> mono -> libvorbis Ogg (.ogg). If the -18 LUFS target would push
the true peak over the cap, the cap wins: the gain is lowered by
the measured overshoot and the actuals are reported (spec edge
case). If the final true peak still exceeds the cap after the
gain-reduction loop, the tool exits non-zero instead of recording
success. Every run prints one JSON record with the pre-trim analysis
and the final measured integrated LUFS / true peak of the shipped
file so the generation log can quote real numbers.

Usage:
  python tools/audio_loudnorm.py INPUT.wav OUTPUT.ogg [--label NAME]
"""

import argparse
import json
import math
import subprocess
import sys
from pathlib import Path

TARGET_I = -18.0
TARGET_TP = -1.0
TARGET_LRA = 11.0
TRIM = (
    "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05,"
    "areverse,"
    "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05,"
    "areverse"
)


def parse_loudnorm_json(stderr: str) -> dict:
    """Extract the loudnorm print_format=json block from ffmpeg stderr."""
    start = stderr.rfind('"input_i"')
    if start == -1:
        raise ValueError("loudnorm JSON not found in ffmpeg output")
    brace = stderr.rfind("{", 0, start)
    end = stderr.find("}", start)
    return json.loads(stderr[brace : end + 1])


def is_finite(value: str) -> bool:
    try:
        return math.isfinite(float(value))
    except (TypeError, ValueError):
        return False


def measure_chain(source: str, chain: str) -> dict:
    """Run ffmpeg loudnorm analysis over a filter chain on a source file."""
    result = subprocess.run(
        [
            "ffmpeg", "-hide_banner", "-i", source,
            "-vn", "-af", chain, "-f", "null", "-",
        ],
        capture_output=True,
        text=True,
    )
    return parse_loudnorm_json(result.stderr)


def analyze(path: Path) -> dict:
    """Measure integrated loudness / true peak of an existing file.

    Assets shorter than the BS.1770 400 ms gating block report
    input_i=-inf; repeat the measurement over a 2 s silence pad so
    short SFX still get a finite (approximate) loudness reading.
    """
    measured = measure_chain(
        str(path), "loudnorm=print_format=json"
    )
    if is_finite(measured["input_i"]) and is_finite(measured["input_tp"]):
        measured["method"] = "loudnorm"
        return measured
    measured = measure_chain(
        str(path), "apad=whole_dur=2,loudnorm=print_format=json"
    )
    measured["method"] = "loudnorm-padded-2s (asset below 400 ms gate)"
    return measured


def ffmpeg_version() -> str:
    out = subprocess.run(
        ["ffmpeg", "-version"], capture_output=True, text=True, check=True
    ).stdout
    return out.splitlines()[0] if out else ""


def duration_of(path: Path) -> float:
    result = subprocess.run(
        [
            "ffprobe", "-v", "error", "-show_entries", "format=duration",
            "-of", "json", str(path),
        ],
        capture_output=True,
        text=True,
    )
    try:
        return round(float(json.loads(result.stdout)["format"]["duration"]), 3)
    except (KeyError, ValueError, json.JSONDecodeError):
        return -1.0


def astats_stats(source: str, chain: str) -> dict:
    """Overall RMS / peak levels (dBFS) for a filter chain via astats."""
    full_chain = f"{chain},astats=metadata=1:reset=0" if chain else "astats=metadata=1:reset=0"
    result = subprocess.run(
        [
            "ffmpeg", "-hide_banner", "-i", source,
            "-vn", "-af", full_chain,
            "-f", "null", "-",
        ],
        capture_output=True,
        text=True,
    )
    text = result.stderr
    rms = text.rfind("RMS level dB")
    peak = text.rfind("Peak level dB")
    def parse(at: int) -> float:
        return float(text[at:].split(":", 1)[1].split()[0])
    return {"rms_dbfs": parse(rms), "peak_dbfs": parse(peak)}


def encode_volume(inp: Path, outp: Path, gain_db: float) -> None:
    chain = f"{TRIM},volume={gain_db:.2f}dB"
    subprocess.run(
        [
            "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
            "-i", str(inp), "-vn", "-af", chain,
            "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(outp),
        ],
        check=True,
    )


def encode(inp: Path, outp: Path, measured: dict, extra_gain_db: float) -> None:
    loudnorm = (
        f"loudnorm=I={TARGET_I}:TP={TARGET_TP}:LRA={TARGET_LRA}"
        f":measured_I={measured['input_i']}:measured_TP={measured['input_tp']}"
        f":measured_LRA={measured['input_lra']}:measured_thresh={measured['input_thresh']}"
        f":offset={measured['target_offset']}:linear=true"
    )
    chain = f"{TRIM},{loudnorm}"
    if extra_gain_db:
        chain += f",volume={extra_gain_db:.2f}dB"
    subprocess.run(
        [
            "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
            "-i", str(inp), "-vn", "-af", chain,
            "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(outp),
        ],
        check=True,
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", help="raw WAV render")
    parser.add_argument("output", help="shipped .ogg path")
    parser.add_argument("--label", default="", help="asset label for the log record")
    args = parser.parse_args()
    inp = Path(args.input)
    outp = Path(args.output)
    outp.parent.mkdir(parents=True, exist_ok=True)

    # Pass 1: analyze the trimmed signal with the target parameters.
    target = f"loudnorm=I={TARGET_I}:TP={TARGET_TP}:LRA={TARGET_LRA}:print_format=json"
    measured = measure_chain(str(inp), f"{TRIM},{target}")
    analysis_note = ""
    short_asset = duration_of(inp) < 0.4 or not is_finite(measured["input_i"])
    if not (is_finite(measured["input_i"]) and is_finite(measured["input_tp"])):
        measured = measure_chain(str(inp), f"{TRIM},apad=whole_dur=2,{target}")
        analysis_note = "padded-2s analysis (asset below 400 ms gate)"
    if not (is_finite(measured["input_i"]) and is_finite(measured["input_tp"])):
        raise ValueError(f"loudnorm analysis produced no finite measurement for {inp}")

    gain_adjustments: list[float] = []
    if short_asset:
        # BS.1770 gating is undefined below 400 ms and padded readings
        # wander by several dB. Set gain from trimmed RMS instead
        # (LUFS ~= RMS dBFS for these narrowband sounds), capped by
        # true-peak headroom; verify the shipped true peak after.
        mode = "rms-gain (sub-400ms asset; LUFS gating undefined)"
        stats = astats_stats(str(inp), TRIM)
        gain = min(
            TARGET_I - stats["rms_dbfs"],
            TARGET_TP - stats["peak_dbfs"] - 0.2,
        )
        encode_volume(inp, outp, gain)
        for _ in range(3):
            shipped_tp = float(analyze(outp)["input_tp"])
            overshoot = shipped_tp - TARGET_TP
            if overshoot <= 0:
                break
            step = round(-(overshoot + 0.15), 2)
            gain_adjustments.append(step)
            gain += step
            encode_volume(inp, outp, gain)
        final = analyze(outp)
        shipped = astats_stats(str(outp), "")
        final_stats = {
            "rms_dbfs": shipped["rms_dbfs"],
            "peak_dbfs": shipped["peak_dbfs"],
        }
    else:
        # Pass 2: two-pass loudnorm encode. Then verify true peak;
        # lower gain if the cap would be exceeded (cap wins).
        mode = "loudnorm two-pass"
        encode(inp, outp, measured, 0.0)
        final = analyze(outp)
        for _ in range(3):
            overshoot = float(final["input_tp"]) - TARGET_TP
            if overshoot <= 0:
                break
            gain_adjustments.append(round(-(overshoot + 0.15), 2))
            encode(inp, outp, measured, sum(gain_adjustments))
            final = analyze(outp)
        final_stats = {}

    final_tp = float(final["input_tp"])
    if final_tp > TARGET_TP:
        print(
            f"error: final true peak {final_tp:.2f} dBTP exceeds cap "
            f"{TARGET_TP:.2f} dBTP for {outp}; refusing to record success",
            file=sys.stderr,
        )
        return 1

    record = {
        "label": args.label or inp.stem,
        "input": str(inp),
        "output": str(outp),
        "ffmpeg_version": ffmpeg_version(),
        "target_i_lufs": TARGET_I,
        "target_tp_dbtp": TARGET_TP,
        "trimmed_analysis": {
            "input_i": measured["input_i"],
            "input_tp": measured["input_tp"],
            "input_lra": measured["input_lra"],
            "input_thresh": measured["input_thresh"],
            "target_offset": measured["target_offset"],
        },
        "gain_adjustments_db": gain_adjustments,
        "analysis_note": analysis_note,
        "mode": mode,
        "final": {
            "integrated_lufs": final["input_i"],
            "true_peak_dbtp": final["input_tp"],
            "duration_s": duration_of(outp),
            "measurement": final.get("method", "loudnorm"),
            **final_stats,
        },
    }
    print(json.dumps(record))
    return 0


if __name__ == "__main__":
    sys.exit(main())
