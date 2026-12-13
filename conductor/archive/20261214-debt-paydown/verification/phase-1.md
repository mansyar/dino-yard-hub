# Phase 1 Verification — Pay down debt (CI workflow, final icon, crater soften)

- Track: 20261214-debt-paydown — Debt paydown: CI checks on PRs, final app icon, volcano crater soften
- Phase: 1 — Pay down debt
- Date: 2026-12-14
- Branch: `t3/debt-paydown`
- Base commit: `573862f395116e85136b00ab2ade8d9984698196`
- Head commit: `c9b69983dcb586c059e11601dd1ee91daa8915e6` (executor code commit; evidence committed separately on top, then both squashed by primary into the single phase commit)
- Result: **verified** for the phase-executor scope below. Remaining primary-owned items: manifest gate, after-screenshot, and the PR CI check (AC-1).

## Files changed

- `.github/workflows/verify.yml` (new) — T1: `pull_request` + `push` to `main`; `ubuntu-latest`, `timeout-minutes: 15`, `permissions: contents: read`, per-ref concurrency with cancel-in-progress. Pinned Godot `4.7.2.stable.mono` (linux zip from the `4.7.2-stable` GitHub release, installed as `godot`) and gd-tools `0.10.0` via `pip install gd-tools-cli==0.10.0` on Python 3.12 (`actions/setup-python@v5`, `actions/checkout@v4`). Steps in order: `gd-tools lint` → `gd-tools format --check` → `gd-tools test --coverage --min 80` → `godot --headless --path . --import` → manifest gate. No secrets; thresholds not weakened.
- `icon.svg` — T2: placeholder replaced with an original hand-authored chunky side-profile dino (flat bold shapes, game-palette greens/browns, cream belly, brown back spikes; `viewBox="0 0 128 128"`, width/height 128). No external/copied artwork. `project.godot` already references `res://icon.svg` (verified, unchanged).
- `scripts/hub_decoration.gd` — T3 (material only, in `_build_volcano`): crater `lava_mat` color `Color(0.92, 0.52, 0.22)` → `Color(0.70, 0.43, 0.33)`, plus `lava_mat.roughness = 1.0` on that instance. No geometry, position, size, placement, or shared `_mat` helper changes.

## Export-in-CI decision (FR-1)

**Excluded from the workflow, with a YAML comment recording why.** Installing the mono export templates (`Godot_v4.7.2-stable_mono_export_templates.tpz`, ~1 GB) and cross-exporting the `Windows Desktop` preset from the Linux runner on every PR was judged too fragile/slow for a pull-request gate. The Windows export is verified locally every phase instead (command 5 below, AC-2/AC-4 evidence), matching the local-only build model in `conductor/workflow.md`.

## Commands run

Run by the phase executor, exactly as named in the brief. Trimmed output; exit codes recorded per run.

| # | Command | Exit | Trimmed output |
|---|---|---|---|
| 1 | `gd-tools lint` | 0 | `[OK] No lint issues found.` |
| 2 | `gd-tools format --check` | 0 | `[OK] All 17 file(s) are formatted.` |
| 3 | `gd-tools test --coverage --min 80` | 0 | `74` total / `74` passed / `0` failed (3.21s); coverage `92.5% lines, 91.1% branches` (threshold 80%); `[OK] All 74 test(s) passed.` |
| 4 | `godot --headless --path . --import` | 0 | `Godot Engine v4.7.2.stable.mono.official.ed1daf0bf`; no errors. Exit captured via PowerShell `$?` = `True` (this shell leaves `$LASTEXITCODE` empty for `godot.exe`, also observed on `godot --version`). |
| 5 | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | `SUCCESS=True`; `builds/dino-yard-hub.exe` exists (109,177,856 bytes, 2026-12-14 00:36:34) alongside `builds/dino-yard-hub.pck` (6,337,704 bytes). Preset output path confirmed in `export_presets.cfg` (`export_path="builds/dino-yard-hub.exe"`); `builds/` pre-created. |

Extra sanity check (not a gate command): YAML parse of `.github/workflows/verify.yml` via Python `yaml.safe_load` → `YAML OK`.

Not run (per brief, primary-owned): manifest gate `godot --headless --path . -s tools/manifest_verify.gd`; windowed hub captures.

## Acceptance criteria

| ID | Criterion | Evidence | Status |
|---|---|---|---|
| AC-1 | PR shows a green CI check running FR-1 steps (lint, format, coverage-gated tests, import, manifest gate) | `.github/workflows/verify.yml` implements the pinned steps/triggers; local equivalents (commands 1–4) all exit 0 | **Pass** — PR #4 `Verify` run green on `32d6515`: https://github.com/mansyar/dino-yard-hub/actions/runs/49117551233 (after 3 workflow-environment fixes — gdtoolkit 4.5.0 pin `dceac56`, import-before-tests `1f37540`, GodotSharp install `32d6515`; no checks weakened) |
| AC-2 | `icon.svg` is the new final icon, `project.godot` references it, Windows export succeeds | New `icon.svg` (see Files changed); `project.godot` `config/icon="res://icon.svg"` unchanged; command 5 exit 0 with exe asserted on disk | Pass |
| AC-3 | Before/after hub screenshots show softened crater; no other framing change | Before: `phase-1-before.png`; after: `phase-1-after.png` (same fixed camera/capture tool, captured by primary). Framing identical; crater disc muted (material-only diff, 2 lines in `_build_volcano`; crater reads small at this fixed framing, diff is the precise evidence) | Pass |
| AC-4 | Full local verify chain green (lint, format, tests ≥80%, import, manifest gate, export with exe asserted) | Commands 1–5 above all exit 0 (coverage 92.5% lines / 91.1% branches ≥ 80; exe asserted present); manifest gate run by primary: `manifest_verify: PASS (23 assets checked)` | Pass |

## Deviations

- None from the brief's scope. Only `.github/workflows/verify.yml`, `icon.svg`, the crater material lines in `scripts/hub_decoration.gd`, and this evidence file were changed/committed. `gd-tools.toml`, hub movement code, `project.godot`, and all other Conductor files untouched.
- Cleanup note: the headless import generated untracked `*.png.import` sidecars under archived verification folders and beside `phase-1-before.png`; those generated sidecars (only) were removed and never staged. A pre-existing untracked `conductor/tracks/20261212-retire-asset-risk/verification/probe-assets.json` was left untouched.
- Evidence HEAD references the code commit `c9b69983dcb586c059e11601dd1ee91daa8915e6`; this evidence file is committed separately on top of it (phase squash by primary will combine).

## Notes

- Godot exit reporting: in this PowerShell shell, `$LASTEXITCODE` is empty after `godot.exe` invocations while `$?` correctly reports `True`/`False`; export success was additionally asserted by the exe/pck artifacts on disk (a bare exit code is not proof — see workflow.md).
- No push performed, per brief.

## Primary verification (post-executor)

- Manifest gate (not in executor allowlist): `godot --headless --path . -s tools/manifest_verify.gd` →
  `manifest_verify: PASS (23 assets checked)` (tyrannosaurus-rex 1 asset, prehistoric-valley 22 assets).
- After-screenshot: `phase-1-after.png` captured with the same fixed camera/capture tool
  (`godot --path . res://tools/capture_hub.tscn -- capture=...phase-1-after.png`); framing
  identical to `phase-1-before.png`, crater disc muted. AC-3 **Pass**; AC-4 **Pass**.
- Diff review vs brief: exactly `.github/workflows/verify.yml` (new), `icon.svg`,
  crater material 2 lines in `scripts/hub_decoration.gd`, and this evidence file.
  `gd-tools.toml`, hub movement code, and `project.godot` untouched.
- AC-1 **Pass**: this track's own PR #4 `Verify` workflow ran green on
  `32d6515` (run 49117551233, https://github.com/mansyar/dino-yard-hub/actions/runs/49117551233)
  after three workflow-environment fixes (no checks weakened): pin gdtoolkit
  4.5.0 (`dceac56`), run headless import before tests (`1f37540`), install
  GodotSharp assemblies beside the mono binary (`32d6515`).
- Verdict: **accepted** (AC-1, AC-2, AC-3, AC-4 pass).
