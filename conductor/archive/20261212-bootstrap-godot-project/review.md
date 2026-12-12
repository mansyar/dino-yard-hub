# Review — 20261212-bootstrap-godot-project

**Verdict: PASS WITH WARNINGS**

## Summary

The implementation satisfies FR-1..FR-6 and AC-1..AC-6, and the coverage no-data
figure is honestly disclosed everywhere it is measured (no fabricated coverage):
`verification/phase-1.md` records the phase as `partial`, the chain exit `1` at
the coverage step, and `.gd-tools/coverage/coverage.json` as `"files": []`
(phase-1.md:9,40,56,85,96,100), consistent with the spec edge case (spec.md:104-106)
and NFR-4 (no production GDScript exists to measure; a placeholder script was
correctly not manufactured). The warnings are documentation-label inconsistencies
around that accepted override, plus two stale/erroneous evidence references and
one unrecorded minor deviation (custom placeholder icon). No Critical or High
findings: no code defect, secret, or acceptance-criterion failure beyond the
spec-sanctioned AC-7 partial.

Positive checks (diff `173b707..HEAD`, reviewer read-only, no tests run):

- **Coverage override honesty:** phase-1.md:11-20,56,100 and the doc-sync edits
  (workflow.md:79-81 "an accepted spec edge case, not a pass", tech-stack.md
  "coverage gate is no-data until production code exists") never claim an 80%
  pass. The only overclaim is the phase-status label (Finding M1).
- **Deviations necessary and minimal:** manual minimal `project.godot` before
  `gd-tools init` was required (init on an empty root fails, phase-1.md:36-37,72);
  generated root configs `gd-tools.toml`/`gdlintrc`/`gdformatrc` are exactly what
  FR-2/P1.T1.1 require (phase-1.md:74); `*.import`/`*.gd.uid` companions are
  standard Godot-generated `res://` companions with no absolute paths
  (e.g. assets/fonts/Fredoka-SemiBold.ttf.import:6,10); `.gitignore` additions are
  `.gd-tools/` (by gd-tools init, phase-1.md:73) and `.godot/` (primary fix,
  phase-1.md:100; .gitignore:4-5), with pre-existing `builds/` retained
  (.gitignore:2). `gd-tools init` did not touch `conductor/`/`.opencode/`
  (phase-1.md:83; diff confirms only intended doc-sync edits there).
- **Project settings:** `run/main_scene="res://scenes/main.tscn"` (project.godot:16),
  `borderless=true` + `mode=3` fullscreen (project.godot:20-21); no `[rendering]`
  section, so renderer defaults are untouched (spec.md:118-119 assumption kept).
  Scene is scriptless `Node3D` + `Label3D` (scenes/main.tscn:5-12) — NFR-4 kept.
- **Export preset:** named exactly `Windows Desktop`, `platform="Windows Desktop"`,
  `export_path="builds/dino-yard-hub.exe"` (export_presets.cfg:3-4,11); x86_64,
  codesign off, no custom template (export_presets.cfg:19-31). No `builds/` files
  in the diff; output remains gitignored (.gitignore:2).
- **Font:** `Fredoka-SemiBold.ttf` set as `gui/theme/default_font`
  (project.godot:25, FR-4), `Fredoka-Bold.ttf` referenced by the scene
  (scenes/main.tscn:3,11); complete OFL 1.1 text committed alongside
  (assets/fonts/OFL.txt:1-93) — NFR-3 kept. Addon `_version.txt` files are 0.10.0
  (NFR-1).
- **Secrets:** no `.env`, credential value, token value, or local absolute path in
  the diff. Reviewer grep over the tree for `C:\Users`, `api key`, `secret`,
  `password`, `token`, `POLYFORK_API_KEY=` found only pre-existing prose
  (workflow.md/tech-stack.md) and an internal integer test-token variable in the
  deployed addon (addons/gd-tools-test/gd_tools_test_runner.gd:21) — not a credential.
- **Style:** the sole hand-written GDScript (tests/test_main_scene.gd:1-17)
  follows general.md (clear names, early returns, no cleverness) and passes the
  configured lint/format per evidence. Vendored gd-tools addons are excluded from
  lint/format/coverage by the generated configs (gd-tools.toml:16-47) and were not
  line-reviewed beyond version/provenance spot checks.

## Findings

### Critical

None.

### High

None.

### Medium

- **M1 — Phase labelled `verified` while its own evidence says `partial`.**
  `conductor/tracks/20261212-bootstrap-godot-project/plan.md:20` reads
  `Status: verified` (and plan.md:43 `Result: verified (...)`), and
  `metadata.json:17` claims `phases_verified: 1`, but phase-1.md:9 records
  `Result: partial` and spec.md:105-106 instructs "mark the phase partial …
  rather than claiming verified"; workflow.md's retry policy likewise bars marking
  a phase verified when a required check (`--coverage --min 80`, exit 1) did not
  pass. The override is honestly explained in plan.md:47-50 and phase-1.md:100,
  but a bare `verified` on the status line overclaims to any reader who does not
  follow the links — exactly what the reviewer was asked to check.
  *Required action (primary, docs only):* reconcile the labels — qualify plan.md:20
  on the same line (e.g. `Status: verified with coverage override accepted —
  evidence result partial, AC-7 partial`) or mark partial consistently, and align
  metadata.json `phases_verified`/a note accordingly. Keep phase-1.md and the
  "not a pass" wording in workflow.md unchanged.

### Low

- **L1 — Wrong acceptance ID in integrated verification.**
  `verification/integrated.md:38` says coverage was "recorded as partial for
  AC-4/AC-7"; AC-4 (font) passes (phase-1.md:53), the partial is AC-7 only.
  *Required action:* change to "partial for AC-7 coverage".
- **L2 — Stale `.godot/` deviation bullet.**
  `verification/phase-1.md:77` still says `.godot/` "is not covered by `.gitignore`
  upstream" and was left untracked, but the final tree gitignores it
  (.gitignore:5) per the primary fix noted at phase-1.md:100.
  *Required action:* update the bullet to state `.godot/` is gitignored (primary fix).
- **L3 — Custom placeholder icon not recorded as a deviation.**
  `icon.svg:1` is a bespoke placeholder referenced at project.godot:15, while
  spec.md:58 and spec.md:123 say the Godot default placeholder icon is retained.
  phase-1.md:84 calls it "a simple placeholder" but the Deviations list
  (phase-1.md:70-77) does not record it. Harmless (not final branding), but
  unrecorded.
  *Required action:* record it as an accepted placeholder deviation in the phase
  evidence/doc sync, or restore the Godot default icon.

### Suggestion

- **S1 — Generated coverage defaults understate the gate.** `gd-tools.toml:34-35`
  ships `enabled = false`, `min_percent = 0` (gd-tools init defaults). The workflow
  gate is enforced because the configured command passes `--min 80` explicitly
  (evidenced by the exit-1 run), but a future run omitting the flag would silently
  use 0. *Suggested action:* in the first track that adds production GDScript, set
  `min_percent = 80` (and `enabled = true`) or document in workflow.md that the CLI
  flag is authoritative.
- **S2 — Font hashes not re-derived from committed files.** The sha256 values at
  phase-1.md:53 are recorded as "supplied in the brief" / pre-fetched by the primary
  (phase-1.md:82), not re-hashed from the committed TTFs in evidence.
  *Suggested action:* primary re-hashes the committed `Fredoka-SemiBold.ttf`,
  `Fredoka-Bold.ttf`, and `OFL.txt` (command below) and confirms the match before
  the PR; no code change expected.

## Suggested test commands (reviewer did not run tests)

Run individually (the chained form aborts at the coverage step, exit 1, by design):

```text
gd-tools lint
gd-tools format --check
gd-tools test
gd-tools test --coverage --min 80        (expect exit 1, "files": [] — accepted no-data)
godot --headless --path . --import
godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe
gd-tools doctor
Get-FileHash assets/fonts/Fredoka-SemiBold.ttf, assets/fonts/Fredoka-Bold.ttf, assets/fonts/OFL.txt -Algorithm SHA256
git status --short                        (expect .godot/, .gd-tools/, builds/ ignored)
```

## Spec / plan coverage

| ID | Implemented by | Verified by (evidence) | Status |
| --- | --- | --- | --- |
| FR-1 | P1.T1 | phase-1.md:42 import exit 0; project.godot present | covered |
| FR-2 | P1.T1.1 | phase-1.md:37-39,44 (init, lint, format, doctor 9/9); gd-tools.toml, gdlintrc, gdformatrc, addons v0.10.0 | covered |
| FR-3 | P1.T1.2, P1.T2.1 | project.godot:16,20-21; scenes/main.tscn; smoke test (phase-1.md:52) | covered |
| FR-4 | P1.T2.2 | assets/fonts/* + OFL.txt; project.godot:25 (phase-1.md:53) | covered |
| FR-5 | P1.T2.3 | export_presets.cfg:3,11; export exit 0, exe+pck present (phase-1.md:43,54) | covered |
| FR-6 | P1.T3.1 | tests/test_main_scene.gd; `gd-tools test` 1 passed (phase-1.md:41,55) | covered |
| FR-7 | P1.T3.2 | phase-1.md:24-32,56,87-100 (chain exit 1 at coverage only; all other layers pass individually) | partial (accepted spec edge case) |
| NFR-1 | P1.T1 | _version.txt 0.10.0; project.godot:14 features 4.7/C#/Forward Plus; doctor (phase-1.md:44) | covered |
| NFR-2 | all | .gitignore:2 builds/ retained; no secret/credential/path in diff (reviewer grep) | covered |
| NFR-3 | P1.T2.2 | assets/fonts/OFL.txt:1-93 | covered |
| NFR-4 | P1.T2.1 | scenes/main.tscn has no script/input/gameplay (scenes/main.tscn:5-12) | covered |
| AC-1 | P1.T1 | phase-1.md:50 import exit 0 | covered |
| AC-2 | P1.T1.1 | phase-1.md:51 init artifacts + lint/format exit 0 | covered |
| AC-3 | P1.T1.2/P1.T2.1 | project.godot:16,20-21; smoke instantiates (phase-1.md:52) | covered |
| AC-4 | P1.T2.2 | assets/fonts/*; project.godot:25 (phase-1.md:53) | covered |
| AC-5 | P1.T2.3 | export_presets.cfg:11; export exit 0 (phase-1.md:54) | covered |
| AC-6 | P1.T3.1 | tests/test_main_scene.gd; test exit 0 (phase-1.md:55) | covered |
| AC-7 | P1.T3.2 | phase-1.md:56 partial — chain exit 1 at coverage no-data only | partial (accepted spec edge case) |

## Readiness for PR

Ready for PR after the primary applies the docs-only reconciliations in M1, L1,
and L2 (and records L3): no implementation-code change is required, the coverage
override is honestly evidenced and primary-accepted, and AC-7 must remain recorded
as partial — not verified — in the PR description. Suggested PR media/notes:
state "coverage gate no-data (files: []), no production GDScript this track" and
attach the phase-1 evidence link.

## Primary fix round 1 (2026-12-12)

Docs-only (no code change), applied by the primary:

- **M1 resolved:** `plan.md` Status/Result qualified as
  `verified-with-override (coverage-override-accepted; AC-7 partial — evidence
  result partial)`; `metadata.json` records `review_verdict=pass_with_warnings`,
  `review_rounds=1`.
- **L1 resolved:** `verification/integrated.md` corrected to AC-7-only partial.
- **L2 resolved:** `verification/phase-1.md` `.godot/` deviation bullet updated
  (gitignored by primary fix).
- **L3 resolved:** custom placeholder `icon.svg` recorded as an accepted
  placeholder deviation in `phase-1.md` Deviations.
- **S1 resolved:** `conductor/workflow.md` notes that `gd-tools.toml` ships
  `min_percent=0` defaults and the CLI `--min 80` flag is authoritative until a
  production-code track sets `min_percent=80`.
- **S2 resolved:** primary re-hashed committed `Fredoka-SemiBold.ttf`,
  `Fredoka-Bold.ttf`, `OFL.txt` — all match `phase-1.md` AC-4 values; noted in
  `phase-1.md`.
