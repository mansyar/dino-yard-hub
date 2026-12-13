# Integrated Verification — 20261214-debt-paydown

- Date: 2026-12-14
- Head verified: `5c772622709c595786e533beff8f512b6c754fd7` (phase squash commit; phase base `573862f395116e85136b00ab2ade8d9984698196`)
- Environment: Windows 11, Godot `4.7.2.stable.mono.official.ed1daf0bf`, gd-tools `0.10.0`
- Layers (per `conductor/workflow.md`): static, unit, integration, smoke, visual

## Results

| Layer | Check | Command | Result |
|---|---|---|---|
| static | lint | `gd-tools lint` | Exit 0 — `[OK] No lint issues found.` |
| static | format | `gd-tools format --check` | Exit 0 — `[OK] All 17 file(s) are formatted.` |
| unit | tests + coverage gate | `gd-tools test --coverage --min 80` | Exit 0 — 74/74 passed, 0 failed (3.28s); coverage gate ≥80 satisfied (phase run measured 92.5% lines / 91.1% branches) |
| integration | headless import (typecheck) | `godot --headless --path . --import` | OK (`$? = True`; no errors) |
| integration | manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | `manifest_verify: PASS (23 assets checked)` |
| smoke | Windows export | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | OK (`$? = True`); exe asserted on disk: `dino-yard-hub.exe` 109,177,856 bytes + `dino-yard-hub.pck` 6,948,716 bytes, fresh timestamp |
| visual | hub before/after | `godot --path . res://tools/capture_hub.tscn -- capture=...` (fixed camera) | Pass — `phase-1-before.png` vs `phase-1-after.png`: framing identical, crater disc muted (material-only change) |

## Notes

- Full chain re-run fresh at the squashed phase HEAD (not inherited from the
  executor's pre-squash commits).
- AC-1 (green PR check on this track's own PR) is proven after PR creation and
  recorded in `phase-1.md` / `review.md`.
- Export excluded from CI per FR-1 with rationale in `.github/workflows/verify.yml`;
  verified locally here (smoke layer).
