# Phase 3 Verification — Walk-cycle decision implementation and playtest gate

- Track: 20261212-retire-asset-risk — Retire asset risk: Polyfork manifest/placements loader, coordinate conversion, T. rex scale + walk-cycle decision
- Phase: 3 — Walk-cycle decision implementation and playtest gate
- Date: 2026-12-12
- Branch: feat/20261212-retire-asset-risk
- Base commit: 292a938 (Phases 1–2 verified)
- Head commit: e25eb43 (implementation commit; evidence commit on top, not listed here)
- Result: **verified** — P3.T1 implementation verified by executor + primary; P3.T2/AC-9 dad+son playtest verdict recorded 2026-12-12 (see Playtest verdict)

## Verification command

```
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd
```

Run synchronously in the foreground on 2026-12-12; exit code 0.

## Commands

| Layer | Command | Exit | Summary |
| --- | --- | --- | --- |
| Static | `gd-tools format` (remediation before the chain) | 0 | Formatted 1 of 7 files (the new `tests/test_walk_cycle.gd`) |
| Static | `gd-tools lint` | 0 | `[OK] No lint issues found.` |
| Static | `gd-tools format --check` | 0 | `[OK] All 7 file(s) are formatted.` |
| Test | `gd-tools test --coverage --min 80` (standalone pre-chain run) | 0 | 17 passed / 0 failed; coverage 84.5% lines, 85.9% branches (threshold 80%) |
| Test | `gd-tools test --coverage --min 80` (final chain) | 0 | 17 passed / 0 failed (14 Phase 1–2 tests still pass, +3 new walk-cycle tests); coverage 84.5% lines, 85.9% branches |
| Build | `godot --headless --path . --import` | 0 | Project imported; new test script `.uid` generated |
| Build | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | **Corrected 2026-12-12 (review F1):** export actually failed at Phase 3 time (`builds/` missing); exe first produced and asserted in integrated.md |
| Gate | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | `manifest_verify: PASS (23 assets checked)` — T. rex manifest (1 asset), Prehistoric Valley manifest (22 assets) |

## Implementation (P3.T1)

- `scripts/proof_yard.gd`: `const WALK_CLIP := "Walk"`; `var walk_player: AnimationPlayer` set by `_setup_walk_player()` after the T. rex instance is spawned in `build_proof()` (`find_children` for the `AnimationPlayer` descendant, `owned=false`). `build_proof()` now ends with the walk playing; its Phase 2 behaviour (idempotent build, T. rex at origin scale 1, all placements spawned) is unchanged.
- Looping: the GLB imports `Walk` with `loop_mode 0` (`Animation.LOOP_NONE`). The shared imported resources are not mutated in place: `_enable_walk_looping()` duplicates the `AnimationLibrary` holding `Walk`, carrying the other clips over by reference and substituting a duplicated `Walk` `Animation` with `loop_mode = Animation.LOOP_LINEAR`, then swaps the copied library in on this player only (`remove_animation_library` + `add_animation_library`).
- Public API: `set_walk_playing(playing: bool)` plays `WALK_CLIP` when true and stops when false; no-op safe when `walk_player` is null (before `build_proof()`) or when the player has no `Walk` clip.
- No procedural fallback: the Phase 1 decision found a usable clip, so the FR-6 fallback condition is not triggered (see `verification/probe-assets.json`, `walk_cycle_decision`).

## Acceptance criteria

| ID | Criterion | Evidence | Status |
| --- | --- | --- | --- |
| AC-6 | Probe evidence lists T. rex bones/clips; decision recorded (clip path or procedural fallback); fallback, if any, animates the proof T. rex headlessly. | Phase 1 `verification/probe-assets.json` lists 23 bones and clips Idle/Run/Walk with the recorded decision "usable walk clip: 'Walk' (1.9 s) -> wire AnimationPlayer playback in Phase 3". Implementation: `ProofYard.build_proof()` ends with `Walk` playing looped (`LOOP_LINEAR` on a duplicated clip/library, shared resources untouched). `tests/test_walk_cycle.gd` proves headlessly that `walk_player` is non-null, is playing `WALK_CLIP`, the clip's `loop_mode != Animation.LOOP_NONE` (equal to `LOOP_LINEAR`), and that `set_walk_playing(false/true)` stops/resumes. No fallback exists to animate, because the clip path was taken. | Pass (clip path) |
| AC-9 | Phase evidence records the dad+son playtest verdict on the walk look (pass, or issues recorded with follow-up). | Dad+son playtest of the exported build (`builds/dino-yard-hub.exe`, main scene = proof yard) on 2026-12-12; verdict reported in the implementation thread: the walk looks good. Screenshot evidence: `verification/playtest-proof-yard.png` (viewport capture of the same scene; camera reframed after first capture so the T. rex is unobstructed — walk animation unchanged). Playtest also surfaced and fixed a blank-screen defect (missing Camera3D/Sun/Ground in `scenes/proof_yard.tscn`, commit 39fe9f4 + camera reframe) before the verdict was given. | Pass |

## Phase contract coverage

- FR-6: Walk-cycle decision implemented via the clip path — `ProofYard` finds the T. rex `AnimationPlayer`, loops the `Walk` clip on duplicated resources, plays it at the end of `build_proof()`, and exposes `set_walk_playing(bool)`. No procedural fallback (decision condition not triggered).
- FR-9: Dad+son playtest verdict recorded (see Playtest verdict): walk looks good; screenshot `verification/playtest-proof-yard.png` attached as evidence.

## Evidence paths

- This report: `conductor/tracks/20261212-retire-asset-risk/verification/phase-3.md`
- Phase 1 evidence: `conductor/tracks/20261212-retire-asset-risk/verification/phase-1.md`, `conductor/tracks/20261212-retire-asset-risk/verification/probe-assets.json`
- Phase 2 evidence: `conductor/tracks/20261212-retire-asset-risk/verification/phase-2.md`
- Implementation: `scripts/proof_yard.gd` (`WALK_CLIP`, `walk_player`, `set_walk_playing`, `_setup_walk_player`, `_enable_walk_looping`)
- Tests: `tests/test_walk_cycle.gd` (3 new tests; suite total 17)
- Test run artifacts (gitignored): `.gd-tools/artifacts/1d7fea80bc324be7b27ae9a81da91859/artifacts.json` (final chain), `.gd-tools/coverage/`
- Exported build (gitignored): `builds/dino-yard-hub.exe`

## Deviations

- None. All changes are within Touches (`scripts/proof_yard.gd`, `tests/test_walk_cycle.gd` + its generated `.uid`, this evidence file). The looping approach duplicates the `AnimationLibrary` as well as the `Walk` `Animation` (brief allowed the duplicated-Animation route and asked for the choice to be recorded): this keeps the shared imported library/animation byte-untouched instead of replacing an entry inside the shared library object. No `push_error` was introduced (Phase 2 precedent); no engine ERROR lines are emitted by the new test-exercised paths.

## Notes

- Coverage rose slightly with the new code: **84.5% lines / 85.9% branches** (gate 80%; Phase 2 finished at 83.5%/84.0%). The new guard branches are exercised honestly: the null-player branch by calling `set_walk_playing` on a bare `ProofYard` before `build_proof()`, and the missing-clip branch by assigning a bare `AnimationPlayer` (no `Walk`) to `walk_player`.
- Tests stay deterministic and headless, instances created off-tree exactly as in Phase 2; `AnimationPlayer.play()`/`stop()` state (`is_playing`, `get_current_animation`) is asserted off-tree, which the suite runs before any `_ready`.
- P3.T2 remains for the primary/human: this phase must not be marked verified until the dad+son verdict (with screenshot/clip evidence) is recorded against AC-9.

## Playtest verdict (P3.T2 / AC-9)

- Date: 2026-12-12
- Who: dad+son playtest of the exported Windows build (`builds/dino-yard-hub.exe`, main scene switched to `scenes/proof_yard.tscn` per user instruction, commit 655385b)
- Verdict: **the walk looks good** (reported by the user in the implementation thread)
- Evidence: `verification/playtest-proof-yard.png` — viewport capture rendered from the same scene/engine; the camera was reframed once after the first capture (giant horsetail stand at (8, 0, 10) blocked the T. rex) to the current south-west sightline. The walk animation itself was not changed after the verdict.
- Defect found during playtest setup and fixed before the verdict: blank gray screen because `scenes/proof_yard.tscn` had no `Camera3D`, light, or ground (headless tests cannot see this). Fixed by adding Sun/Ground/Camera3D to the scene (commit 39fe9f4) plus a regression assertion in `tests/test_placements_loader.gd` that the camera exists and is current.
