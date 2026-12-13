# Review Fix Round 1 — F1 (trivial-fix fast path)

- Finding: **F1 (Low)** — crater `roughness = 1.0` mutated the shared cached
  material from `_mat()` (cache keyed by color), so any future reuse of
  `Color(0.70, 0.43, 0.33)` would silently inherit roughness 1.0.
- Fix (`scripts/hub_decoration.gd`, `_build_volcano`): duplicate before
  mutating — `var lava_mat := _mat(Color(0.70, 0.43, 0.33)).duplicate() as StandardMaterial3D`,
  then `lava_mat.roughness = 1.0` on the duplicate. Visual result unchanged;
  shared cache entry keeps default roughness 0.9.
- Test (`tests/test_hub_decoration.gd`): in the volcano assertions — crater
  node builds; its mesh material albedo approx `Color(0.70, 0.43, 0.33)` and
  roughness 1.0; `decoration._mat(same color).roughness ≈ 0.9` (cache
  isolation regression guard). Material is read from the `CylinderMesh`
  (`_disc` sets `mesh.material`, not `material_override`).

## Checks (primary-run, post-fix)

| Command | Exit | Output |
|---|---|---|
| `gd-tools lint` | 0 | `[OK] No lint issues found.` |
| `gd-tools format --check` | 0 | `[OK] All 17 file(s) are formatted.` |
| `gd-tools test --coverage --min 80` | 0 | 74/74 passed, 0 failed; coverage gate ≥80 satisfied |

First test attempt failed on the new assertions (material read from
`material_override` instead of the mesh; exact float compare on 0.9) — fixed
in the assertions only, production fix unchanged; re-run green above.

Verdict after round 1: F1 resolved → **PASS** (no remaining findings).
AC-1 still pending this track's PR check (recorded after PR opens).
