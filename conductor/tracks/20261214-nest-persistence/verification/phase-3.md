# Phase 3 Verdict Sheet — Dad+Son Playtest (AC-8)

- Track: `20261214-nest-persistence`
- Phase: 3 (P3.T1) — **HARD HUMAN GATE**
- Status: **pending-human-gate** — no verdict recorded yet. No agent may
  fill in or infer this verdict; it must come from real play by dad and son
  (or an explicit waiver from dad, recorded below).
- Date prepared: 2026-12-14
- Branch: `t3/implement-nest-persistence-track`
- Head at handoff: `1b72a72` (Phase 2 checkpoint), exported build at
  `builds/dino-yard-hub.exe`

## How to run the session

1. Launch `builds/dino-yard-hub.exe` (re-export first if stale:
   `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`).
2. For a clean start, delete the save first:
   `%APPDATA%\Godot\app_userdata\Dino Yard Hub\dino_yard_profile.json`
   (keep it if you want to see previously hatched babies).
3. Play together: enter the PROGRAM door, finish a lesson (baby should
   hatch), come back out to the hub, find the nest corner (bottom-right
   inside the fence), quit fully and relaunch.

## AC-8 checks (mark pass / needs-work for each)

| # | Check | Result (pass / needs-work) | Notes |
|---|-------|----------------------------|-------|
| 1 | Hatch discovery: finishing a lesson visibly hatches a baby the child notices without being told | _ pending _ | |
| 2 | Follow clarity: in the station, it is obvious the baby is following the rex | _ pending _ | |
| 3 | Nest babies after restart: quit, relaunch — the hatched baby is waiting settled in the nest corner | _ pending _ | |
| 4 | Walk-up delight: walking up to a nest baby and pressing interact makes it hop/wiggle (bonus, record if tried) | _ pending _ | |

## Child's own words (verbatim — do not paraphrase or clean up)

Ask your son, after playing, something like "tell me what happened with the
baby dinos" and write down exactly what he says:

> _ pending _

## Verdict (dad completes)

- [ ] **pass** — AC-8 satisfied by the play session above
- [ ] **needs-work** — one or more checks failed (note which, and what
      happened, in the table above)
- [ ] **waived by dad** — dad explicitly waives the playtest gate for this
      track (reason: _ pending _)

Session date: _ pending _
Played by: dad + son

## What happens next

- pass / waived: the primary agent records Phase 3 verified, then runs
  integrated verification, documentation sync, review, and opens the PR.
- needs-work: the failure notes above go back as a fix round (rework) under
  the same track; this sheet is updated with the new session after fixes.
