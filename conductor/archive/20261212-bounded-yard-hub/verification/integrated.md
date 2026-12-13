# Integrated Verification — Bounded yard hub

- Track: 20261212-bounded-yard-hub
- Date: 2026-12-13
- Branch: t3/bounded-yard-hub
- Head verified: `b3f310a` (Phase 3 closure state commit); code checkpoint `6bd004c`
- Base: `7e8dacb814e22c5e4d3f88ab7d455d38d8133502`

## Exact plan verification chain (re-run at closure head)

Command (verbatim from plan):

```
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd; if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }
```

Result: **PASS (exit 0)**

- Lint: no issues
- Format: all 19 files formatted
- Tests: 74/74 passed, 0 failed, 0 skipped
- Coverage: 92.3% lines / 91.1% branches (gate 80%)
- Headless import: OK (Godot 4.7.2.stable.mono)
- Windows export: `builds/dino-yard-hub.exe` produced
- `manifest_verify: PASS (23 assets checked)` (1 T. rex + 22 Prehistoric Valley)

## Acceptance-criteria walk

| AC | Criterion | Evidence | Result |
|---|---|---|---|
| AC-1 | InputMap exposes move (stick axes + WASD/arrows) and interact (gamepad button + Space/Enter) actions at 0.2 deadzone; headless test reads the actions back | `verification/phase-1.md` (input suite) | pass |
| AC-2 | Main scene is the hub; hub-build test spawns the T. rex with vertex-colour materials plus scenery, and proof-yard tests still pass | `verification/phase-1.md` (scene suite); whole-track diff contains no proof-yard files | pass |
| AC-3 | Bounds clamp: attempted movement out on all four sides, both diagonals and corners leaves the T. rex inside the yard rectangle | `verification/phase-1.md` (movement suite) | pass |
| AC-4 | Stick vector maps to camera-relative heading, turning converges, AnimationPlayer is Walk while moving and Idle while stopped | `verification/phase-1.md` (movement suite) | pass |
| AC-5 | Five locked doors with legible one-word signs | `verification/phase-2.md` (door/sign tests) | pass |
| AC-6 | Nearest door steady highlight; wiggle; doors never open (incl. PROGRAM) | `verification/phase-2.md` | pass |
| AC-7 | No timer/score/fail/quit path; no banned words | `verification/phase-2.md` (grep + banned-words tests) | pass |
| AC-8 | Dad+son playtest: feel + child paraphrase (FR-8, human gate) | `verification/phase-3.md`: #4 "looks good"; #1 #2 #3 #5 #6 "eeverything feel good"; #7 child verbatim "Move the stick" (all 2026-12-13, dad via control tower) | pass |

## Phase evidence index

- Phase 1 (hub foundation): `verification/phase-1.md`, checkpoint `b72f2a1`
- Phase 2 (doors/signs/interaction): `verification/phase-2.md`, checkpoint `58e9966`
- Phase 3 (playtest gate): `verification/phase-3.md`, checkpoint `6bd004c`
  - Fix round 1 (decoration), fix round 2 (polish), and the user-directed
    asset-sourcing fix (Polyfork vegetation, hub-local placements) are
    recorded in `phase-3.md`; each re-ran the exact chain green.
  - Screenshots: `phase-3-before.png`, `phase-3-after.png`,
    `phase-3-round1-before.png`, `phase-3-round2-after.png`,
    `phase-3-assets-before.png`, `phase-3-assets-after.png`

## Notes / known residuals (human-accepted at the gate)

- Two pre-existing shared-kit tall trees flanking the doors exit the top
  of frame (authored valley placements; left untouched to protect the
  proof yard).
- The volcano's small warm-tinted crater disc remains.
- Phase 1 noted a one-off export timing race (final existence assert
  raced the exporter); re-runs passed consistently since.

## Result

**PASS** — all phases verified, AC-1..AC-8 pass, exact chain green at
the closure head. Ready for conductor-review.
