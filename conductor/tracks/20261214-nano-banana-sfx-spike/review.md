# Review: Spike: Nano Banana spectrogram SFX via Antigravity

- **Track:** `20261214-nano-banana-sfx-spike`
- **Type:** `chore`
- **Branch:** `t3/nano-banana-sfx-spike`
- **Range:** `6e3c4b8daa2ea7046103861c0d924254ede119b7..c7fb00a`
- **Date:** `2026-12-14T10:04:00+11:00`
- **Verdict:** `PASS WITH FINDINGS`

## Summary

Read-only review confirms the spike satisfies all functional, non-functional, and acceptance criteria (`FR-1`–`FR-5`, `NFR-1`–`NFR-4`, `AC-1`–`AC-5`) with zero Critical, High, or Medium findings. All 4 shape-prompted spectrogram PNGs, deterministic Fast Griffin–Lim + ffmpeg loudnorm conversion (`tools/spectrogram_to_audio.py`), provenance log (`docs/audio-generation-log.md`), Godot `.import` files, zero game wiring, and Dad's verbatim comparative verdict (`drop` for all 4 in favor of RM-9 audio) are evidenced and verified. Four Low findings are listed below; because `review.strict` is `true`, all four will be fixed before opening the PR.

## Verification

| Layer | Command | Result | Evidence |
| --- | --- | --- | --- |
| test | `gd-tools test --coverage --min 80` | pass | `123/123` passed (`verification/integrated.md`) |
| coverage | `gd-tools test --coverage --min 80` | pass | `86.4%` lines, `86.0%` branches (`>= 80%`) |
| lint | `gd-tools lint` + `gd-tools format --check` | pass | 0 lint issues, 29 files formatted |
| typecheck | `cmd /c godot --headless --path . --import` | pass | Clean import (`verification/integrated.md`) |
| build | `cmd /c "godot --headless --path . --export-release \"Windows Desktop\" builds/dino-yard-hub.exe"` | pass | `builds/dino-yard-hub.exe` (`109,177,856` bytes) |
| audio / manifest | `ffprobe`, `ffmpeg loudnorm`, `tools/manifest_verify.gd` | pass | 4 WAVs `0.600–5.500 s`, `-1.00` to `-8.89 dBTP`, manifest exit `0` |

## Requirements

| ID | Implemented by | Verified by | Status |
| --- | --- | --- | --- |
| FR-1 | P1.T1 | `assets/audio/sfx/spike-nanobanana/*.png`, `docs/audio-generation-log.md` | covered |
| FR-2 | P1.T2 | `tools/spectrogram_to_audio.py`, `ffprobe` (`verification/phase-1.md`) | covered |
| FR-3 | P1.T2 | `ffmpeg loudnorm` + `volumedetect` (`verification/phase-1.md`) | covered |
| FR-4 | P1.T2 | `docs/audio-generation-log.md` | covered |
| FR-5 | P2.T1 | `verification/phase-2.md` | covered |
| NFR-1 | P1.T2 | Static inspection (no secrets/API keys) | covered |
| NFR-2 | P1.T2 | `tools/spectrogram_to_audio.py`, deterministic SHA256 re-run | covered |
| NFR-3 | P1.T2 | `docs/audio-generation-log.md` provenance note | covered |
| NFR-4 | P1.T1–P2.T1 | Verify chain green; zero `.gd`/`.tscn`/`project.godot` changes | covered |
| AC-1 | P1.T1 | 4 PNGs in `assets/audio/sfx/spike-nanobanana/` | covered |
| AC-2 | P1.T2 | `ffprobe` durations `0.600–5.500 s` | covered |
| AC-3 | P1.T2 | True peaks `<= -1.00 dBTP`, no clipping | covered |
| AC-4 | P1.T2 | `docs/audio-generation-log.md` | covered |
| AC-5 | P2.T1 | `verification/phase-2.md` (`drop` ×4 + comparative note) | covered |

## Findings

### Critical

- none

### High

- none

### Medium

- none

### Low

- **F1 — Unchecked `--f-min 0` with `--freq-scale log`**
  - **File:** `tools/spectrogram_to_audio.py:72-73,371`
  - **What:** `_parse_args` allows `--f-min 0`, which raises `ValueError: math domain error` inside `_freq_ratio` when `--freq-scale log` is passed.
  - **Why:** Untested optional CLI combination produces an unhandled `ValueError` instead of a clean argument error.
  - **Fix:** Reject `args.f_min <= 0` in `_parse_args` when `args.freq_scale == "log"`.
  - **Requirement:** `NFR-2`
  - **Test gap:** No Python CLI check for `--freq-scale log --f-min 0`.

- **F2 — Missing output parent directory creation in loudnorm branch**
  - **File:** `tools/spectrogram_to_audio.py:338`
  - **What:** Default loudnorm path passes `args.output_wav` directly to `_loudnorm_apply` without creating `args.output_wav.parent`, unlike `write_wav()` in the `--no-loudnorm` and silent branches.
  - **Why:** Running the converter into a new output directory fails in `ffmpeg`.
  - **Fix:** Add `args.output_wav.parent.mkdir(parents=True, exist_ok=True)` before `_loudnorm_apply`.
  - **Requirement:** `NFR-2`
  - **Test gap:** No CLI check invoking default loudnorm into a non-existent output parent directory.

- **F3 — `phase-1.md` AC/NFR table ID misalignment**
  - **File:** `conductor/tracks/20261214-nano-banana-sfx-spike/verification/phase-1.md:27-36`
  - **What:** Subagent summary table in `phase-1.md` swapped `AC-2`/`AC-3`/`AC-4` and `NFR-1`/`NFR-4` descriptions relative to `spec.md`.
  - **Why:** Minor phase-report traceability mismatch (already clarified in `## Primary verification` and correct in `integrated.md`).
  - **Fix:** Align the `AC-2`–`AC-4` and `NFR-1`–`NFR-4` rows in `phase-1.md` with `spec.md`.
  - **Requirement:** `workflow.md` Evidence traceability
  - **Test gap:** none

- **F4 — Historical branch header drift in `plan.md` and `index.md`**
  - **File:** `conductor/tracks/20261214-nano-banana-sfx-spike/plan.md:3`, `conductor/tracks/20261214-nano-banana-sfx-spike/index.md:9`
  - **What:** Both headers list `chore/20261214-nano-banana-sfx-spike` instead of the active worktree branch `t3/nano-banana-sfx-spike`.
  - **Why:** Minor branch-name drift between initial scaffold and T3 worktree branch.
  - **Fix:** Update both branch lines to `t3/nano-banana-sfx-spike`.
  - **Requirement:** `workflow.md` plan-as-source-of-truth
  - **Test gap:** none

## Overrides

- none

## Plan compliance

Both Phase 1 (`2aceba5`) and Phase 2 (`17232ef`) are `verified` with checkpoints and evidence; all tasks are `[x]`; diff stays within `Touches` (`assets/audio/sfx/spike-nanobanana/`, `tools/spectrogram_to_audio.py`, `docs/audio-generation-log.md`) plus Conductor docs/evidence. Primary confirmed `git diff -- icon.svg.import` is empty and `git status --porcelain` is clean, resolving the reviewer's Out of Scope timestamp question.

## Out of scope

- `icon.svg.import` mtime touched by headless Godot import — primary verified `git diff -- icon.svg.import` is empty.

## Debt

- none (`review.strict: true` — F1–F4 scheduled for immediate mechanical fix before PR).

## Doc sync

`pending` — post-review doc sync will run after F1–F4 are fixed.

## History

| Round | Verdict | Critical | High | Medium | Low | Fixed |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | PASS WITH FINDINGS | 0 | 0 | 0 | 4 | 0 |
