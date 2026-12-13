# Nest persistence: baby hatching, user:// JSON save, parent reset — Specification

> Requirements are stable. Once an `FR`, `NFR`, or `AC` ID is approved, do not
> renumber it. If a requirement is removed, mark it `Withdrawn` instead of
> deleting it.

## Overview

Add the nest reward loop to Dino Yard Hub: completing a Program-a-Dino lesson
hatches a baby dino that follows the rex, then settles into a nest corner in
the hub and lives there across sessions. Babies and lesson unlocks persist in
a versioned `user://` JSON profile managed by a small save service, with a
data-layer parent reset (panel UI arrives in RM-8).

## Problem / Motivation

Today the egg celebration is momentary: the hatch joy evaporates when the
station exits, lesson unlocks reset every launch (RM-4 in-session statics),
and the hub nest is empty. Product goal #4 ("earn hatching baby dinos that
live in the hub nest across sessions") has no persistence spine, and RM-7
(sunset) and RM-8 (parent panel) both depend on a save layer existing first.

## Goals & Success Metrics

- **Goal:** Every lesson completion earns a persistent baby; the hub nest
  visibly grows across sessions and survives restarts.
- **Metric:** Dad+son playtest (AC-8): hatch discovery reads clearly, the
  baby is found in the nest after an app restart, and the child can say in
  his own words how babies arrive.

## Scope

### In Scope

- `SaveService`: versioned JSON profile at `user://` storing babies
  (species, nest spot) and durable lesson unlocks/progress; load at boot;
  save on every change; corrupt/missing save degrades to a fresh profile.
- Hatch flow: lesson completion (replays included, subject to the nest cap)
  hatches a baby at the station egg; the baby follows the rex in the station.
- Settle flow: on station exit, the baby takes its assigned nest spot in a
  fenced hub nest corner and idles/wanders gently there.
- Nest interaction: walk up + button makes a nest baby hop/wiggle.
- Three manifested Polyfork baby species, one mapped per lesson, at measured
  baby scale; clip motion when rigged, gentle bob/hop otherwise.
- Parent reset at the data layer (fresh profile), headless-tested; interim
  access documented as deleting the save file.
- Durable lesson unlocks across sessions via the same profile.

### Out of Scope

- Parent panel UI, timer, volume/voice and difficulty settings (RM-8 owns UI;
  this track ships the reset function it will call).
- Sunset ritual (RM-7) and adaptive endless egg hunts (RM-5).
- Audio hooks for hatching/hops (RM-9 may add; not required here).
- Baby naming, player accounts, cloud saves, multiple profiles.
- Growing babies up over time; eviction at cap.

## Functional Requirements

| ID | Requirement | Priority |
| --- | --- | --- |
| FR-1 | `SaveService` loads/saves a versioned `user://` JSON profile (babies with species + nest spot, lesson unlocks); missing or corrupt file yields a fresh profile without crashing; every state change is saved | must |
| FR-2 | Completing a lesson (including replays, subject to FR-5) hatches a baby of the lesson-mapped species at the station egg; the baby follows the rex while in the station | must |
| FR-3 | On station exit the baby settles into its assigned nest spot in the hub nest corner; on later launches saved babies spawn at their spots | must |
| FR-4 | Nest babies idle-wander gently near their spots; walking up and pressing the button makes a baby hop/wiggle | must |
| FR-5 | Nest cap is 12 babies; at cap the egg celebration still plays and no baby is added (no fail state, no negative messaging) | must |
| FR-6 | Three manifested Polyfork baby species (one per lesson) with measured size/tris/licence in the manifest; spawn through the manifested placements pipeline or equivalent | must |
| FR-7 | Baby motion uses Idle/Walk clips when the asset is rigged, otherwise a gentle procedural bob/hop; babies spawn at manifest baby scale | must |
| FR-8 | A parent reset function clears the profile to fresh state (babies and unlocks); interim access is the documented save-file deletion, panel UI lands with RM-8 | must |
| FR-9 | Lesson unlocks persist across sessions through the profile (superseding RM-4 process-lifetime statics on successful load); in-session behaviour is otherwise unchanged | must |

## Non-Functional Requirements

| ID | Requirement |
| --- | --- |
| NFR-1 | Child-proof failure: corrupt, partial, or unwritable saves never crash the game or block play |
| NFR-2 | Save logic is headless-testable with a temporary profile-path override; tests never read or clobber the real profile |
| NFR-3 | No per-frame IO; at most 12 babies at static spots |
| NFR-4 | New GDScript passes the workflow gates (lint, format, coverage ≥ 80%) |
| NFR-5 | Manifested assets only, licences/credits recorded; any API key stays environment-only, never committed |

## Acceptance Criteria

| ID | Criterion | Verifies |
| --- | --- | --- |
| AC-1 | Fresh boot with no save file starts a fresh profile; hub and station play normally | FR-1 |
| AC-2 | Completing a lesson hatches a baby at the station egg and it follows the rex | FR-2 |
| AC-3 | Exiting the station settles the baby in its nest spot; after an app restart the same babies occupy the same spots | FR-3 |
| AC-4 | Walk-up + button on a nest baby triggers hop/wiggle; without input babies only idle | FR-4 |
| AC-5 | With a seeded full nest (12), another lesson completion still celebrates and the baby count stays 12 | FR-5 |
| AC-6 | Manifest gate passes including the three baby species entries with measured values | FR-6 |
| AC-7 | A deliberately corrupted save file boots to a fresh profile with no crash | FR-1, NFR-1 |
| AC-8 | Dad+son playtest of the exported build: hatch discovery, follow clarity, babies found in the nest after restart, and the child's verbatim paraphrase are recorded (or a waiver explicitly recorded by the dad) | FR-2, FR-3, FR-4 |
| AC-9 | Reset restores a fresh profile in headless tests (babies and unlocks cleared) | FR-8 |
| AC-10 | Lesson unlocks earned in one launch are still unlocked after a simulated restart | FR-9 |

## Edge Cases

- Save file corrupt, truncated, or from a newer schema version: fresh profile, no crash, next save overwrites cleanly.
- Disk write failure: play continues in-memory; failure is logged, never surfaced to the child.
- Lesson completed while at cap: celebration only (FR-5).
- Baby species asset unavailable (catalog/key): recorded deviation with the best manifested fallback; review judges it.
- Multiple hatches in one session: spots assigned sequentially without overlap up to the cap.

## Dependencies

- **Tracks:** `20261212-bootstrap-godot-project`, `20261212-retire-asset-risk`, `20261212-bounded-yard-hub`, `20261214-program-a-dino` (all complete and merged)
- **External:** Polyfork catalog access for baby species (individual GLBs are key-free per tech-stack; composed placements may need the env-only `POLYFORK_API_KEY`)

## Open Questions & Assumptions

- **Assumption:** Species-to-lesson mapping is chosen by the implementer from the manifested catalog probe (baby-suitable scale/rig), recorded in the manifest; any mapping of three distinct species satisfies FR-6.
- **Assumption:** Profile file name and schema field layout are implementer's choice within a single versioned JSON file at `user://`; `schema_version: 1` is required so future tracks can migrate.
- **Assumption:** Interim parent reset by deleting the save file is acceptable until RM-8's panel; documented in verification evidence.

## References

- `conductor/product.md` — goal #4, loop description, `user://` save assumption, parent reset
- `conductor/tech-stack.md` — assets pipeline, "other dinos for nest babies"
- `conductor/roadmap.md` — RM-6
- `conductor/archive/20261214-program-a-dino/` — station celebration/unlock behaviour this track extends
