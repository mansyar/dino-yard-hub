## Summary

Hatched baby dinosaurs and lesson unlocks now persist across restarts in a versioned `user://` JSON profile, so a child's progress survives quitting the game. Completing a lesson hatches one manifested Polyfork baby species that follows the rex and hops on the button; settled babies idle and wander in a new hub nest corner, and a parent reset clears the profile back to fresh. Everything the playtest rounds taught us about making the follow/motion legible is included.

## Track

- **ID:** `20261214-nest-persistence`
- **Type:** feature
- **Spec:** [`conductor/archive/20261214-nest-persistence/spec.md`](conductor/archive/20261214-nest-persistence/spec.md)
- **Plan:** [`conductor/archive/20261214-nest-persistence/plan.md`](conductor/archive/20261214-nest-persistence/plan.md)
- **Review:** [`conductor/archive/20261214-nest-persistence/review.md`](conductor/archive/20261214-nest-persistence/review.md)

## What happened

| Phase | Goal | Result | Checkpoint | Notes |
| --- | --- | --- | --- | --- |
| 1: Persistence data layer | `SaveService`, durable unlocks, three baby species | verified | `1e7f756` | Fresh-on-missing/corrupt/newer-schema; save-on-change; cap 12; manifest gate extended for the new kit |
| 2: Hatch, follow, nest | Hatch on lesson, follow/settle/hop, hub nest corner | verified | `1b72a72` | Nest spots from `hub-placements.json`; restart test; exported-build seeded-save smoke |
| 3: Dad+son playtest (AC-8) | Human gate | verified | `ae931c9` | Seven sessions; every check a quoted dad verdict, no waiver |
| R1: Walk, not slide | Calibrate Walk cadence, larger babies | verified | `4fb3739` | Dad: "sliding, not walking"; runtime scale ~1.35 m, manifests unchanged |
| R2: Real walk cycles | Blender-authored limb-animated Walk | verified | `b74a9f7` | Root cause amplitude-at-baby-scale; new 1.0 s clips, bones proven moving in Godot |
| R3: Calm cadence | Stride fraction 1.0 → 2.0 | verified | `0bb1d19` | Dad: "cadence is so FAST" |
| R4: Diagnose speed | Shipped-pck proof + follow speed 3.0 → 1.5 m/s | verified | `f4f5969` | Proved R3 build was live; visible event rate was 2–4× headline cadence |
| R5: Duty cycle | Restart hysteresis + GO staging | verified | `f995e71` | Station Walk duty 63–70% → 100%; pck-proven cadence halving |
| R6: Hub settle | Fixed-waypoint settle + 1.2 s idle | verified | `66efb1a` | Dad: "in hub, they look jittering"; transitions ~40/s → ~1/s |
| R7: Review fixes | F1–F3 | verified | `50ec260` | Four new tests each proven to fail pre-fix |

## Requirements

- [x] `FR-1` — versioned `user://` JSON profile, fresh on missing/corrupt/newer, save on every change (tests: `tests/test_save_service.gd`, `tests/test_persistence_review_fix.gd`)
- [x] `FR-2` — hatch one species per lesson on completion, replays included, cap 12 celebration-only (tests: `tests/test_program_station.gd`, `tests/test_nest_persistence.gd`)
- [x] `FR-3` — saved babies restored at their nest spots after restart (test: `tests/test_nest_persistence.gd`, `tests/test_hub_nest.gd`)
- [x] `FR-4` — settled babies idle/wander; walk-up + button hops/wiggles (tests: `tests/test_baby_dino.gd`, `tests/test_hub_nest.gd`)
- [x] `FR-5` — cap at 12: celebration still plays, no fail state (test: `tests/test_nest_persistence.gd::test_full_nest_blocks_station_hatch`)
- [x] `FR-6` — three manifested Polyfork baby species, measured, credited (manifest gate: `tools/manifest_verify.gd`)
- [x] `FR-7` — baby-sized (~1.35 m) readable walk while following (test: `tests/test_baby_dino.gd`)
- [x] `FR-8` — parent reset clears babies + unlocks and persists (tests: `tests/test_save_service.gd`, `tests/test_persistence_review_fix.gd`)
- [x] `FR-9` — durable unlocks supersede session statics on load (test: `tests/test_program_cards.gd`)
- [x] `NFR-1` — save/load never crashes on bad data or failed writes
- [x] `NFR-2` — tests use temp profiles; the real player profile is never touched
- [x] `NFR-3` — no per-frame I/O; save on change only
- [x] `NFR-4` — automated suite ≥ 80% coverage on new code
- [x] `NFR-5` — truthful manifest sizes/triangles/licence; no secrets (`POLYFORK_API_KEY` env-only, never committed)
- [x] `AC-1` … `AC-7`, `AC-9`, `AC-10` — see `verification/phase-3.md` / `integrated.md`
- [x] `AC-8` — dad+son playtest: hatch discovery "yes", follow clarity pass, nest after restart "yees", walk-up "Yes, it hops", size "Size is right now", child's words "The baby is walking"

## Verification

| Layer | Command | Result | Evidence |
| --- | --- | --- | --- |
| unit + coverage | `gd-tools test --coverage --min 80` | pass — 177/177, 82.0% lines / 84.2% branches | `conductor/archive/20261214-nest-persistence/verification/integrated.md` |
| lint | `gd-tools lint` | pass | same |
| format | `gd-tools format --check` | pass (38 files) | same |
| import | `godot --headless --path . --import` | pass | same |
| manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | PASS — 26 assets | same |
| build | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` + exe assert | pass | same |

CI (`.github/workflows/verify.yml`) runs lint, format, coverage tests, headless import and the manifest gate; the Windows export is verified locally only.

## Media

Playtest evidence is committed under `conductor/archive/20261214-nest-persistence/verification/` (captures at their phase checkpoints):

![Hub settle after R6: babies step then genuinely idle](https://github.com/user-attachments/assets/29871bf0-bb41-41e4-8265-80040ff369f0)
![R3 vs R4 walk A/B, same 10 s fixed line](https://github.com/user-attachments/assets/f2f34f52-35a4-4b3c-8a5d-06b57f94958d)

## Review

- **Verdict:** `PASS`
- **Rounds:** 2
- **Fixed:** 3 findings (F1 Medium, F2 Medium, F3 Low — Phase R7)
- **Accepted/deferred:** 0 (see `review.md`)

## Deviations and risks

- Manifest gate list and asset-probe counts extended for the new three-species kit (required by FR-6; manifests themselves follow the rex pattern exactly).
- Walk/settle mechanics live partly in `BabyDino` statics and new sibling test files because `program_station.gd` / `test_program_station.gd` sit at gd-tools lint line/method caps; no lint config was weakened.
- R1–R6 were dad-driven fix rounds on game feel; each was machine-verified before re-playtest, and R7 fixes touched only the data layer (zero diff in movement/staging constants).
- Playtest captures are committed (pck grows ~1.4 MB); `builds/` stays gitignored/uncommitted.
- `product.md` "Delivered" bullet intentionally not added — product-doc changes need explicit user approval (the capability is already promised in `product.md` scope).
- Known follow-ups out of scope: parent panel UI (RM-8), audio hooks (RM-9), station camera reframing (deferred to a future playtest decision).

## Follow-ups

- none filed (RM-8 and RM-9 own the deferred work)

## Rollback

```bash
# Merge commit
git revert --no-edit -m 1 <merge-commit>

# Squash commit
git revert --no-edit <squash-commit>
```

Save-data note: the profile lives at `user://dino_yard_profile.json` (schema v1, fresh fallback). Reverting leaves an old save file behind; deleting it resets the profile, and no migration is needed because unreadable profiles load fresh.
