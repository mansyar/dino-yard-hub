# Phase R1 Verification — Review Fixes (F1, F2, F3, F4)

- **Track:** 20261214-nano-banana-sfx-spike
- **Phase:** R1 (Trivial-Fix Fast Path)
- **Date:** 2026-12-14
- **Branch:** t3/nano-banana-sfx-spike
- **Findings Resolved:** F1, F2, F3, F4 (all Low)
- **Result:** verified

## Changes Applied

1. **F1 (`tools/spectrogram_to_audio.py:374-375`):** Reject `--f-min <= 0` in `_parse_args` when `--freq-scale` is `log` with a clear `parser.error(...)` instead of raising `ValueError: math domain error`.
2. **F2 (`tools/spectrogram_to_audio.py:338`):** Create `args.output_wav.parent.mkdir(parents=True, exist_ok=True)` before `_loudnorm_apply(...)` so default loudnorm mode handles new output directories consistently with `write_wav()`.
3. **F3 (`conductor/tracks/20261214-nano-banana-sfx-spike/verification/phase-1.md:27-36`):** Aligned `AC-1`–`AC-4` and `NFR-1`–`NFR-4` table rows with `spec.md`.
4. **F4 (`conductor/tracks/20261214-nano-banana-sfx-spike/plan.md:3`, `index.md:9`):** Updated branch header references to `t3/nano-banana-sfx-spike`.

## Verification Commands

| Layer | Command | Exit | Summary |
| --- | --- | --- | --- |
| python syntax | `python -m py_compile tools/spectrogram_to_audio.py` | 0 | Compiles cleanly |
| F1 guard check | `python tools/spectrogram_to_audio.py ... --freq-scale log --f-min 0` | 2 | Clean `argparse` error: `--f-min must be > 0 when --freq-scale is 'log'` |
| F2 + determinism | `python tools/spectrogram_to_audio.py assets/audio/sfx/spike-nanobanana/silly-bonk.png .conductor/evidence/r1-check/nested/silly-bonk.wav --duration 0.6` | 0 | Created nested parent dir, loudnormed cleanly (`-15.99 LUFS`, `-5.11 dBTP`), byte-identical to `assets/audio/sfx/spike-nanobanana/silly-bonk.wav` |
| static (lint) | `gd-tools lint` | 0 | `[OK] No lint issues found.` |
| static (format) | `gd-tools format --check` | 0 | `[OK] All 29 file(s) are formatted.` |
| unit & integration | `gd-tools test --coverage --min 80` | 0 | `123/123` passed; `86.4%` lines, `86.0%` branches (`>= 80%`) |
| static (import) | `cmd /c godot --headless --path . --import` | 0 | Clean import |
| smoke (export) | `cmd /c "godot --headless --path . --export-release \"Windows Desktop\" builds/dino-yard-hub.exe"` | 0 | Fresh `builds/dino-yard-hub.exe` (`109,177,856` bytes) |
| manifest | `godot --headless --path . --script tools/manifest_verify.gd` | 0 | Exit `0` |
