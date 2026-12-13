#!/usr/bin/env python3
"""Convert a spectrogram PNG (bright shapes on black) back to a WAV.

Local, deterministic, no network/secrets: Pillow loads the image, numpy/scipy
rebuild a magnitude spectrogram and run Fast Griffin-Lim, stdlib ``wave``
writes 16-bit mono PCM, then ffmpeg two-pass loudnorm
(I=-16:TP=-1.0:LRA=11) produces the final file with a verified true-peak
ceiling of -1.0 dBTP. Re-running with the same seed reproduces the same WAV.

Image convention: top of the image (y=0) is ``--f-max``, bottom (y=H-1) is
``--f-min``; left-to-right is time. Brightness is luminance in [0, 1]; values
at or below ``--threshold`` become exact silence so the black background and
JPEG noise floor never sound.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.signal import istft, stft

LOUDNORM_TARGET = "I=-16:TP=-1.0:LRA=11"
TRUE_PEAK_CEILING_DB = -1.0
FADE_IN_S = 0.010
FADE_OUT_S = 0.020


def _interp_columns(image: np.ndarray, target_cols: int) -> np.ndarray:
    """Linearly resample axis 1 (width/time) to ``target_cols`` samples."""
    width = image.shape[1]
    if target_cols == width:
        return image
    if target_cols == 1:
        return image[:, :1].copy()
    pos = np.linspace(0.0, width - 1, target_cols)
    left = np.floor(pos).astype(int)
    right = np.minimum(left + 1, width - 1)
    alpha = (pos - left)[None, :]
    return image[:, left] * (1.0 - alpha) + image[:, right] * alpha


def _interp_rows(image: np.ndarray, row_positions: np.ndarray) -> np.ndarray:
    """Sample axis 0 (height/frequency) at fractional ``row_positions``."""
    height = image.shape[0]
    pos = np.clip(row_positions, 0.0, height - 1)
    top = np.floor(pos).astype(int)
    bottom = np.minimum(top + 1, height - 1)
    alpha = (pos - top)[:, None]
    return image[top, :] * (1.0 - alpha) + image[bottom, :] * alpha


def _freq_ratio(freqs: np.ndarray, f_min: float, f_max: float, scale: str) -> np.ndarray:
    """Map linear STFT bin frequencies to 0 at f_min .. 1 at f_max."""
    if scale == "mel":
        def mel(f: np.ndarray) -> np.ndarray:
            return 1127.0 * np.log1p(np.maximum(f, 0.0) / 700.0)

        lo, hi = mel(np.array([f_min]))[0], mel(np.array([f_max]))[0]
        return (mel(freqs) - lo) / (hi - lo)
    if scale == "log":
        return (np.log(np.maximum(freqs, f_min)) - math.log(f_min)) / (
            math.log(f_max) - math.log(f_min)
        )
    return (freqs - f_min) / (f_max - f_min)


def image_to_magnitude(
    png_path: Path,
    *,
    duration: float,
    sr: int,
    n_fft: int,
    hop_length: int,
    f_min: float,
    f_max: float,
    freq_scale: str,
    db_range: float,
    threshold: float,
) -> tuple[np.ndarray, tuple[int, int]]:
    """Load a spectrogram PNG and return its target magnitude spectrogram."""
    with Image.open(png_path) as img:
        rgb = np.asarray(img.convert("RGB"), dtype=np.float64) / 255.0
    height, width = rgb.shape[:2]
    luminance = 0.2126 * rgb[:, :, 0] + 0.7152 * rgb[:, :, 1] + 0.0722 * rgb[:, :, 2]

    target_frames = int(round(duration * sr / hop_length))
    time_resampled = _interp_columns(luminance, target_frames)

    freqs = np.fft.rfftfreq(n_fft, d=1.0 / sr)
    ratio = _freq_ratio(freqs, f_min, f_max, freq_scale)  # 0=low .. 1=high
    row_positions = (1.0 - ratio) * (height - 1)  # top row = f_max
    sampled = _interp_rows(time_resampled, row_positions)

    magnitude = np.where(
        sampled > threshold,
        10.0 ** ((sampled - 1.0) * db_range / 20.0),
        0.0,
    )
    magnitude[(freqs < f_min) | (freqs > f_max), :] = 0.0
    return magnitude, (width, height)


def _stft_kwargs(sr: int, n_fft: int, hop_length: int) -> dict:
    # scipy's istft() takes no `padded` argument (stft-only); frame counts
    # stay aligned because istft(boundary="zeros") emits (frames-1)*hop
    # samples, which stft(padded=True) re-analyses into the same frames.
    return {
        "fs": sr,
        "window": "hann",
        "nperseg": n_fft,
        "noverlap": n_fft - hop_length,
        "nfft": n_fft,
        "boundary": "zeros",
    }


def griffin_lim(
    magnitude: np.ndarray,
    *,
    sr: int,
    n_fft: int,
    hop_length: int,
    iterations: int,
    momentum: float,
    seed: int,
) -> np.ndarray:
    """Fast Griffin-Lim: momentum-extrapolated phase rebuild from magnitude."""
    kwargs = _stft_kwargs(sr, n_fft, hop_length)
    rng = np.random.default_rng(seed)
    phase = rng.uniform(-math.pi, math.pi, size=magnitude.shape)
    spectrum = magnitude * np.exp(1j * phase)
    previous = spectrum.copy()

    for iteration in range(iterations):
        if iteration == 0 or momentum == 0.0:
            extrapolated = spectrum
        else:
            extrapolated = spectrum + momentum * (spectrum - previous)
        _, waveform = istft(extrapolated, **kwargs)
        _, _, reanalysed = stft(waveform, **kwargs, padded=True)
        previous = spectrum
        if reanalysed.shape != magnitude.shape:  # boundary frame drift guard
            fitted = np.zeros_like(magnitude, dtype=complex)
            rows = min(magnitude.shape[0], reanalysed.shape[0])
            cols = min(magnitude.shape[1], reanalysed.shape[1])
            fitted[:rows, :cols] = reanalysed[:rows, :cols]
            reanalysed = fitted
        spectrum = magnitude * np.exp(1j * np.angle(reanalysed))

    _, waveform = istft(spectrum, **kwargs)
    return np.asarray(waveform, dtype=np.float64)


def _apply_fades(samples: np.ndarray, sr: int) -> np.ndarray:
    """10 ms fade-in / 20 ms fade-out so the edges never click."""
    out = samples.copy()
    fade_in = min(int(round(FADE_IN_S * sr)), len(out))
    if fade_in > 0:
        out[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
    fade_out = min(int(round(FADE_OUT_S * sr)), len(out))
    if fade_out > 0:
        out[-fade_out:] *= np.linspace(1.0, 0.0, fade_out)
    return out


def _fit_length(samples: np.ndarray, target: int) -> np.ndarray:
    if len(samples) == target:
        return samples
    if len(samples) > target:
        return samples[:target]
    return np.pad(samples, (0, target - len(samples)))


def write_wav(path: Path, samples: np.ndarray, sr: int) -> None:
    """Write peak-normalized 16-bit mono PCM WAV via stdlib wave."""
    peak = float(np.max(np.abs(samples))) if samples.size else 0.0
    normalised = samples / peak if peak > 0.0 else samples
    pcm = np.clip(np.round(normalised * 32767.0), -32768, 32767).astype("<i2")
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(sr)
        wav.writeframes(pcm.tobytes())


def _run_ffmpeg(args: list[str]) -> str:
    result = subprocess.run(args, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        tail = (result.stderr or result.stdout or "")[-2000:]
        raise RuntimeError(f"ffmpeg failed ({result.returncode}): {tail}")
    return result.stderr or ""


def _loudnorm_measure(path: Path) -> dict:
    stderr = _run_ffmpeg(
        [
            "ffmpeg", "-hide_banner", "-i", str(path), "-vn",
            "-af", f"loudnorm={LOUDNORM_TARGET}:print_format=json",
            "-f", "null", os.devnull,
        ]
    )
    start = stderr.rfind("{")
    end = stderr.rfind("}")
    if start < 0 or end <= start:
        raise RuntimeError(f"loudnorm analysis JSON not found for {path}")
    raw = json.loads(stderr[start : end + 1])
    return {key: float(value) for key, value in raw.items()
            if key not in ("normalization_type",)}


def _loudnorm_apply(src: Path, dst: Path, measured: dict, sr: int) -> None:
    filt = (
        f"loudnorm={LOUDNORM_TARGET}"
        f":measured_I={measured['input_i']}"
        f":measured_TP={measured['input_tp']}"
        f":measured_LRA={measured['input_lra']}"
        f":measured_thresh={measured['input_thresh']}"
        f":offset={measured['target_offset']}"
        ":linear=true"
    )
    _run_ffmpeg(
        [
            "ffmpeg", "-hide_banner", "-y", "-i", str(src),
            "-vn", "-af", filt,
            "-ar", str(sr), "-ac", "1", "-c:a", "pcm_s16le", str(dst),
        ]
    )


def _enforce_true_peak(wav_path: Path, sr: int) -> tuple[dict, float | None]:
    """Measure final loudnorm; gain-scale only if true peak exceeds ceiling."""
    measured = _loudnorm_measure(wav_path)
    gain_db: float | None = None
    attempts = 0
    while measured["output_tp"] > TRUE_PEAK_CEILING_DB + 1e-6 and attempts < 3:
        gain_db = TRUE_PEAK_CEILING_DB - measured["output_tp"] - 0.05
        attempts += 1
        with tempfile.TemporaryDirectory() as tmp:
            corrected = Path(tmp) / "corrected.wav"
            _run_ffmpeg(
                [
                    "ffmpeg", "-hide_banner", "-y", "-i", str(wav_path),
                    "-vn", "-af", f"volume={gain_db:.3f}dB",
                    "-ar", str(sr), "-ac", "1", "-c:a", "pcm_s16le", str(corrected),
                ]
            )
            shutil.copyfile(corrected, wav_path)
        measured = _loudnorm_measure(wav_path)
    if measured["output_tp"] > TRUE_PEAK_CEILING_DB + 1e-6:
        raise RuntimeError(
            f"true peak {measured['output_tp']} dBTP still above "
            f"{TRUE_PEAK_CEILING_DB} dBTP after gain fallback"
        )
    return measured, gain_db


def convert(args: argparse.Namespace) -> dict:
    magnitude, (width, height) = image_to_magnitude(
        args.input_png,
        duration=args.duration,
        sr=args.sr,
        n_fft=args.n_fft,
        hop_length=args.hop_length,
        f_min=args.f_min,
        f_max=args.f_max,
        freq_scale=args.freq_scale,
        db_range=args.db_range,
        threshold=args.threshold,
    )
    waveform = griffin_lim(
        magnitude,
        sr=args.sr,
        n_fft=args.n_fft,
        hop_length=args.hop_length,
        iterations=args.griffin_lim_iters,
        momentum=args.momentum,
        seed=args.seed,
    )
    target_samples = int(round(args.duration * args.sr))
    waveform = _apply_fades(_fit_length(waveform, target_samples), args.sr)

    metrics: dict = {
        "input_png": str(args.input_png),
        "output_wav": str(args.output_wav),
        "image_width": width,
        "image_height": height,
        "duration_s": target_samples / args.sr,
        "target_duration_s": args.duration,
        "sr": args.sr,
        "n_fft": args.n_fft,
        "hop_length": args.hop_length,
        "f_min": args.f_min,
        "f_max": args.f_max,
        "freq_scale": args.freq_scale,
        "db_range": args.db_range,
        "threshold": args.threshold,
        "griffin_lim_iters": args.griffin_lim_iters,
        "momentum": args.momentum,
        "seed": args.seed,
        "loudnorm": bool(args.loudnorm),
        "input_i": None,
        "input_tp": None,
        "output_i": None,
        "output_tp": None,
        "peak_fallback_gain_db": None,
    }

    if not args.loudnorm:
        write_wav(args.output_wav, waveform, args.sr)
        return metrics

    if not waveform.size or float(np.max(np.abs(waveform))) == 0.0:
        write_wav(args.output_wav, waveform, args.sr)
        metrics["notes"] = "silent spectrogram; loudnorm skipped"
        return metrics

    if shutil.which("ffmpeg") is None:
        raise RuntimeError("ffmpeg not found on PATH (use --no-loudnorm to skip)")

    with tempfile.TemporaryDirectory() as tmp:
        intermediate = Path(tmp) / "intermediate.wav"
        write_wav(intermediate, waveform, args.sr)
        measured_in = _loudnorm_measure(intermediate)
        metrics["input_i"] = measured_in["input_i"]
        metrics["input_tp"] = measured_in["input_tp"]
        args.output_wav.parent.mkdir(parents=True, exist_ok=True)
        _loudnorm_apply(intermediate, args.output_wav, measured_in, args.sr)

    measured_out, gain_db = _enforce_true_peak(args.output_wav, args.sr)
    metrics["output_i"] = measured_out["output_i"]
    metrics["output_tp"] = measured_out["output_tp"]
    metrics["peak_fallback_gain_db"] = gain_db
    return metrics


def _parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input_png", type=Path)
    parser.add_argument("output_wav", type=Path)
    parser.add_argument("--duration", type=float, default=2.0,
                        help="target duration in seconds (default: 2.0)")
    parser.add_argument("--sr", type=int, default=44100)
    parser.add_argument("--n-fft", type=int, default=2048)
    parser.add_argument("--hop-length", type=int, default=256)
    parser.add_argument("--f-min", type=float, default=80.0)
    parser.add_argument("--f-max", type=float, default=8000.0)
    parser.add_argument("--freq-scale", choices=["mel", "log", "linear"],
                        default="mel")
    parser.add_argument("--db-range", type=float, default=60.0)
    parser.add_argument("--threshold", type=float, default=0.03)
    parser.add_argument("--griffin-lim-iters", type=int, default=80)
    parser.add_argument("--momentum", type=float, default=0.99)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--loudnorm", action=argparse.BooleanOptionalAction,
                        default=True,
                        help="ffmpeg loudnorm (default: on; --no-loudnorm to skip)")
    args = parser.parse_args(argv)
    if args.duration <= 0:
        parser.error("--duration must be > 0")
    if args.f_min < 0 or args.f_max <= args.f_min or args.f_max >= args.sr / 2:
        parser.error("--f-min/--f-max must satisfy 0 <= f-min < f-max < sr/2")
    if args.freq_scale == "log" and args.f_min <= 0:
        parser.error("--f-min must be > 0 when --freq-scale is 'log'")
    if not 0.0 <= args.threshold < 1.0:
        parser.error("--threshold must be in [0, 1)")
    if args.db_range <= 0 or args.griffin_lim_iters < 1:
        parser.error("--db-range must be > 0 and --griffin-lim-iters >= 1")
    if not 0.0 <= args.momentum < 1.0:
        parser.error("--momentum must be in [0, 1)")
    if args.hop_length < 1 or args.hop_length >= args.n_fft:
        parser.error("--hop-length must be in [1, n-fft)")
    return args


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    try:
        metrics = convert(args)
    except (OSError, RuntimeError, ValueError) as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1
    print(json.dumps(metrics, indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
