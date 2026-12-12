# Dino Yard Hub — Technology Stack

## Engine & Runtime

- Godot **4.7.2.stable.mono (pinned)** — export templates verified installed; upgrades are deliberate tracks, never mid-track. Language: **GDScript only** (C# deferred indefinitely). Target: **Windows desktop export only** (v1). Git on `main`.

## Assets — Polyfork Pipeline, Copied as Architecture/Data

- Full GLBs from `polyfork.dev/cdn/{id}.glb` (free, no auth; game-embedded licence, mesh files CC BY 4.0 with credit line recorded in manifest). Flat-shaded vertex-colour, single material, no textures.
- **Layout-as-data:** per-kit manifest we author (asset id, GLB path, real-metre size, tris, rig/animation notes, licence/credit) + placements JSON spawned by a Godot loader (three.js→Godot coordinate conversion is spike work). Knob variants pre-generated and committed as GLBs. No runtime JS — `buildKit`/terrain `.mjs`/look shaders reimplemented natively.
- Kit zips/full layouts need a free-account key (only where we want a composed place's placements); individual GLBs never do. Key via env var if needed, never committed.

## Audio — Local-First Hybrid, Pre-Rendered `.ogg`

- Dad-recorded core lines (primary) + **Kokoro-82M** (Apache-2.0, CPU) generated narration; optional dad-voice clone via local **Qwen3-TTS** (Apache-2.0) only if recorded coverage falls short.
- SFX: **jsfxr** (unrestricted) for blips/pops + generated cartoon SFX where needed (Stable Audio Open local with CPU offload on the 8 GB GPU vs a one-month ElevenLabs burst — spike decides by ear).
- Music: **ACE-Step 1.5** (MIT, local) loop-edited in post. Rejected: Udio (unusable), F5-TTS/XTTS/TangoFlux/MMAudio (non-commercial weights), runtime cloud TTS, ElevenLabs free tier, any child-voice cloning/training.
- Post (scripted ffmpeg in-repo): trim silence → two-pass loudnorm (**−18 LUFS** voice/SFX, −24 ambience/music bed, TP −1 dBTP) → mono one-shots → libvorbis Ogg; Godot loop offsets set manually. Conservative peaks/no harsh buzz for child safety. Per-file generation log (tool, version, date, licence) kept because hosted models retire.

## Persistence

- Single JSON in `user://` (babies, progress/adaptive state, timer/volume settings; parent-panel reset). No database, server, accounts, or cloud.

## Testing & Quality — gd-tools

- CLI **0.10.0** installed (MIT, Godot 4.5+); `gd-tools init` in the first track deploys test/editor/coverage addons + configs. Suites extend `GdToolsTest` (GUT rejected — dropped by gd-tools ≥0.6). *(2026-12-12, track `20261212-bootstrap-godot-project`: init done at repo root; `project.godot` (borderless fullscreen, renderer defaults unchanged), `scenes/main.tscn`, Fredoka SemiBold/Bold + OFL under `assets/fonts/` as default font, `Windows Desktop` preset → `builds/dino-yard-hub.exe`, and a `GdToolsTest` boot smoke suite landed; coverage gate is no-data until production code exists.)*
- Commands: `gd-tools lint`, `gd-tools format --check`, `gd-tools test`, `gd-tools test --watch` (dev), `gd-tools test --coverage` (gate value set in workflow.md), `gd-tools coverage run` during dad playtests; plus headless Godot import/export smoke checks. Human gate every phase: dad+son playtest (fun/sound/clarity can't be automated).

## Local Development Environment

- Windows PC, RTX 3070 Ti Laptop 8 GB, Python 3.13.5, ffmpeg 8.1.1, git 2.44, gh 2.103. No containers, env files, or secrets in v1 scope.

## Rejected Alternatives

- C# now; hand-placing kit places; web export in v1; track-latest Godot; SQLite/`.tres` saves; GUT; cloud/runtime audio.

## Upgrades & Maintenance

- Pin Godot + gd-tools CLI/addon pair + immutable Polyfork asset ids in manifests; any bump is its own verified track. Audio model versions logged per file.

## Hosting & Deployment

- None in v1 — local Windows build only (exact export preset/path decided in workflow.md).

## Open Questions & Assumptions

- GLB hierarchy/animation/material import + coordinate conversion signs — retired by the asset-pipeline spike (first track).
- Kit-layout account key availability; Kokoro voice pick by dad's ear; Stable Audio offload speed vs ElevenLabs burst; ACE-Step HF LICENSE-file status re-checked before shipping; coverage-gate % decided in workflow.md.
