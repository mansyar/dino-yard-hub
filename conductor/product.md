# Dino Yard Hub — Product Definition

## Vision

A 3D desktop compilation hub in Godot for a 4-year-old, played at a desk monitor with a gamepad (one stick + one button). A T. rex hosts a bounded 3D yard; the child walks between themed stations/doors and presses one button to enter. Each station teaches different foundations — the hub is **not** restricted to programming. **V1 ships the hub plus one station done properly: Program-a-Dino**, where the child cycles step cards (WALK, TURN LEFT, TURN RIGHT, JUMP) to guide the dino along a visible 3D tile path to its egg, presses GO, watches each card glow as it runs, and debugs mistakes with a silly bump instead of failing.

## Problem

Most games for this age are either passive/babyish (tap the shape) or unusable solo (reading, menus, two sticks, fail states). This child is already counting to 100, adding to 10, and starting to read words — he needs a gamepad game that respects his abilities, teaches real thinking foundations (sequences first), and can be played with Dad as narrator/turn-taker without ever frustrating him into a forced stop.

## Target users

- **Primary: the son, age 4.** Counts to 100, simple addition to 10, beginning word recognition. Loves dinosaurs, construction vehicles, animals, vehicles, space/satellites. Uses stick + one button reliably; desk monitor at close range.
- **Co-player: Dad.** Narrator and turn-taker ("I do, we do, you do" for new concepts); sole user of keyboard parent controls. Designed parent roles per game, but every game must also work solo.
- No siblings, second players, accounts, or online users in v1 (assumption).

## Core use cases

1. Walk the T. rex around the yard (stick practice), read/hear a station sign, press one button to enter.
2. Program-a-Dino: plan a route with step cards, press GO, debug by editing cards after a silly bump.
3. Take turns with Dad: Dad demos new concepts, they solve together, then the child solos.
4. Earn hatching baby dinos that live in the hub nest across sessions.
5. End every session via a gentle sunset ritual (parent-set 5/10/15 min within a 10–15 min design session).

## Goals & success metrics

- **Primary: sessions end happily** — every session ends with the sunset goodbye, willingly, no meltdowns or forced stops. (Dad-observed; no analytics/telemetry.)
- Secondary: solves new routes solo after I-do/we-do demos (incl. turns/jumps); asks to play again by name; explains steps aloud ("first… then…").
- Adaptive difficulty: clean runs lengthen routes and add obstacles; the child picks near/far eggs; short word signs (WALK/TURN/JUMP/GO) support emerging reading.

## Core flows

Launch → yard hub → walk to station → enter → view whole tile path → cycle cards in slots → GO (active card glows/phases run) → egg + baby discovery, **or** silly bump → edit the offending card → retry → next route (adaptive) → sunset dims → dinos sleep → goodbye. Parent: Esc/P keyboard panel (timer, volume/voice, difficulty caps, reset); gamepad alone can never quit to desktop.

## Scope & non-goals

- **V1:** bounded-yard hub (bounded space, never lost; wide planning views with a gentle follow camera during GO runs), nest with persistent babies, Program-a-Dino station (handmade lesson routes first, then adaptive endless egg hunts), hybrid dad+generated voice, word signs, sunset timer, keyboard parent panel.
- **Delivered (2026-12-13, track `20261212-bounded-yard-hub`):** the bounded-yard hub is the main scene — fixed wide camera (no follow cam in the hub), stick + one-button T. rex clamped inside the fence, five locked station doors (PROGRAM/TRUCKS/SPACE/FARM/DRIVE) with Fredoka word signs, steady nearest-door highlight and a soft wiggle on button press; doors open in later tracks (PROGRAM first, RM-4). Dad+son playtest passed, including the child's own verdict verbatim: "Move the stick".
- **Delivered (2026-12-14, track `20261214-program-a-dino`):** Program-a-Dino station (RM-4) — the PROGRAM door opens into the station: chunky 3.0 m tile paths, three handmade lessons (walk / turn / jump the log) on 3/4/5 slots, stick focus + one-button card cycling (WALK → TURN LEFT → TURN RIGHT → JUMP), GO runs with executing-card glow and a follow camera that keeps the card row in frame, silly bonk that resumes editing (no fail states), egg celebration unlocking the next lesson sign, RETURN sign back to the hub, full keyboard equivalents. Dad+son playtest passed (child completed the turn lesson unaided after a demo; turns clear from the angled camera). Other four doors remain locked.
- **Roadmap doors (post-v1 tracks, all promised):** construction vehicles, space base & satellites, farm animals, driving courses.
- **Non-goals v1:** other stations playable, free camera/full island, online/multiplayer/accounts/cloud saves, child keyboard/mouse control, fail states/timers-as-pressure/scores punishing mistakes, text-heavy reading, monetisation.

## Constraints

Desktop Godot; child input = stick + 1 button; parent input = keyboard; desk-distance screen; 10–15 minute sessions; local single-child play; no reading required (voice + pictures + short word signs carry everything).

## Integrations & dependencies

- **Polyfork GLB assets (free):** Tyrannosaurus Rex `tyrannosaurus-rex-adf79f` (2,890 tris, real-world ~7.7 m — world built large around it), other dinos for nest babies; future kits: Construction Site 62/62, Space Base 61/61, Cozy Farm 60/60, Retro Cars 29/29; Prehistoric Valley 59/60 for hub theming. Kits' composed places are three.js — in Godot we copy the layout-as-data pipeline (placements JSON + asset manifest) and spawn GLBs ourselves (see tech-stack.md).
- Godot 4.7.2.stable.mono pinned; audio is a local-first hybrid per tech-stack.md (dad-recorded lines + Kokoro narration, ACE-Step music, jsfxr/generated SFX, ffmpeg-normalized).

## Risks & unknowns (priority order)

1. **Asset pipeline incl. animation** — GLB rig/animation support unknown; may need procedural walk cycles. Real-metre scales vs tile/yard sizing. *Retire first.*
2. **3D turns/orientation** — left/right turn cards read from an angled camera.
3. **Adaptive tuning** — ramp rules are guesses until playtested with the actual child.
4. **Voice production** — hybrid recording/generation effort and quality.
5. **Scope creep** — four promised future doors must not leak into v1.

## Open questions & assumptions

- Babies/progress persist locally across sessions (assumed Godot `user://` save; explicit setting = parent reset).
- Generated-voice tooling, exact lesson-route count, and default timer value are decided in the tech-stack/track stages.
- Polyfork licence verified for games embedding the files (personal/commercial use, no attribution required); mesh files are CC BY 4.0 — asset credits recorded in kit manifests and shown on the parent-panel credits page (see product-guidelines.md).
