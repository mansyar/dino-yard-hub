# Phase 1 Verification — Bootstrap & green verify chain

- **Track:** 20261212-bootstrap-godot-project — Bootstrap Godot project: gd-tools init, Windows export preset, chunky font, verify chain green
- **Phase:** 1 — Bootstrap & green verify chain
- **Date:** 2026-12-12
- **Branch:** chore/20261212-bootstrap-godot-project
- **Base commit:** 173b7071e2296a73ba3aa1b1a308cb8adf85e53e
- **Head commit:** 59ab6a3dcd81a0214beb1113206a2e0ff34f285f (last code/test task commit; the evidence-file commit follows separately — see Notes)
- **Result:** partial

Result is `partial` solely because of the spec edge case for the coverage
gate: `gd-tools test --coverage --min 80` reports 0.0% with an empty
coverage file list (`"files": []`) because this phase adds no production
GDScript code to measure (the only GDScript is the smoke test itself and
the deployed gd-tools addons, both excluded from coverage). Per the spec
edge case ("if the coverage tool reports no-data, mark the phase partial
with that reason rather than claiming verified"), coverage is **not**
claimed as verified and no coverage was fabricated. Every other step of
the chain passes, and the remaining chain steps were run individually
after the chain aborted at the coverage step, as instructed.

## Commands

Exact verification command (run once, foreground, synchronous):

```text
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe
```

Chain exit code: **1** (aborted at the coverage step; lint and format had
already passed). Per-step exit codes below were captured by then running
each remaining step individually.

| Layer | Command | Exit | Summary |
| --- | --- | --- | --- |
| setup | `gd-tools init` (first attempt, empty root) | 1 | `Error: project.godot not found in any parent directory...` — gd-tools 0.10.0 requires an existing `project.godot`; see Deviations. |
| setup | `gd-tools init --non-interactive` (after creating minimal `project.godot`) | 0 | Deployed native test, coverage and editor addons (v0.10.0), wrote `gd-tools.toml`, `gdlintrc`, `gdformatrc`, created `.gd-tools/`. |
| static | `gd-tools lint` | 0 | `[OK] No lint issues found.` |
| static | `gd-tools format --check` | 0 | `[OK] All 1 file(s) are formatted.` |
| unit/coverage | `gd-tools test --coverage --min 80` | 1 | `Coverage: 0.0% lines, 0.0% branches` / `0.0% line coverage (threshold: 80%)` / `Error: [Error] Coverage threshold not met` / `Cause: Line coverage 0.00% is below minimum 80.00%.` Generated `.gd-tools/coverage/coverage.json` contains `"files": []` (no measurable code). |
| unit | `gd-tools test` (individual, to attribute AC-6) | 0 | 1 test total, 1 passed, 0 failed, 0 skipped (`[OK] All 1 test(s) passed.`). |
| static/import | `godot --headless --path . --import` | 0 | Godot 4.7.2.stable.mono banner only; fonts and `icon.svg` imported under `.godot/imported/`. |
| smoke/export | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | `builds/dino-yard-hub.exe` and `builds/dino-yard-hub.pck` present after export completed (gitignored output, never committed). |
| static | `gd-tools doctor` | 0 | 9/9 checks passed: Godot 4.7.2 binary/version, native test addon v0.10.0, coverage addon v0.10.0, editor plugin v0.10.0, valid `gd-tools.toml`, GD Toolkit installed. |

## Acceptance Criteria

| ID | Criterion | Evidence | Status |
| --- | --- | --- | --- |
| AC-1 | `godot --headless --path . --import` exits 0. | Individual import run exit 0 (see Commands). | pass |
| AC-2 | gd-tools init artifacts present; `gd-tools lint` and `gd-tools format --check` exit 0. | `addons/gd-tools-test/`, `addons/gd-tools-coverage/`, `addons/gd-tools-editor/`, `gd-tools.toml`, `gdlintrc`, `gdformatrc` committed; `gd-tools doctor` 9/9; lint exit 0; format `--check` exit 0. | pass |
| AC-3 | `project.godot` names the placeholder scene as main scene and sets borderless fullscreen; the scene instantiates under the smoke test. | `run/main_scene="res://scenes/main.tscn"`, `display/window/size/borderless=true`, `display/window/size/mode=3` (Godot fullscreen enum) in `project.godot`; `scenes/main.tscn` is a `Node3D` root with a `Label3D` child; smoke test instantiates it headlessly (see AC-6). No `[rendering]` overrides added — engine/renderer defaults unchanged. | pass |
| AC-4 | Fredoka font file(s) and `OFL.txt` exist under `assets/fonts/`; project default-font setting references Fredoka. | `assets/fonts/Fredoka-SemiBold.ttf`, `assets/fonts/Fredoka-Bold.ttf`, `assets/fonts/OFL.txt` committed; `gui/theme/default_font="res://assets/fonts/Fredoka-SemiBold.ttf"` in `project.godot`; the `Label3D` proof in `scenes/main.tscn` references `Fredoka-Bold.ttf`. Pre-fetched file hashes per brief: SemiBold sha256 `594CD6463E8ECCEF94423FBA8E0114C137492F6415AF4B414B21B73ABCB644A8`, Bold sha256 `A7D1D662D6AFE2BC7F9BA11DC6247EB06D9587C2210FEE04D9EDB83D555670C2`, OFL.txt sha256 `5C9E7EEE5C6B25F4B05B8D53B2E470EA4962F9CED742D044A98F7D95D1375BAB`. | pass |
| AC-5 | Windows export exits 0 and the exe exists. | Individual export run exit 0; `builds/dino-yard-hub.exe` and `builds/dino-yard-hub.pck` verified present in `builds/` (gitignored). Preset named exactly `Windows Desktop` in `export_presets.cfg`. | pass |
| AC-6 | `gd-tools test` passes, including the smoke suite that loads the main scene. | `tests/test_main_scene.gd` (`GdToolsTest` suite) loads `res://scenes/main.tscn`, asserts non-null instance, `Node3D` root and `Label3D` child; `gd-tools test` exit 0, 1 passed. | pass |
| AC-7 | Full `verify_phase` chain exits 0 and this file records each layer. | Chain exit **1** at the coverage step only (exact output in Commands); coverage file list is empty (no measurable production code — spec edge case). All other steps pass individually. This table/file records each layer. | partial |

## Evidence Paths

- `conductor/tracks/20261212-bootstrap-godot-project/verification/phase-1.md` — this file.
- `project.godot` — main scene, borderless fullscreen (`mode=3`), default font, no rendering overrides.
- `scenes/main.tscn` — placeholder `Node3D` root + `Label3D` (Fredoka Bold).
- `assets/fonts/Fredoka-SemiBold.ttf`, `assets/fonts/Fredoka-Bold.ttf`, `assets/fonts/OFL.txt` (+ generated `*.ttf.import`) — committed font files and OFL licence.
- `export_presets.cfg` — `Windows Desktop` preset targeting `builds/dino-yard-hub.exe`.
- `tests/test_main_scene.gd` — `GdToolsTest` smoke suite.
- `addons/gd-tools-test/`, `addons/gd-tools-coverage/`, `addons/gd-tools-editor/`, `gd-tools.toml`, `gdlintrc`, `gdformatrc` — gd-tools init artifacts.
- `.gd-tools/coverage/coverage.json` — generated coverage evidence (`"files": []`); gitignored generated output, not committed.
- `builds/dino-yard-hub.exe`, `builds/dino-yard-hub.pck` — exported artifacts verified on disk; gitignored, never committed.

## Deviations

- `project.godot`: created manually (minimal Godot 4.7 skeleton) **before** running `gd-tools init`, because gd-tools 0.10.0 `init` on an empty root fails with `project.godot not found`. `gd-tools init --non-interactive` then deployed its addons/configs successfully. Display/font/main-scene settings were applied to this file afterwards.
- `.gitignore`: modified by `gd-tools init` (outside Touches) to ignore `.gd-tools/` generated output. Smallest necessary change; `builds/` remains gitignored as before.
- `gd-tools.toml`, `gdlintrc`, `gdformatrc`: generated by `gd-tools init` at the repo root (outside the explicit Touches list, but they are the configs P1.T1.1 asks gd-tools init to deploy and FR-2 requires them).
- `icon.svg.import`, `assets/fonts/*.ttf.import`, `*.gd.uid`: generated by Godot import/test and committed alongside their resources (standard Godot practice); `icon.svg.import` sits outside the explicit Touches list.
- `icon.svg`: custom placeholder icon referenced by `project.godot`, instead of retaining the Godot default placeholder icon named in the spec assumption. Recorded as an accepted placeholder deviation during review (final branding is a later track per spec).
- `builds/.keep`: empty placeholder created locally inside gitignored `builds/` during export diagnosis; not committed (the whole `builds/` directory is gitignored).
- `.godot/`: generated editor/import cache left untracked and uncommitted by the executor; gitignored by the primary fix (`.gitignore` entry, see Primary verification below).

## Notes

- Task commits: `172a9e1` chore(godot): bootstrap project with gd-tools init; `29564d8` feat(bootstrap): add placeholder scene, Fredoka font and Windows export preset; `59ab6a3` test(bootstrap): add main scene smoke test. This evidence file is committed in a following `docs` commit, so the head SHA above is the last code/test commit.
- Fredoka files were committed exactly as pre-fetched by the primary (filenames verified on disk; hashes recorded above are those supplied in the brief). No font was substituted and nothing was re-downloaded. Hashes re-verified by the primary against the committed files during review (2026-12-12): all three match the values recorded in the AC-4 row above.
- `gd-tools init` did not modify `conductor/` or `.opencode/`.
- Placeholder scene carries no scripts, input handling, or gameplay logic (NFR-4); icon is a simple placeholder (final branding is a later track per spec).
- The coverage partial is the spec-documented edge case for near-zero new code: there is no production GDScript in this phase to measure, so the 80% gate cannot be met meaningfully. Later phases adding production code will have measurable coverage. No coverage figure was fabricated.

## Primary verification

Independently re-run by the primary agent after the executor's report (2026-12-12):

| Layer | Command | Exit | Summary |
| --- | --- | --- | --- |
| static | `gd-tools lint` | 0 | `[OK] No lint issues found.` |
| static | `gd-tools format --check` | 0 | `[OK] All 1 file(s) are formatted.` |
| unit | `gd-tools test` | 0 | 1 total, 1 passed, 0 failed (`[OK] All 1 test(s) passed.`). |
| unit/coverage | `gd-tools test --coverage --min 80` | 1 | `Coverage: 0.0% lines, 0.0% branches`; `.gd-tools/coverage/coverage.json` = `"files": []` — reproduced exactly. |
| import | `godot --headless --path . --import` | 0 | Headless import completes (exit verified via process exit code; PowerShell `$LASTEXITCODE` is unreliable for headless godot.exe in this shell). |
| export | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | Pre-existing exe/pck deleted first; both recreated by this run. |

**Coverage override (accepted by primary):** The 80% coverage gate reports no-data because this phase adds no production GDScript (only the smoke test and deployed gd-tools addons, both excluded from coverage), and NFR-4 forbids adding a placeholder script to manufacture measurable code. Per the spec edge case, this is recorded as a partial coverage result rather than a verified gate, and no coverage figure was fabricated. All other chain layers pass; AC-1, AC-2, AC-3, AC-4, AC-5, AC-6 pass, AC-7 is partial solely on the coverage no-data edge case. The `.godot/` editor cache is gitignored (primary fix, deviation recorded in the squash commit).
