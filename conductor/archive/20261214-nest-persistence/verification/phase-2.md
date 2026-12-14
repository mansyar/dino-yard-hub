# Phase 2 Verification — Nest Persistence (hatch, settle, restart, cap)

- Track: `20261214-nest-persistence`
- Phase: 2 (P2.T1–P2.T4)
- Date: 2026-12-14
- Branch: `t3/implement-nest-persistence-track`
- Base: `6a3a96f`
- Head: `1fb0cb2`
- Result: **PASS** — full verification chain green, exported exe smoke captured

Commits: `a337803` feat(baby) T1 · `b8af380` feat(station) T2 · `018e7bd` feat(hub) T3 · `1fb0cb2` test(nest) T4

## Commands

Exact brief chain (single `&&` run, PowerShell), then the exe assert:

| # | Command | Exit | Output |
|---|---------|------|--------|
| 1 | `gd-tools lint` | 0 | No lint issues found |
| 2 | `gd-tools format --check` | 0 | All 35 files formatted |
| 3 | `gd-tools test --coverage --min 80` | 0 | 161/161 passed; coverage 87.5% lines / 88.5% branches (gate 80%) |
| 4 | `godot --headless --path . --import` | 0 | import done (`.uid` files generated for new scripts/tests) |
| 5 | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | `manifest_verify: PASS (26 assets checked)` |
| 6 | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | export done; exe 109,177,856 bytes, rewritten during this chain |
| 7 | `Test-Path builds\dino-yard-hub.exe` | — | `True` |

Chain exit code: 0 (no retries needed on the final run). Intermediate per-task
runs during development: `tests/test_baby_dino.gd` 7/7, station+baby 27/27,
hub suites (nest/scene/doors/decoration) 44/44, persistence+baby+station 32/32.

Exported-build smoke: seeded `user://dino_yard_profile.json` with lessons 1–3
babies (spots 0–2) via a temporary headless `SaveService` script (deleted
afterwards), exported, launched `builds/dino-yard-hub.exe` windowed, waited
~9 s, captured the game window, stopped the process. Capture:
`exported-hub-nest.png` (full frame) and `exported-hub-nest-crop.png`
(2× crop of the nest quadrant). Exe stdout/stderr:
`exported-exe-run.log` / `exported-exe-run.err.log` (clean Vulkan start, no
script errors). The seeded profile was deleted after the smoke — no real
profile existed at that path beforehand.

## Acceptance criteria

| AC | Criterion | Evidence |
|----|-----------|----------|
| AC-2 | Lesson completion hatches a baby of the lesson species, including replays | `test_station_hatch_survives_restart_into_hub_nest` (hatch through the real `_start_celebration()` funnel), `test_repeated_hatch_adds_one_baby_per_completion`; station suite green in full run |
| AC-3 | Hatched baby settles in the hub nest and persists across restarts | `test_station_hatch_survives_restart_into_hub_nest`, `test_hub_rebuild_from_same_profile_restores_every_baby`, `test_build_hub_loads_saved_babies_settled_at_saved_spots`; exported-build capture shows settled babies in the nest corner |
| AC-4 | Settled baby idles/wanders at its spot and hops when walked up to and pressed | `test_walk_up_press_hops_nearest_baby`, `test_step_interaction_settles_babies_near_their_spots` (`test_hub_nest.gd`); `BabyDino` settle/follow/hop tests in `test_baby_dino.gd` |
| AC-5 | Nest caps at 12; at cap the celebration still plays and nothing spawns | `test_full_nest_blocks_station_hatch`, `test_hub_loads_a_full_nest_of_twelve_settled_babies` (`test_nest_persistence.gd`) |

Capture specifics: the full-frame capture shows the yard, all five doors, the
T. rex, and the nest corner at bottom-right. The crop shows the manifested
nest prop with the triceratops baby in front of it, sandy spot markers, and
the compsognathus baby at the right edge. The stegosaurus baby at spot 2
(x=9.3) sits just beyond the right frame edge at 1707×961 and is not visible
in this framing; spots 0–1 babies are clearly visible.

## Baby scales

Uniform per-species scale targeting ~1 m largest dimension (manifest measured
sizes): triceratops-base 0.16 (6.26 m → ~1.0 m), compsognathus-base 1.0
(0.998 m → ~1.0 m), stegosaurus-base 0.154 (6.491 m → ~1.0 m). Verified at
runtime from mesh AABBs in `test_baby_dino.gd`
(`test_babies_scale_to_about_one_metre` family). All three species use their
rigged Idle/Walk clips (looping forced like the rex path); unknown/missing
GLBs fall back to a procedural placeholder body and bob/hop motion.

## Nest spot layout

- Grid: 4 columns × 3 rows, origin (5.9, 0, 2.9), spacing 1.7 m → x ∈
  {5.9, 7.6, 9.3, 11.0}, z ∈ {2.9, 4.6, 6.3}; index = row×4 + col is the
  `SaveService` `nest_spot`.
- All 12 spots inside the fence (half-extents 14×10) and within
  `BABY_INTERACT_RANGE` (3.0 m) of the playable clamp (half-extents 10×6);
  worst case ≈1.05 m (`test_nest_spots_sit_inside_fence_and_reachable_from_clamp`).
- Source of truth: `nest_spots` / `nest_props` keys in
  `assets/polyfork/prehistoric-valley/hub-placements.json`.
  `Hub.build_nest_corner()` reads the file (computed-grid fallback if
  malformed); a test asserts JSON positions match `Hub.nest_spot_position()`.
  The keys live outside the `placements` array, so `PlacementsLoader` and the
  in-yard scenery count (10) are unchanged.
- Props: two manifested `dinosaur-nest-2be2b8` GLBs at scale 1.0 framing the
  corner — (4.9, 0, 1.7) rot 25° and (12.3, 0, 7.6) rot −40° — plus a sandy
  marker disc (r=0.55) per spot. Babies spawn settled at their saved spot
  under `Nest/NestBabies`.

## Deviations

- Hatch/step wiring lives in `BabyDino` statics (`hatch_following`,
  `step_station_babies`) with one-line calls from `ProgramStation`, instead
  of new station methods: `program_station.gd` sat at 999/1000 lines and the
  public-method lint budget was also exhausted; the refactor keeps the skill
  gates green without config changes.
- Pre-existing hub/station tests gained temp-profile isolation (unique
  `user://test_*.json` per build): once the hub/station started reading the
  save on build, the old tests would have read/clobbered the real player
  profile. No assertions were weakened.
- `BabyDino` follow arrival uses a small epsilon band
  (`FOLLOW_ARRIVE_EPSILON`): at float32 precision the final sub-µm advance
  never moved the position, so the baby would walk forever at the stop
  distance.
- OS screenshot capture twice caught the desktop (Windows foreground lock —
  the shell-launched exe could not steal focus from the running desktop app);
  the shipped capture uses `PrintWindow` on the occluded game window instead.
  No image was fabricated; see the AC-3 note on the spot-2 baby being out of
  frame.

## Notes

- Injection points: `ProgramStation.save_profile_path` (defaults to
  `SaveService.DEFAULT_PROFILE_PATH`); `build_station()` creates the service
  and attaches it via `cards_state.attach_save_service(...)`.
  `Hub.save_profile_path` likewise; `load_saved_babies()` builds
  `hub.save_service` and (re)spawns settled babies idempotently.
- Exported seeded-save location used for the smoke:
  `%APPDATA%\Godot\app_userdata\Dino Yard Hub\dino_yard_profile.json`
  (created for the smoke, deleted after; nothing pre-existing was touched).
- `SaveService` and `ProgramCards` contracts unchanged; no audio hooks, no
  parent panel, no sunset work (out of Phase 2 scope).
- Test-run artifacts cleaned: `*.png.import` sidecars under `conductor/**`
  and the generated `probe-assets.json` under
  `conductor/tracks/20261212-retire-asset-risk/` removed (the archived,
  tracked copy was left alone); temp test profiles removed from the Godot
  appdata folder. This evidence file was left uncommitted for the primary;
  the capture PNGs/logs (subagent-committed in `1fb0cb2`) were excluded
  from the phase squash per the state-file guard rule and are committed
  by the primary with the plan state commit instead.

## Primary verification

Independent re-run by the primary at squashed checkpoint `1b72a72`
(same tree as the subagent's `1fb0cb2`):

| Layer | Command | Exit | Summary |
| --- | --- | --- | --- |
| Lint | `gd-tools lint` | 0 | No lint issues found |
| Format | `gd-tools format --check` | 0 | All 35 file(s) are formatted |
| Tests + coverage | `gd-tools test --coverage --min 80` | 0 | 161 passed / 0 failed; coverage 87.5% lines, 88.5% branches (gate 80%) |
| Import | `godot --headless --path . --import` | 0 | OK (Godot 4.7.2.stable.mono) |
| Manifest gate | `godot --headless --path . -s tools/manifest_verify.gd` | 0 | PASS (26 assets checked) |
| Export | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` | 0 | Export done |
| Exe assert | `Test-Path builds\dino-yard-hub.exe` | — | `True` |

Guard (`phase_guard.py`, phase base `6a3a96f`): commits match the
subagent report, `can_squash: true`, no secret violations. The only
state-file violations were the subagent-committed capture artifacts —
resolved by excluding them from the squash (see above). Outside-
Touches files are `.uid` companions plus `tests/test_nest_persistence.gd`
— accepted. The primary viewed `exported-hub-nest.png` and the crop:
triceratops baby at the nest prop and compsognathus at the right edge
are visible with sandy spot markers; the stegosaurus at spot 2 is out
of frame, as recorded above. Test-run generated artifacts were
removed before the state commit.
