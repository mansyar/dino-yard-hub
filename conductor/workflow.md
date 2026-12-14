# Project Workflow

## Guiding Principles

1. **The plan is the source of truth.** Every phase, task, result, checkpoint,
   and evidence link lives in `plan.md`.
2. **The tech stack is deliberate.** A change to the stack is recorded in
   `tech-stack.md` before the implementation depends on it.
3. **Verification is agent-executed.** The phase subagent runs the configured
   checks and writes evidence. The user is asked to manually verify only the
   human-only exceptions (milestone playtests, voice picks, hardware feel).
4. **Evidence over assertion.** A phase is complete only when the configured
   checks pass and the evidence file exists.
5. **No silent debt.** A finding is fixed, explicitly accepted with a reason, or
   tracked as an issue. It is never quietly ignored.
6. **Stay inside the phase contract.** `Touches` defines the expected blast
   radius. A required deviation is allowed, recorded, and reviewed.
7. **Non-interactive and CI-aware.** Prefer commands that terminate. Use
   `CI=true` for watch-mode tools where the ecosystem supports it.

## Workflow Config

```yaml
project:
  type: "godot-desktop-game"
  languages: ["GDScript", "Python"]
commands:
  setup: "gd-tools init"
  dev: "godot --path ."
  test: "gd-tools test"
  coverage: "gd-tools test --coverage --min 80"
  lint: "gd-tools lint"
  format: "gd-tools format --check"
  typecheck: "godot --headless --path . --import"
  build: "New-Item -ItemType Directory -Force builds | Out-Null; godot --headless --path . --export-release \"Windows Desktop\" builds/dino-yard-hub.exe; if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }"
  verify_phase: "gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --headless --path . --export-release \"Windows Desktop\" builds/dino-yard-hub.exe; if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }"
coverage:
  gate: 80
  scope: "new-code"
verification:
  layers: ["static", "unit", "integration", "smoke", "visual"]
  retry: 2
  manual_exceptions: ["dad+son milestone playtest verdict", "dad voice recording and generation picks by ear", "gamepad hardware feel at desk distance"]
git:
  base_branch: "main"
  fetch: true
  commit_style: "conventional"
  task_commits: true
  phase_squash: true
review:
  strict: true
  issues:
    enabled: true
    auto_create: false
    min_severity: "medium"
    group_low: true
    labels: ["tech-debt", "conductor"]
pr:
  enabled: true
  tool: "gh"
  base: "main"
  media: "always"
  watch_ci: true
  watch_timeout_minutes: 15
  merge_method: "merge"
agents:
  phase: "opencode:opencode-go/deepseek-v4.1-flash"
  reviewer: "antigravity:gemini-4-hydrogen"
tower:
  enabled: true
  max_parallel: 3
  report_mode: "queue"
  impl_model: "opencode:opencode-go/deepseek-v4.1-flash"
```

Notes on the config: the Windows export preset (`Windows Desktop`) and
`builds/` output path were created by track `20261212-bootstrap-godot-project`
(2026-12-12) and the export was verified headlessly. That track added no
production GDScript, so the coverage gate reported no-data (`files: []`) — an
accepted spec edge case, not a pass; later tracks with production code are
measured normally. `gd-tools.toml` ships generated coverage defaults
(`min_percent=0`); since track `20261212-retire-asset-risk` (2026-12-12)
`gd-tools.toml` itself carries `enabled=true, min_percent=80`, and the CLI
flag remains as belt-and-braces. `fetch: true` fetches before track
branching. `watch_ci` is on with a 15-minute cap. Since track
`20261214-debt-paydown` (2026-12-14) a pinned CI workflow exists at
`.github/workflows/verify.yml`: on `pull_request` and pushes to `main` it runs
lint, format check, coverage-gated tests, headless import, and the manifest
gate with Godot `4.7.2.stable.mono` + gd-tools `0.10.0` (no secrets). The
Windows export step is intentionally excluded there (mono templates install +
cross-export judged too fragile/slow for a PR gate) and stays verified
locally. Export precondition (learned in
track `20261212-retire-asset-risk`): `builds/` is gitignored and Godot does
not create parent directories for `--export-release`. The configured
build/verify commands therefore create `builds/` before exporting and assert
`builds/dino-yard-hub.exe` exists on disk afterwards; a bare exit code is not
proof (non-verbose runs can mask the failure).

## Development Commands

### Setup

```bash
gd-tools init
```

### Daily Development

```bash
# Open the project in the Godot editor (F5 runs the game)
godot --path .

# Run tests
gd-tools test

# Run coverage (gate: 80% on new code)
gd-tools test --coverage --min 80

# Lint
gd-tools lint

# Format check (gd-tools format without --check applies formatting)
gd-tools format --check

# Typecheck / import check (headless)
godot --headless --path . --import

# Build the Windows desktop export (create builds/ first: Godot will not
# create the parent directory, and a bare exit code is not proof — assert
# the exe exists afterwards; see the configured build command above)
New-Item -ItemType Directory -Force builds | Out-Null
godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe
if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }
```

### Before Committing

```powershell
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe; if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }
```

## Phase & Task Workflow

Implementation is executed one phase at a time by a phase subagent. The primary
agent owns `plan.md`, `metadata.json`, the registry, and review artifacts.

### Task Lifecycle

1. Read the phase contract in `plan.md`, the relevant requirements in `spec.md`,
   and the applicable style guides.
2. Work through the phase's tasks in order.
3. If the project uses test-first development, write or update the failing test
   before the implementation. If it does not, add or update tests alongside the
   behavior change.
4. Implement the smallest change that satisfies the task.
5. Run the targeted checks for the task.
6. Commit the task with a conventional commit message.
7. Report the task's status and commit SHA to the primary agent.

The subagent does **not** edit `plan.md`. The primary marks tasks complete after
it accepts the phase.

### Deviations

- If the phase goal requires a file outside `Touches`, make the smallest
  necessary change and record it in the report under `deviations`.
- If the work requires a product or design decision, stop and report `blocked`.
- Do not silently expand scope, add a dependency, or migrate unrelated code.

### Phase Completion

1. Run the phase's `Verification` command exactly as written in `plan.md`.
2. Run `verify_phase` when it is configured and different from the phase command.
3. Write the evidence file using the configured evidence path.
4. Return the structured report to the primary agent.
5. Do not merge, rebase, reset, push, open a PR, or edit Conductor state files.

## Verification Strategy

### Layers

- **Static:** `gd-tools lint`, `gd-tools format --check`, headless Godot import
  (typecheck), headless Windows export (build).
- **Unit:** gd-tools suites (`GdToolsTest`) for isolated logic — step execution,
  adaptive difficulty, timer/save logic.
- **Integration:** save/load JSON round-trip and Polyfork manifest-loader
  placement spawning, exercised headlessly by the same suites.
- **Smoke:** headless import succeeds and the Windows export is produced every
  phase; the exported exe actually launching is confirmed at milestone
  playtests.
- **Visual:** milestone playtests only — dad+son verdict plus a screenshot/clip
  captured into `.conductor/evidence/` and attached to the track PR (`pr.media:
  always`). No automated screenshot comparison.

Project-specific additions: asset phases run the repo manifest-verify script
(Polyfork ids, licence/credit lines, and real-metre sizes match the files on
disk); audio phases record ffmpeg loudness spot-check values in the phase
evidence.

### Commands

| Layer | Command | Required |
| --- | --- | --- |
| static | `gd-tools lint` + `gd-tools format --check` + `godot --headless --path . --import` | yes |
| unit | `gd-tools test` | yes |
| integration | `gd-tools test` (integration suites) | yes |
| smoke | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | yes |
| visual | milestone playtest (human; screenshot/clip evidence) | at milestones |

### Services and Fixtures

- **Services:** none (local desktop game; no server, ports, or containers).
- **Containers:** none.
- **Database:** none — local JSON save in `user://` (round-trip covered by integration suites).
- **Fixtures/seed data:** Polyfork manifest test fixtures and save-file fixtures under `tests/`.
- **Environment variables:** `POLYFORK_API_KEY` — optional, only when downloading kit zips/composed layouts; never committed.
- **Start/stop commands:** none.

### Pass Criteria

- Every required command exits `0`.
- The coverage gate (80%, new code) is met for the configured scope.
- Every acceptance criterion has a test or a documented evidence artifact.
- No new Critical or High review findings remain.
- Asset/audio phases additionally pass the manifest-verify / loudness checks
  described above.
- Milestone phases additionally carry a recorded dad+son playtest verdict.

### Evidence

Write a report to:

```text
conductor/tracks/<track-id>/verification/phase-<n>.md
```

Include: title; track, phase, date, branch, base and head commits; result
(`verified`, `failed`, `blocked`, or `partial`); a commands table (layer,
command, exit, summary); an acceptance-criteria table (ID, criterion, evidence,
status); evidence paths; deviations; and notes. Put binaries, screenshots, and
large reports under `.conductor/evidence/`; that directory is gitignored. The
report itself is committed with the track.

### Fallback Ladder

1. Run the full configured layer.
2. If a tool is missing (Godot binary, export templates, gd-tools CLI), report
   the exact missing piece; the setup command (`gd-tools init`, template
   install) is the documented remedy.
3. If it still cannot run, run the narrowest reliable subset and mark the phase
   `partial` with the reason.
4. Stop and ask the user (via the question tool) only for credentials, hardware, or an external
   approval.

### Retry Policy

- A failed check may be fixed and re-run at most **2** times.
- If it still fails, report `failed` with the command and output.
- Never mark a phase `verified` when a required check did not run.

### Human-Only Exceptions

- Dad+son milestone playtest verdict (fun, clarity, sound balance at maximum volume).
- Dad's voice recording sessions and generated-voice picks by ear.
- Gamepad hardware feel (stick/button ergonomics at desk distance).

## Quality Gates

Before a phase is accepted:

- [ ] Required tests pass
- [ ] Coverage gate is met for the configured scope (80%, new code)
- [ ] Lint and format checks pass
- [ ] Typecheck (headless import) passes
- [ ] Build (headless Windows export) passes
- [ ] Code follows the applicable `conductor/code_styleguides/`
- [ ] No secrets, credentials, or PII are introduced
- [ ] Public behavior is documented when it changed
- [ ] Evidence is written and linked in `plan.md`
- [ ] Milestone phases only: dad+son playtest verdict recorded

## Commit Guidelines

### Message Format

```text
<type>(<scope>): <description>

[optional body]

[optional footer]
```

### Types

- `feat`: new feature
- `fix`: bug fix
- `docs`: documentation only
- `style`: formatting
- `refactor`: behavior-preserving change
- `test`: tests only
- `chore`: maintenance

### Examples

```bash
git commit -m "feat(program-a-dino): add turn-left step card"
git commit -m "fix(hub): keep gamepad from reaching the parent panel"
git commit -m "test(manifest): verify Polyfork sizes against files on disk"
```

Task-level commits are made by the phase subagent. The primary squashes them
into one phase commit on acceptance, unless a foreign commit landed in the range.
The plan update is a separate state commit.

## Definition of Done

A track is complete when:

1. Every phase is `verified` with a checkpoint and evidence.
2. The integrated verification on the track branch passes.
3. Review is `PASS`, or every finding is fixed, accepted with a reason, or
   tracked as an issue. No Critical or High finding remains unresolved without an
   explicit user override recorded in `review.md`.
4. Post-review documentation sync is complete.
5. The registry and `metadata.json` show the track as complete.
6. When a remote exists, the branch is pushed. When `pr.enabled` is true, a PR
   is open (`pr_url` is set); if PR creation could not run, `pr_url` is null and
   the failure is reported in the completion message. When `pr.enabled` is
   false, no PR is expected.

## Local Builds

There is no deployment target in v1: playable builds are local Windows exports
(`builds/dino-yard-hub.exe`, gitignored). Release tagging/GitHub releases are a
post-v1 decision. A "shipped" build is broken only on the machine it was
exported for, so fixes follow the normal track flow on a branch from `main`.

## Emergency Procedures

### Critical Bug in a Playable Build

1. Create a hotfix branch from `main`.
2. Write a failing regression test.
3. Implement the minimal fix.
4. Run the full verification strategy.
5. Open a PR immediately; do not batch unrelated work.

### Data Loss (local save)

1. Stop writes to the `user://` save (parent-panel reset stays available).
2. Restore from the latest verified backup of the save file / repo state.
3. Verify the restored save loads and babies/progress match the last evidence.

### Security Breach (credentials/API key)

1. Rotate `POLYFORK_API_KEY` (and `gh` credentials if compromised).
2. Review access logs.
3. Purge the secret from history if it was ever committed, and record the
   incident and update the security procedure.

## Continuous Improvement

- Review this workflow after each track.
- Update commands and verification layers when the tooling changes.
- Record recurring review findings as process improvements.
- Keep the process as small as the project allows.
