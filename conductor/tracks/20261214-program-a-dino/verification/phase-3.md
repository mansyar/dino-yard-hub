# Phase 3 Verification — Dad+Son Playtest Hard Gate

- Track: 20261214-program-a-dino — Program-a-Dino core loop
- Phase: 3 — Dad+son playtest hard gate
- Branch: feat/20261214-program-a-dino
- Code head at gate: 59f3b67 (Phase 2 verified; exported build below)
- Status: **PENDING HUMAN GATE** — AC-8 must not pass on agent evidence alone.

## What is needed from the humans

Run the exported build `builds/dino-yard-hub.exe` (built from the Phase 2
verified tree; rebuild anytime with the Phase 3 verification command in
plan.md if you want a newer one).

Session script (~10 minutes, gamepad or keyboard both fine):

1. Walk the T. rex to the PROGRAM door in the hub and press the button
   (gamepad south button / Space / Enter) to enter the station.
2. Dad demos once: focus the first WALK card, cycle it, press GO on
   lesson 1 and watch the rex walk to the egg.
3. Hand over: the child completes **lesson 2** (the turn lesson — signs
   unlock after lesson 1; use the "2" sign). Turns must read correctly
   from the angled camera: left vs right must be unambiguous.
4. Record the child's own paraphrase of how to play, verbatim, below.
5. Optional if time: lesson 3 (jump the log) and a deliberate bonk
   (all-WALK cards in lesson 2) — bonk should read as silly, not scary,
   and editing should resume immediately.

## Verdict (to be filled by dad after the session)

- **AC-8 verdict:** PENDING (pass / needs-work)
- **Child completed lesson 2 unaided after the demo:** PENDING (yes / no)
- **Turns read correctly from the angled camera:** PENDING (yes / no)
- **Child's verbatim paraphrase of how to play:**

  > PENDING

- **Notes (legibility, feel, confusion, card/sign readability):**

  PENDING

## Pass criteria (spec AC-8)

After a demo the child completes the turn lesson (lesson 2); turns read
correctly from the angled camera; the child's paraphrase of how to play
is recorded verbatim above.

## If the verdict is needs-work

Legibility/feel fixes land inside Phase 3 (max 2 rounds), then the gate
re-stops for re-playtest. AC-8 stays pending-human-gate until a pass
verdict is recorded here. Known watch-items from agent captures
(verification/phase-2.md): rex viewed from behind (heading shown by body
yaw only — a heading cue is pre-authorized by spec if turns confuse);
rex is large relative to a 3.0 m tile (measured-scale reality).

## Agent-side verification at this gate (for context, not the verdict)

Phase 2 head re-verified by the orchestrator: lint 0, format 0,
119/119 tests (90.4% lines / 89.7% branches), manifest PASS (23 assets),
headless export produced builds/dino-yard-hub.exe (109,149,184 bytes).
This does not close AC-8.
