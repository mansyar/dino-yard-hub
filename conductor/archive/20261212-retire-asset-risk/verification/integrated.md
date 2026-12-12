# Integrated Verification — Retire asset risk

- Track: 20261212-retire-asset-risk — Retire asset risk: Polyfork manifest/placements loader, coordinate conversion, T. rex scale + walk-cycle decision
- Date: 2026-12-12
- Branch: feat/20261212-retire-asset-risk
- Base: main @ 7f86e7dd120a9b6e390eb61fe1159405635428ea
- Head: efeadf7 (pre-integration commits; this file committed on top)
- Result: **pass** — full chain exit 0 on the integrated tree; all phases verified.

## Commands

Exact workflow chain, run synchronously in the foreground by the primary:

```
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd
```

| Layer | Exit | Summary |
| --- | --- | --- |
| Static | 0 | `gd-tools lint`: no issues. `gd-tools format --check`: all 7 files formatted. |
| Test | 0 | 17/17 tests pass; coverage 84.5% lines / 85.9% branches vs committed 80% gate in `gd-tools.toml`. |
| Build | 0 | `godot --headless --path . --import` clean; Windows Desktop export produced `builds/dino-yard-hub.exe` (104.1 MB, timestamp refreshed this run — asserted on disk, gitignored). |
| Gate | 0 | `manifest_verify: PASS (23 assets checked)` — T. rex manifest (1), Prehistoric Valley manifest (22), sizes within 0.1 m, triangle counts exact, credit lines present. |

## Acceptance criteria (cross-phase)

| ID | Criterion | Evidence | Status |
| --- | --- | --- | --- |
| AC-1 | Manifest files exist for T. rex and Prehistoric Valley with id, path, measured size, tris, rig notes, credit line per asset | Phase 1: `assets/polyfork/*/manifest.json` (23 assets, measured values, credit lines); gate green | Pass |
| AC-2 | Every manifest GLB path resolves to a committed file under `assets/polyfork/` | Phase 1: 23 GLBs committed under `assets/polyfork/tyrannosaurus-rex/`, `assets/polyfork/prehistoric-valley/` with stable ids/paths; gate resolves every path | Pass |
| AC-3 | Prehistoric Valley placements spawnable via loader | **Downgraded per spec fallback**: no `POLYFORK_API_KEY` in environment and kit `prehistoric-valley-8638dc` has no composed layout; hand-authored placements subset (26 entries) in `assets/polyfork/prehistoric-valley/placements.json`, spawned by `PlacementsLoader`. Recorded in Phase 1/2 evidence; full-kit composed fetch not claimed. | Pass (fallback subset) |
| AC-4 | Identity coordinate mapping (three.js y-up → Godot y-up) measured | Phase 2: `tests/test_placements_loader.gd` asserts position/yaw/scale per entry within 0.001 | Pass |
| AC-5 | T. rex catalogue values confirmed against measured | Phase 1: measured 2.2 × 4.5 × 7.67 m, 2890 tris — catalogue exact (`verification/probe-assets.json`) | Pass |
| AC-6 | Walk-cycle decision recorded and implemented | Probe decision "usable walk clip" (Phase 1); `Walk` wired looped in `scripts/proof_yard.gd` (Phase 3, commit e25eb43), test-proven headlessly | Pass |
| AC-7 | Manifest-verify hard gate, incl. negative case | Phase 1: `tools/manifest_verify.gd` PASS (23 assets); negative case test-backed via shared statics | Pass |
| AC-8 | Coverage gate committed at real 80% | Phase 2: `gd-tools.toml` `enabled=true, min_percent=80`; integrated run 84.5% lines | Pass |
| AC-9 | Dad+son playtest verdict on walk look | Phase 3: verdict "looks good" recorded 2026-12-12 with screenshot `verification/playtest-proof-yard.png` | Pass |

## Phase evidence

- Phase 1: `verification/phase-1.md` + `verification/probe-assets.json` (verified)
- Phase 2: `verification/phase-2.md` (verified)
- Phase 3: `verification/phase-3.md` incl. Playtest verdict section (verified)

## Notes / observations for review

1. **Export path precondition:** Godot's `--export-release` fails (exit 1, "given export path doesn't exist") when `builds/` is absent, and `builds/` is gitignored. During Phase 1–3 the directory was missing and non-verbose runs masked the failure behind exit 0 in captured output; phases asserted export success without an on-disk exe. Fixed locally (directory created); integrated run asserts the exe exists. Fixed in review round 1: the workflow build/verify_phase commands in `conductor/workflow.md` now create `builds/` before exporting and assert `builds/dino-yard-hub.exe` exists afterwards; phase-1/2/3 export rows carry correction notes.
2. **Materials render white/gray:** Polyfork GLB vertex colors are not applied as albedo by the Godot import in this project, so models render uncolored (visible in `playtest-proof-yard.png`). Visual only; outside this track's scope (scale/coordinates/walk decision), recorded here for the reviewer/follow-up.
3. `project.godot` main scene now points at `scenes/proof_yard.tscn` (user-directed for the playtest, commit 655385b); `scenes/main.tscn` placeholder remains and its test loads it by path.

## Post-review re-verification (round 1, 2026-12-12)

After the conductor-reviewer findings (F1–F5, zero Critical/High) were fixed, the full chain was re-run on the fixed code, including a clean-tree export check (`builds/` removed first):

- lint exit 0; format `--check` exit 0; tests 20/20 pass (3 new suites cases for F2/F3/F4); coverage 84.5% lines / 86.2% branches vs `--min 80`; import exit 0.
- Export: `builds/` recreated by the amended chain step, export via `rtk proxy` (raw exit code — harness-filtered invocations can mask native exit codes/quoting around the `"Windows Desktop"` preset), real exit 0, exe asserted on disk (104.1 MB, fresh timestamp).
- Gate: `manifest_verify: PASS (23 assets checked)`.
- F4 visual proof: `verification/playtest-proof-yard-colored.png` — viewport capture after enabling `vertex_color_use_as_albedo` on spawned models; T. rex and valley pieces now render in their Polyfork vertex colours (previously white/gray in `playtest-proof-yard.png`).
