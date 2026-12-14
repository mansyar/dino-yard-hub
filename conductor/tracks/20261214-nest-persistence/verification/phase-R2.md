# Phase R2 — Blender walk cycle (fix round for AC-8 check #2)

Result: machine evidence only. **AC-8 pending dad+son re-playtest** — no
verdict is claimed here.

Commits: `52fa824 fix(baby): author Blender walk cycles and export
limb-animated GLBs` (R2.T1) + the R2.T2 test commit on
`t3/implement-nest-persistence-track`.

## Diagnosis (per species, old clips)

Blender 5.2 via MCP: imported each GLB, sampled existing Walk pose-bone
world positions. All rigs named `body`, forward −Y, up +Z.

| species | old Walk | foot fore/aft (adult) | foot lift (adult) | hips bob | at baby scale |
|---|---|---|---|---|---|
| triceratops-base | 0–33.6f @24fps = 1.4 s | 0.76–0.82 m | 0.17–0.20 m | 0.029 m | swing 0.16–0.18 m, lift ~0.043 m, FOLLOW speed_scale 3.11 |
| compsognathus-base | 0–19.2f = 0.8 s | 0.26–0.27 m | 0.047–0.049 m | 0.008 m | swing ~0.35 m, lift ~0.065 m, speed_scale 1.78 |
| stegosaurus-base | 0–57.6f = 2.4 s | 1.24–1.25 m | 0.128–0.147 m | 0.029 m | swing ~0.26 m, lift ~0.031 m, speed_scale 5.33 |

## Godot playback root cause

The AnimationPlayer binding was **not** broken. Headless proof through the
real `BabyDino` path (in-tree, following, before the Blender fix): player
advances (`current_animation_position` increases, `playing=true`), foot
bones move, `root_node=".."` resolves to the GLB root and track paths
(`animal-<species>/body/Skeleton3D:<bone>`) are correct. The visible
failure dad reported is amplitude-at-baby-scale plus cadence strobe:
quads' feet swung only 0.16–0.26 m with 0.03–0.04 m lift on a 1.35 m baby
while the calibrated speed_scale ran the long adult clips at up to 5.33×,
which reads as sliding. No `baby_dino.gd` change was needed; R1 calibration
approach is unchanged against the new clips.

## New Walk cycles (R2.T1, Blender pose-only authoring)

Replaced the Walk action contents on each rig (Idle/Run untouched; mesh,
weights, armature structure untouched), exported GLB → original path
(ACTIONS mode, force sampling, frame range):

- 24 frames @ 24 fps = **1.000 s**, keys every 2 frames, seamless loop.
- Quadrupeds: diagonal gait (LF+RH in phase, RF+LH opposite); biped:
  alternating hind legs, arms counter-swing.
- Upper-leg pitch ±0.40 rad (quad) / ±0.52 (biped hind); swing-phase
  knee/hock fold (front bends negative — this rig's forearm zigzag makes
  positive pitch extend) plus stance-end fold bias; foot counter-rotation;
  hips bob ±0.055 m × scale, body pitch/roll, head counter-bob, tail yaw
  with lag.

Verified by sampling pose-bone world positions in Blender (authoring pass
and re-import of each exported GLB):

| species | front foot fore/aft / lift (adult m) | hind foot fore/aft / lift | hips bob |
|---|---|---|---|
| triceratops-base | 1.14 / 0.64–0.67 | 1.47–1.53 / 0.42–0.45 | 0.10–0.11 |
| compsognathus-base | — (arms swing) | 0.33 / 0.13–0.14 | 0.02 |
| stegosaurus-base | 1.19–1.21 / 0.46–0.49 | 1.38–1.44 / 0.49–0.51 | 0.10–0.12 |

Re-import inventory unchanged: bone counts 24/23/24, Idle/Run ranges
intact, no stray objects in exports. One contaminated first export
(old Walk keys not cleared — Blender 5.2 `strip.channelbags` API) was
caught by the sampling check and re-authored cleanly before commit.

## Godot proof with new clips (R2.T2)

Headless, real `BabyDino` following, Walk sought at 9 cycle times, foot
bones sampled in baby-local space:

| species | clip | FOLLOW speed_scale | foot fore/aft travel | foot lift travel |
|---|---|---|---|---|
| triceratops-base | 1.000 s | 2.219 | front 0.240 m, hind 0.313–0.315 m | front 0.131–0.134 m, hind 0.096–0.103 m |
| compsognathus-base | 1.000 s | 2.227 | hind 0.428 m | hind 0.191–0.201 m |
| stegosaurus-base | 1.000 s | 2.222 | front 0.241 m, hind 0.283–0.284 m | front 0.087–0.089 m, hind 0.106–0.113 m |

SETTLE speed_scale ≈ 0.59 on all species (1.0 s × 0.8 m/s ÷ ~1.35 m
stride). New test `test_walk_pose_moves_leg_bones_while_following`
asserts every foot bone travels > 0.18 m fore/aft and > 0.055 m lift while
following — the old triceratops/stegosaurus baby-scale lifts (0.043 m /
0.031 m) fail it. Clip-length and cadence expectations updated to the new
1.0 s clips; all R1 gait assertions kept.

Manifest: `rig_notes` updated for the three assets (Walk re-authored note,
Walk 1.000 s; triceratops Run corrected to measured 0.708 s). Sizes,
triangles, credit/licence fields unchanged. `manifest_verify` PASS
(26 assets) — rerun in the chain below.

## Captures

- `R2-blender-walk-triceratops.png` — Blender viewport still, diagonal
  stride, far legs lifted/tucked.
- `R2-blender-walk-compsognathus.png` — Blender viewport still, biped
  mid-stride, arms swinging.
- `R2-exported-hub-start.png` + `R2-exported-run.log/.err.log` — exported
  exe (seeded 3-baby profile under appdata, PrintWindow on the window):
  hub with rex and babies at the nest; clean Vulkan start, no script
  errors. Seeded profile deleted afterwards; the pre-existing real
  profile was backed up first and restored byte-identical (SHA-256
  verified).

Deviation (exported station-run sequence): the brief asked for exported
frames of a baby following the rex. The exported binary rejects `--scene`
overrides (compiled without path overrides), so the run must be driven
from the hub by keyboard. Synthetic keyboard input could not be delivered
to the exported build in this agent session despite confirmed OS-level
key state and foreground window (`SendInput` returned 1,
`GetAsyncKeyState` = down, foreground matched) across arrows/WASD,
`keybd_event`, `PostMessage`, and `SendInput` attempts — the rex never
moved. The exported station-run frame sequence is therefore **not**
captured; the Blender stills, the headless in-engine pose measurements
above, and the new regression test are the machine evidence instead.
Dad+son re-playtest (AC-8) remains the human check.

## Verification chain

```
gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && pwsh -NoProfile -Command "Test-Path builds\dino-yard-hub.exe"
```

Outcome recorded in the phase report (lint/format/tests/manifest/exe).

## Primary verification (orchestrator, 2026-12-14)

- Guard (`phase_guard.py`, phase-base `5d8dc32`): reported commits match;
  no state-file or secret violations; every changed file inside Touches;
  `can_squash: true`.
- Independent chain rerun at `b7e7645`: lint OK; format OK (35 files);
  166/166 tests passed, coverage 87.5% lines / 88.5% branches (gate 80%);
  headless import OK; `manifest_verify` PASS (26 assets); Windows export
  OK; exe exists (`Test-Path` True).
- Squash checkpoint: `b74a9f7` "fix(baby): author Blender walk cycles so
  babies visibly walk" (workflow `phase_squash: true`).
- Accepted deviations: `baby_dino.gd` unchanged (headless proof showed the
  binding correct — root cause was baby-scale clip amplitude + cadence
  strobe); exported station-run frame sequence not captured (synthetic
  keyboard input could not drive the exported build in the agent session —
  Blender stills, in-engine pose measurements, and the new regression test
  stand as the machine evidence); triceratops Run rig_note corrected
  0.720 s → 0.708 s (measured after re-export, truthful).
- **Result:** verified (machine). AC-8 remains pending dad+son re-playtest;
  no verdict claimed.
