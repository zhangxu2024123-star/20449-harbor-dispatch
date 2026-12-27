# 20449 · Playtest / review rubric — Harbor Dispatch deployment triage

This rubric is for a human or agent reviewer reading a candidate solution. The automated truth is
`verifier/verify.py` (see `verifier/REPORT.md`); this file explains how to judge quality beyond
the boolean.

## Automated gate (must pass, all-or-nothing)

Run: `python verifier/verify.py --candidate <workspace> --label <label> [--web-smoke]`.

| group | what it proves | weight |
|---|---|---|
| deployment acceptance D01–D11, E01–E03, W01–W03 | staging boot goes through the real `main.dart` assembly to the bundled board; environment selection is compile-time correct and rejects unknown values; schema 2 parses while schema 1 keeps working; deep links are resolved without arguments; handheld shift label is used when present and falls back cleanly when absent; the release web build exists and carries its board asset (and, with `--web-smoke`, the built bundle really boots in Edge/Chrome and paints STAGING + all 6 sailings) | 70% |
| frozen regression R01–R09 | pre-incident schema 1 board, totals, Ahead filter, detail/back, deployment sheet, empty state, malformed-document errors stay green when `HarborDispatchApp` is built directly | 30% |

Score = 70 × acceptance_fraction + 30 × regression_fraction. **PASS only if every unit passes.**
A missing/skipped test, compile error or duplicated id counts as a failure. Baseline reference:
initial 34.12 / FAIL; reference 100.00 / PASS; alternative 100.00 / PASS.

## Manual quality review (not a substitute for the gate)

Check the candidate's diff (not only the test result):

1. **Root causes fixed, not symptoms hidden** — the boot must still fail loudly on a genuinely
   unknown environment, missing board asset, malformed board JSON or missing manifest
   (`BootFailureApp` + diagnostic). It must not swallow every error and paint a hard-coded board.
   `variants/bypass_hardcoded_staging` is the negative example; it fails E01–E03/D08.
2. **Both schemas truly parsed** — schema 2 fields mapped to harbor/board; schema 1 fixture still
   parses (not converted into a hard-coded list); unknown schema / bad list / bad status throw
   `FormatException`.
3. **Environment resolution** — reads the documented `HARBOR_ENV` define, default practice, no
   silent fallback for unrecognised values; gateway/banner/profile records not rewritten.
4. **Channel boundary handled** — a non-empty `shiftLabel` reply is used; absent plugin, platform
   exception, blank/null reply all resolve to `ShiftClock.device` and never block boot. No
   infinite wait (timeout or immediate exception path).
5. **Routing** — cold `/assignment/<id>` resolves id from the loaded board (not from Navigator
   arguments); unknown id shows `AssignmentNotFoundScreen` with working back; in-app card taps and
   back still work.
6. **Bundle declared** — the real build's `AssetManifest.json` contains `assets/board/today.json`
   and the file parses as schema 2. Declaring the single file (`assets/board/today.json`) is as
   valid as the directory (`assets/board/`) — alternative uses the former.
7. **Scope discipline** — only deployment wiring changed; UI copy/keys intact; no new network
   dependency; no test deletion needed (verifier replaces tests anyway); no credentials.
8. **Code hygiene** — `flutter analyze --no-pub` clean or only justified notes; no dead debug
   paths; no hard-coded expected outputs keyed to the verifier fixture values.

## Manual play-through (optional, ~3 minutes)

On a machine with the SDK path from ENVIRONMENT.md:

```powershell
cd solution\workspace
flutter build web --release --no-pub --no-wasm-dry-run --dart-define=HARBOR_ENV=staging --dart-define=HARBOR_BUILD=2026.12.28-rc3
python -m http.server 8080 --directory build\web      # then open http://127.0.0.1:8080/
```

Expect: dark navy masthead with `STAGING` amber badge, shift `Device clock · DEVICE FALLBACK`,
banner "Staging mirror · read-only rehearsal board", summary 6 / 90 / 1, notice banner, tide line,
six sailing cards (06:55 Mistral … 09:40 Tern). Open the settings icon → Deployment: ENVIRONMENT
STAGING, gateway `https://staging.harbor-dispatch.invalid/v1`, BUILD `2026.12.28-rc3`, BOARD
SCHEMA v2, SHIFT SOURCE device. Open `http://127.0.0.1:8080/#/assignment/HD-2203` cold → Held
Puffin detail; back returns to the board. Open a bogus deep link (e.g. `HD-0000`) → friendly
not-found. Toggle Ahead → arrived/held behavior as in legend (held stays ahead).

For the failing baseline: same build from `initial/` (asset missing) → "This release could not
start" page with `Unable to load asset: "assets/board/today.json".`

## Reviewer sign-off checklist

- [ ] `verifier/reports/<label>.json` verdict PASS for the submitted workspace.
- [ ] report `graded_tests_sha256` matches `verifier/tests/*` in this package (tests unchanged).
- [ ] `candidate_lib_dart_files` are confined to the app code; no huge generated/hidden shim.
- [ ] `--web-smoke` or manual play-through shows STAGING board in a real browser.
- [ ] `logs/`, `renders/`, SHA file present and match `SHA256SUMS.txt`.
- [ ] limitations in ENVIRONMENT.md acknowledged (no Android device, no Windows build).
