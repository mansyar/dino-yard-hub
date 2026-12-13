# Review: Debt paydown: CI checks on PRs, final app icon, volcano crater soften

- **Track:** `20261214-debt-paydown`
- **Type:** `chore`
- **Branch:** `t3/debt-paydown`
- **Range:** `4e665553dff851d927e56db6a3cdd992d18d7d74..3c07520c02a3c6c5e1af34b7fb30ea439ec34974`
- **Date:** 2026-12-14
- **Verdict:** `PASS`

## Summary

All FR/NFR requirements are implemented and the full local chain is green;
AC-1 awaits this track's own PR check by design (not blocking this pre-PR
review). One Low finding: the crater roughness tweak mutates the shared cached
material from `_mat()` instead of a per-use copy — latent fragility with no
current functional impact. Fixed in round 1 via the trivial-fix fast path
(see History).

## Verification

Integrated results reused (zero application-code changes since integrated
commit `9b10c47`); evidence: `verification/integrated.md`, `verification/phase-1.md`.

| Layer | Command | Result | Evidence |
| --- | --- | --- | --- |
| static | `gd-tools lint` | pass (exit 0) | integrated.md |
| static | `gd-tools format --check` | pass (exit 0, 17 files) | integrated.md |
| unit | `gd-tools test --coverage --min 80` | pass (74/74; 92.5% lines / 91.1% branches) | phase-1.md, integrated.md |
| integration | `godot --headless --path . --import` | pass | integrated.md |
| integration | `godot --headless --path . -s tools/manifest_verify.gd` | pass (23 assets) | integrated.md |
| smoke | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | pass (exe+pck asserted) | integrated.md |
| visual | fixed-camera before/after captures | pass (framing identical) | phase-1-before/after.png |
| CI | GitHub `Verify` check on this track's PR (AC-1) | pass | PR #4 run 49117551233 green on `32d6515`: https://github.com/mansyar/dino-yard-hub/actions/runs/49117551233 (3 workflow-environment fixes, no checks weakened) |

## Requirements

| ID | Implemented by | Verified by | Status |
| --- | --- | --- | --- |
| FR-1 | P1.T1 | `.github/workflows/verify.yml`, phase-1.md, integrated.md | partial (AC-1 pending PR run) |
| FR-2 | P1.T2 | `icon.svg`, `project.godot:15`, integrated.md | covered |
| FR-3 | P1.T3 | `scripts/hub_decoration.gd:344-345`, tests, integrated.md | covered |
| NFR-1 | P1.T1 | `verify.yml:30,32-38` (exact pins) | covered |
| NFR-2 | P1.T1 | integrated.md | partial |
| NFR-3 | P1.T2 | `icon.svg`, phase-1.md | covered |
| NFR-4 | P1.T3 | `hub_decoration.gd:344-345`, integrated.md | covered |
| AC-1 | P1.T1 | `verify.yml` (local equivalents green) | partial — pending PR check |
| AC-2 | P1.T2 | `icon.svg`, `project.godot`, phase-1.md | covered |
| AC-3 | P1.T3 | before/after screenshots | covered |
| AC-4 | P1.T3 | integrated.md (full chain) | covered |

## Findings

### Critical

- <none>

### High

- <none>

### Medium

- <none>

### Low

- **F1 — Crater roughness mutates shared cached material**
  - **File:** `scripts/hub_decoration.gd:344-345`
  - **What:** `lava_mat.roughness = 1.0` mutates the shared cached material returned by `_mat()` (cache keyed only by color, lines 429-437), despite the evidence describing it as per-instance. No current functional impact: the crater color is unique in the file and `build_decoration()` is idempotent, so the crater is the only user of that cache entry today.
  - **Why:** Latent fragility — any future surface reusing `Color(0.70, 0.43, 0.33)` via `_mat()` silently inherits roughness 1.0 instead of the default 0.9.
  - **Fix:** Duplicate before mutating: `var lava_mat := _mat(Color(0.70, 0.43, 0.33)).duplicate() as StandardMaterial3D`, then set roughness on the duplicate. (Validated by primary against `_mat()` lines 429-437.)
  - **Requirement:** FR-3
  - **Test gap:** Assert in tests that the Crater material roughness is 1.0 while a fresh `_mat()` for the same color retains 0.9 — added in round 1 where supportable.

## Overrides

- <none>

## Plan compliance

Single phase; T1/T2/T3 match the diff exactly (only `verify.yml`, `icon.svg`,
and 2 crater lines changed; `gd-tools.toml`, `project.godot`, hub movement code
untouched). FR-1 export exclusion documented in the workflow (`verify.yml:55-61`)
and `phase-1.md`, satisfying the conditional. AC-1 must still be recorded with
the PR run outcome before completion.

## Out of scope

- `conductor/product-guidelines.md` and `conductor/tech-stack.md` do not exist in
  this repo (noted, not chased).
- Binary screenshots/exe excluded from code review per noise rules.
- Pre-existing untracked `conductor/tracks/20261212-retire-asset-risk/` directory
  (foreign work from an earlier track) left untouched.

## Debt

- <none — F1 fixed in round 1>

## Doc sync

`updated` — `conductor/workflow.md` synced pre-review (commit `3c07520`):
"no CI workflow exists yet" replaced with the pinned-workflow description.
`conductor/product.md` has no CI/icon prose to update.

## History

| Round | Verdict | Critical | High | Medium | Low | Fixed |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | PASS WITH FINDINGS | 0 | 0 | 0 | 1 | 1 (F1, trivial-fix fast path; see verification/phase-R1.md) |
