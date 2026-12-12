# Phase 3 Verification — Dad+son gamepad playtest (HUMAN GATE)

- Track: 20261212-bounded-yard-hub — Bounded yard hub: stick + one-button T. rex, station doors/word signs, locked future doors
- Phase: 3 — Dad+son gamepad playtest resolution
- Date: 2026-12-12
- Branch: t3/bounded-yard-hub
- Base commit: 1b27a77 (Phase 2 conductor state commit; Phase 2 checkpoint 58e9966)
- Result: **pending-human-gate** — NOT verified. No verdict is recorded here and none may be inferred.

## Why this gate exists

AC-8 (FR-8) is explicitly human-only: "Phase 3 closes only on a recorded
dad+son verdict." The plan marks P3.T1 as `(human)`. An automated agent cannot
playtest gamepad feel, sign legibility at desk distance, or a child's
comprehension, and must never invent a verdict.

## What the human must do

Run the built game (`builds/dino-yard-hub.exe`, or the project in the Godot
editor) with a real gamepad on Windows, dad + son together, and record a
verdict against each item below. Note anything that needs fixing by evidence
(screenshot/video path or written description) rather than a bare pass/fail.

| # | Check (AC-8) | Verdict / evidence | Status |
|---|---|---|---|
| 1 | Child steers with the left stick | _to record_ | pending |
| 2 | Screen-fixed directions are intuitive (up = up on screen) | _to record_ | pending |
| 3 | Comfortable speed; no seasickness | _to record_ | pending |
| 4 | Child finds a door, sign words legible at desk distance | **needs-work** — playtest observation (2026-12-13, via control tower): "The hub is so bare." Flat single-colour ground, bare fence rectangle, five identical grey doors, no path/flora/depth; the giant ground-plane edge is visible on all sides. Evidence: `phase-3-before.png` (before-capture from the same fixed camera, 2026-12-13). Sign words themselves are legible; the yard dressing is the failing part. Fix round 1 (decoration) landed and was re-playtested 2026-12-13 (dad+son, via control tower): verdict **"not good enough"** — this check stays needs-work. Defects seen in `phase-3-round1-before.png`: ground patches read as flat pale-green oval decals (regular/evenly spaced) with an empty mid-ground; the path is a hard-edged rectangular T with one pale apron plank spanning all five doors and stepping stones sitting beside the path like grey puddles; door motifs are tiny/washed-out (PROGRAM icon unreadable, TRUCKS wheel a small dark dot, DRIVE like a vent) and panels pale against frames; the volcano is a plain brown cone cropped by the top edge with a cotton-ball cloud on the crater, top clouds flat white blobs clipped by the frame, hills smooth featureless single-green blobs; trees sparse lollipops/discs on thin trunks, bushes uniform half-buried spheres along the fence, the egg nest reads as a white fried-egg blob, shadows harsh dark pools. Fix round 2 (final automated polish) required; AC-8 stays pending-human-gate and no check is marked passed by the agent. | needs-work |
| 5 | Steady highlight reads (no strobe) | _to record_ | pending |
| 6 | Button press wiggles the door; door stays locked | _to record_ | pending |
| 7 | Child's own paraphrase of how to move/act recorded verbatim | _to record verbatim_ | pending |

## Resolution rules once the verdict is recorded

- All checks pass → Phase 3 verified; proceed to integrated verification,
  doc-sync, review, PR.
- Any check fails → record the failing item and evidence here; fixes are made
  as a Phase 3 fix round (attempts ≤ 2), re-verified by the exact chain, then
  the failed check is re-playtested by the human before Phase 3 closes.
- The playtest might also surface an out-of-scope need (e.g. volume, signing
  legibility font size). Record it here as an observation; do not silently
  expand this track's scope.

## Fix rounds

### Fix round 1 — hub decoration (2026-12-13)

- Trigger: check #4 needs-work ("The hub is so bare"), recorded above with
  `phase-3-before.png` as evidence.
- Scope: visual dressing only (ground patches/paths, flora inside corners and
  outside-fence border, distant hills/volcano/clouds, per-door identity
  colours + motifs, fence softening, bunting/pebbles). No movement, bounds,
  input, door-logic, animation, camera-behaviour, or proof-yard changes.
- After-shot evidence: `phase-3-after.png` (same fixed camera/capture tool;
  minor pitch lift -0.69 to -0.62 rad so the hills/volcano/clouds read, ground
  plane enlarged 80 to 180 — whole yard still framed).
- Landed (visual dressing only; no movement, bounds, input, door-logic,
  animation, or proof-yard changes):
  - Layered ground patches inside the yard and a warm sandy path from spawn
    toward the door row with stepping stones to each of the five doors.
  - Chunky tufts/ferns/flowers/bushes/rocks in the inside corners and along
    the fence, all clear of the clamp area, door lanes, and the main path.
  - Wider Valley placements kept outside the fence as a lush border (they
    were previously pruned; placement count semantics inside the yard are
    unchanged at 10), plus procedural trees outside, a horizon hill ring,
    one friendly volcano, and rounded clouds so the ground-plane edge is gone.
  - Fence softening: flowers/vines at intervals, harmless bunting between the
    door lintels, egg stones outside the walking area, slight deterministic
    post variation. Fence bounds/collision unchanged.
  - Per-door identity (appearance only): distinct chunky frame colours and
    friendly basic-shape motifs — PROGRAM green + card/arrow, TRUCKS orange +
    wheel, SPACE deep blue/purple + rocket, FARM warm yellow/green + leaf,
    DRIVE teal/red + road stripe — with higher-contrast toy-like sign boards
    (white Fredoka). Every door still reads calmly locked.
- Automated evidence (2026-12-13, base `6b245e6`): start-of-round tests
  72 passed / 2 failed (test-expectation mismatches only, fixed in-round);
  final exact chain green — `gd-tools lint` OK, `gd-tools format --check` OK,
  `gd-tools test --coverage --min 80` 73 passed at 92.2% line coverage,
  import + Windows Desktop export OK, `manifest_verify` PASS (23 assets).
  New/changed tests: `tests/test_hub_decoration.gd` (decoration layers,
  idempotency, flora clearance, stepping stones, layer stepping, outside
  border/volcano/clouds, unchanged bounds constants, source scan),
  door-identity assertions in `tests/test_hub_doors.gd`, separate-outside
  semantics in `tests/test_hub_scene.gd`.
- Screenshot self-check (fix agent viewed `phase-3-after.png`): whole yard
  framed, T. rex unobscured at centre, all five signs legible and unobscured,
  doors calmly locked with distinct colours/motifs, plane edge hidden behind
  hills/trees/clouds, volcano visible top-left. One art iteration was made
  after the first capture (hill colours deepened to greens, cloud moved off
  the volcano crater) and re-captured.
- Deviations: wider outside-fence placements kept as border instead of
  pruned (scenery placement only); camera pitch minor lift and larger ground
  plane (framing only, still fixed/wide); new decoration in
  `scripts/hub_decoration.gd` built by `Hub.build_hub()`; `project.godot`
  untouched.
- Status: **ready-for-replaytest** — AC-8 remains **pending-human-gate** until
  the dad+son re-playtest records a verdict; this fix round marks no check
  passed and check #4 stays needs-work above.
- Primary verification (2026-12-13): the primary agent independently viewed
  `phase-3-after.png` (whole yard visible; T. rex and all five signs
  unobscured and legible; distinct per-door colours/motifs; sandy path with
  stepping stones; plane edge fully hidden by hills/trees/volcano/clouds) and
  re-ran the exact Phase 3 chain — exit `0`: lint clean, format clean (19
  files), 73/73 tests, 92.2% lines / 90.9% branches (gate 80%), import clean,
  Windows export produced `builds/dino-yard-hub.exe`, `manifest_verify: PASS
  (23 assets checked)`. Proof-yard scene/script/tests diff against the fix
  base is empty; `hub_trex.gd` and `project.godot` untouched. The phase guard
  flags this fix round only because its parser misreads the Phase 3 Touches
  parenthetical and treats the brief-authorized evidence PNG as conductor
  state; the brief's Touches list governs and was followed. Generated
  untracked `.png.import` sidecars were removed after verification.

### Fix round 2 — polish pass (2026-12-13, final automated round)

- Trigger: round-1 re-playtest verdict "not good enough" on check #4
  (recorded in the table above; evidence `phase-3-round1-before.png`).
- Scope: polish the round-1 dressing to fix exactly the five defect groups
  recorded above (irregular multi-tone ground + worn spawn patch; organic
  slab path with stones ON it and per-door pads; richer door panels with
  big bold motifs and toy-like signs; smaller volcano fully in frame with
  crater rim + smoke puffs, layered hills, unclipped puffy clouds; denser
  varied vegetation incl. right side/foreground corners, egg nest rebuilt
  or removed; warmer light/softer shadows). Visual dressing only — no
  movement, bounds, input, door-logic, animation, or proof-yard changes.
- Before evidence: `phase-3-round1-before.png` (round-1 build, same fixed
  camera/capture tool). After evidence and automated results below; status
  returns to ready-for-replaytest with AC-8 still pending-human-gate.
- Landed: T1 ground/decoration/lighting commits `133a5b5` and `6b52f06`
  (`scripts/hub_decoration.gd`, `scenes/hub.tscn`); T2 door commit
  `0229134` (`scripts/hub_door.gd`); T3 tests/evidence committed separately.
  Ground patches are now 100 small seeded irregular multi-disc clusters in
  subtle greens with worn-dirt discs at the spawn; the T path is built from
  28 overlapping sand slabs with speckles, stepping stones sit ON the path,
  and each door has its own sandy pad; 38 mid-ground accent spots fill the
  empty quadrants with the same off-path/spawn clearance as the generator.
  Doors: inset frame trim, plank grooves, chunkier posts/bases/lintel,
  thicker sign boards (finial studs moved below the sign so words stay
  clear), and bold motifs — PROGRAM code blocks + arrow, TRUCKS truck
  profile with big wheels, SPACE rocket + ringed planet, FARM barn + leaf,
  DRIVE vanishing road with centre dashes. Bunting is three larger flags
  per swag on the same strings. The volcano is smaller and fully in frame
  (crater rim + warm lava disc + three smoke puffs clear of the clouds);
  hills are three layered bands with mini-trees on the near band; clouds
  are smaller and unclipped; bushes/trees/flowers/tufts are varied and
  denser on the right side and foreground corners; the egg nest is a
  twig-built nest with eggs inside the rim; lighting is warmer sun with
  softer shadow opacity, slightly higher ambient and light fog. Camera
  unchanged (fixed (0,19,22), pitch -0.62, fov 55); no movement, bounds,
  input, door-logic, animation, or proof-yard changes.
- Automated results (fix agent, 2026-12-13): `gd-tools lint` clean;
  `gd-tools format --check` clean; `gd-tools test --coverage --min 80`
  74/74 passed at 93.5% line coverage; headless import OK; Windows export
  OK (`builds/dino-yard-hub.exe`); `manifest_verify: PASS (23 assets)`.
- Screenshot self-check (after vs `phase-3-round1-before.png`, same fixed
  camera): ground reads as clustered worn grass with a trodden spawn patch;
  the slab path meanders organically with stones on it and five separate
  door pads; all five motifs are recognizable at a glance and every sign
  word reads cleanly; the volcano sits fully in frame with rim and smoke
  separated from the clouds, layered hills behind; vegetation is dense and
  varied on both sides with no bare mid-ground; light is warmer with softer
  shadows. Residual minor notes: the right-hand palms still read a little
  star-like, and one tall trunk exits the top of frame (also present in
  round 1). AC-8 stays **pending-human-gate**; table check #4 stays
  **needs-work**; no check is marked passed by the agent.

- Primary verification, fix round 2 (2026-12-13): the primary agent
  independently viewed `phase-3-round2-after.png` against
  `phase-3-round1-before.png` and confirms each defect group visibly
  improved: ground patches are now small clustered irregular multi-tone
  clusters (no longer evenly-spaced pale ovals) with a worn dirt patch at
  spawn and denser mid-ground flower/tuft accents; the path is an organic
  overlapping-slab T with stepping stones on it and a separate pad per
  door (no single plank apron, no side puddles); door panels are richer
  with chunky frames/finials and big motifs (code blocks+arrow, truck
  profile+big wheels, rocket+planet, barn+leaf, vanishing road+dashes),
  signs thick white-on-colour and every word legible; the volcano is
  smaller and fully in frame with crater rim and separated smoke puffs
  (its small warm-tinted crater disc is a residual the human gate should
  judge), hills read as layered bands, clouds smaller/puffy/unclipped;
  vegetation is denser and varied including right side and foreground
  corners, the egg nest rebuilt with a twig rim, shadows softer/warmer.
  Residuals noted for the human gate: right-hand palms still slightly
  star-like, one tall trunk exits the top of frame (also in round 1).
  The primary agent re-ran the exact Phase 3 chain — exit `0`: lint
  clean, format clean (19 files), 74/74 tests, 93.5% lines / 92.3%
  branches (gate 80%), import clean, Windows export produced
  `builds/dino-yard-hub.exe`, `manifest_verify: PASS (23 assets)`.
  Diff against fix base `7d17149` touches only decoration/door/scene-
  lighting/tests/evidence; proof-yard scene/script/tests, `hub_trex.gd`,
  and `project.godot` diffs are empty. The phase guard flags this round
  only for the brief-authorized evidence PNG (its Touches parser misreads
  the Phase 3 parenthetical) — the brief governs. Status:
  **ready-for-replaytest**; AC-8 remains **pending-human-gate** and check
  #4 stays **needs-work** until the dad+son re-playtest records a verdict.
  This was the second and final automated fix round (attempts exhausted).

### Asset-sourcing fix — Polyfork/CC0 vegetation (2026-12-13, user-directed)

- Trigger: direct user instruction via control tower (asset-sourcing rule):
  only Polyfork assets, or — only if Polyfork cannot cover a need —
  verifiably CC0 assets sourced online with licence recorded in the
  manifest/credits. Applied to hub vegetation/models before the AC-8
  re-playtest, after the user asked whether Polyfork has trees (it does:
  Araucaria 30 m, Dawn Redwood 20 m, Ginkgo 11.7 m, Tree Fern 8 m,
  Flowering Magnolia 6.1 m, Cycad 3 m in the on-disk Prehistoric Valley
  kit) and noted the star-like procedural palms in the round-2 screenshot.
- Scope: audit procedural model-like elements (star palms, lollipop/disc
  procedural trees, framing/hilltop trees, bushes/rocks/plants) in
  `scripts/hub_decoration.gd` and replace vegetation with Polyfork kit
  assets at measured real-metre sizes via PlacementsLoader + manifests,
  authoring new placement entries where kit placements are missing.
  Palm-like silhouette: adapt with closest kit asset (Tree Fern/Cycad)
  first; CC0 online only as a verified-licence last resort. Simple
  geometric dressing (path slabs/stones, door motifs, hill/cloud shapes)
  may remain procedural. Visual dressing only — no movement, bounds,
  input, door logic, animation, signs/words, camera, or proof-yard
  changes; in-yard placement-count semantics unchanged.
- Before evidence: `phase-3-assets-before.png` (round-2 build, same fixed
  camera). After evidence, audit inventory, replacement sources/licences,
  and automated results to be appended below; AC-8 still
  pending-human-gate, check #4 still needs-work.

## Evidence paths

- This file: `conductor/tracks/20261212-bounded-yard-hub/verification/phase-3.md`
- `phase-3-before.png` — before-capture of the bare hub (same directory)
- `phase-3-after.png` — fix-round-1 after-capture (same directory)
- `phase-3-round1-before.png` — round-1 build judged "not good enough" (before-capture for fix round 2, same directory)
- `phase-3-round2-after.png` — fix-round-2 after-capture, same fixed camera/capture tool (same directory)
- `phase-3-assets-before.png` — round-2 build before the Polyfork asset-sourcing fix (same directory)
- Playtest artifacts (screenshots/video/notes), if captured: to be added by the human
