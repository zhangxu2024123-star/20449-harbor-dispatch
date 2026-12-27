# 20449 · Independent verifier report — Harbor Dispatch deployment triage

Verifier owner: task author (same batch as the app). Scope: grade a candidate workspace against
the public contract in `../TASK.md`, with no reliance on candidate tests or private helpers.

## How verify.py grades

1. Copy the candidate (`--candidate`) to a fresh temp directory, ignoring `build`, `.dart_tool`,
   `.idea`, `.git`.
2. `dart pub get --offline` in the copy (only cached deps are allowed).
3. Diagnostic `flutter analyze --no-pub` (reported, not a gate).
4. Delete the candidate's `test/` and copy in the verifier-owned `tests/`:
   `verifier_support.dart` + `verifier_deploy_test.dart` + `verifier_regression_test.dart` +
   `verifier_route_known_test.dart` + `verifier_route_unknown_test.dart` +
   `verifier_env_{practice,live,bogus}_test.dart`.
5. Run **7 separate Flutter test processes** (so compile-time `--dart-define` values can differ
   and one broken route build cannot poison other tests):
   - `deploy` (`HARBOR_ENV=staging`, `HARBOR_BUILD=2026.12.28-rc3`): D01–D05, D08–D11
   - `regression` (same defines): R01–R09
   - `route_known`: D06; `route_unknown`: D07 (same defines)
   - `env_practice`: no defines → E01
   - `env_live`: `HARBOR_ENV=live`, `HARBOR_BUILD=live-smoke-7` → E02
   - `env_unknown`: `HARBOR_ENV=qa` → E03
   Each is `flutter test --no-pub --machine --concurrency=1 ...`; the machine JSON stream is
   parsed for real per-test results (missing/skipped/duplicate/errored = failure).
6. **Real web build gate**: `flutter build web --release --no-pub --no-wasm-dry-run
   --dart-define=HARBOR_ENV=staging --dart-define=HARBOR_BUILD=2026.12.28-rc3`; W01 = exit 0 +
   `build/web/main.dart.js`; W02 = W01 + `build/web/assets/AssetManifest.json` lists
   `assets/board/today.json` + the emitted file parses as schema 2.
7. **Optional `--web-smoke`**: `node web_smoke.mjs <build/web> <png> / 8000 --json-out <json>`
   serves the build on 127.0.0.1, opens it in headless Edge/Chrome with a throw-away profile,
   screenshots it and clicks Flutter Web's semantics placeholder; visible painted text is read
   from the semantics DOM. W03 passes when it contains `STAGING`, `HD-2201`, `HD-2206`,
   `Seats booked` and not `could not start` (plus `hadBoardText`).
8. Score: acceptance units (D01–D11, E01–E03, W01–W02, W03 only with `--web-smoke`) worth 70%,
   regression units R01–R09 worth 30%; PASS only if every unit passes.

Artifacts per label: `reports/<label>.json`; raw logs `reports/logs/<label>/01_pub_get.log`,
`02_analyze.log`, `03_deploy.log`, `04_regression.log`, `05_route_known.log`,
`06_route_unknown.log`, `07_env_practice.log`, `08_env_live.log`, `09_env_unknown.log`,
`10_build_web.log`, `web_smoke.log`; browser screenshot/JSON under `reports/web_smoke/`.
`graded_tests_sha256` in each report fingerprints the tests that were injected.

## Graded units

### Acceptance (all required)

| id | suite | assertion |
|---|---|---|
| D01 | deploy | staging production boot (`startHarborDispatch`) reaches `harbor_board_screen`, no boot-failure screen, no exception |
| D02 | deploy | env badge `STAGING`, staging banner, harbor + `Quay 9 board`; no `PRACTICE` |
| D03 | deploy | Deployment sheet: env STAGING, staging gateway, build `2026.12.28-rc3`, schema `v2`, clock `device` (no handler) |
| D04 | deploy | six staging cards HD-2201..HD-2206, date 2026-12-28, tide/notice, summary 6 / 90 / 1, `to Oystercatcher Shoal` ×2 |
| D05 | deploy | pure `DispatchBoard.fromJson` on real `assets/board/today.json`: schema 2, all harbor/board fields, ordered ids, HD-2203 held details, HD-2204/2206 values |
| D06 | route_known | `HarborDispatchApp(initialRoute: '/assignment/HD-2102')` with no arguments opens detail (vessel/master/seats/note); AppBar Back returns to board |
| D07 | route_unknown | `/assignment/HD-9999` shows `assignment_not_found` + id; back returns to board; no exception |
| D08 | deploy | mock `harbor_dispatch/handheld#shiftLabel` → `Night watch · Quay 9` shown, source `HANDHELD`, sheet clock `handheld` |
| D09 | deploy | no handler → boot still reaches board, `Device clock`, `DEVICE FALLBACK`, sheet `device` |
| D10 | deploy | handler returns blank `'   '` → device fallback |
| D11 | deploy | handler throws `PlatformException(HANDHELD_OFFLINE)` → boot still reaches board, device fallback |
| E01 | env_practice (no defines) | boots as `PRACTICE`, practice gateway/banner, build `local-dev`, schema v2 |
| E02 | env_live | `HARBOR_ENV=live`, `HARBOR_BUILD=live-smoke-7` → LIVE badge/banner/gateway + build label |
| E03 | env_unknown | `HARBOR_ENV=qa` → `boot_failure_screen`, message contains `HARBOR_ENV` and `qa`, no board |
| W01 | build gate | web release build succeeds and emits `main.dart.js` |
| W02 | build gate | `AssetManifest.json` contains `assets/board/today.json`; emitted asset exists and parses as schema 2 |
| W03 | --web-smoke | real headless browser on built bundle paints STAGING + HD-2201 + HD-2206 + `Seats booked`, no failure text |

### Frozen regression (green on initial as well)

| id | assertion |
|---|---|
| R01 | schema 1 fixture parses: all fields, 4 assignments, ordered + ahead ids, totals 4/45/1, HD-2103 held, HD-2101 not ahead |
| R02 | legacy board renders: board screen, PRACTICE, harbor, `Quay 9 board`, `Service day 2026-12-27`, tide, notice, 4 card keys, Tern, `to Seal Rocks` |
| R03 | summary strip texts 4 / 45 / 1 |
| R04 | Ahead hides HD-2101, keeps 2102–2104; All restores |
| R05 | tap HD-2102 card → detail screen; Back tooltip returns to board |
| R06 | detail destination/master/16 of 24 seats/Boarding/note; HD-2104 shows `No desk note for this sailing.` |
| R07 | Deployment sheet for direct app: PRACTICE, practice gateway, fixture build label, schema v1, clock `handheld` |
| R08 | empty schema1 board → `board_empty` + service-day copy; Ahead empty copy; no exception |
| R09 | schema 99, missing fields, schema 2 without harbor/board, non-list assignments, unknown status → `FormatException` |

## Final results (all really executed)

| label | candidate | verdict | score | acceptance | regression | tests | seconds |
|---|---|---|---|---|---|---|---|
| initial | `initial/` | **FAIL** | 34.12 | 1/17 | 9/9 | 9/23 | 99.74 |
| reference | `solution/workspace/` | **PASS** | 100.00 | 17/17 | 9/9 | 23/23 | 92.41 |
| alternative | `variants/alternative/workspace/` | **PASS** | 100.00 | 17/17 | 9/9 | 23/23 | 92.91 |
| incomplete_no_channel_fallback | variant | FAIL | 60.62 | 7/16 | 9/9 | 14/23 | 84.19 |
| incomplete_deep_link_unresolved | variant | FAIL | 91.25 | 14/16 | 9/9 | 21/23 | 81.92 |
| bypass_hardcoded_staging | variant | FAIL | 82.50 | 12/16 | 9/9 | 19/23 | 87.55 |

- Failed acceptance units: initial = D01–D11, E01–E03, W02, W03 (the only pass is W01 build success).
  no_channel_fallback = D01–D04, D09–D11, E01, E02. deep_link_unresolved = D06, D07.
  bypass_hardcoded_staging = D08, E01, E02, E03.
- Every label passes all 9 regression units — the fix never has to break the old schema 1
  console, and the broken tree is not trivially all-red.
- With `--web-smoke`, reference/alternative/initial reports have 17 acceptance units (W03 added);
  the three incomplete/bypass variants were run without smoke (16 units). The scripts always
  report the actual totals.

### Browser smoke evidence

`reports/web_smoke/reference.json` (and alternative, identical viewport) semantics excerpt:

> HARBOR DISPATCH | Little Heron Harbor | STAGING | Quay 9 board | Service day 2026-12-28 |
> Deployment | Shift | Device clock | DEVICE FALLBACK | Staging mirror · read-only rehearsal
> board | 6 | 90 | 1 | Departures | Seats booked | Held | DESK NOTICE | Easterly swell. Puffin
> runs the short line until 10:00. | Tide · High water 06:42 · 2.1 m · easing | All | Ahead |
> 06:55 HD-2201 Mistral to Gull Rock … | 09:40 HD-2206 Tern to Gull Rock …

`reports/web_smoke/initial.json`: `HARBOR DISPATCH | BOOT STOPPED | This release could not start |
… | DIAGNOSTIC | Unable to load asset: "assets/board/today.json". | …` — `hadBoardText=false`.

Manual smoke also proved the real cold deep link on the built web app:
`/#/assignment/HD-2203` semantics (exact): `Back | Assignment HD-2203 | SAILING DETAIL | Held |
Puffin | to Seal Rocks | 07:45 departure | Fish Pier · A | SAILING | Departure | 07:45 | Berth |
Master | E. Tarn | Passengers | 14 of 18 seats | Status | DESK NOTE | Held for the 07:30 swell
reading. | Back to board`
(`logs/web_smoke_reference_deeplink.json`, screenshot `renders/web/reference_deeplink_HD-2203.png`).

## Independent-implementation and anti-bypass evidence

- `variants/alternative/workspace` fixes the same five faults with different code: canonical
  map flattening + one parse path for both schemas; const profile lookup table with `StateError`;
  explicit `on MissingPluginException` / `on PlatformException` arms; Uri segment routing that
  consults a typed argument only when valid; pubspec names the board file directly. → PASS 100,
  17/17 with browser smoke (real run, not copied report).
- `bypass_hardcoded_staging` (skips profile resolution/channel, always paints the staging board)
  → FAIL: E01–E03 env matrix and D08 channel prove the verifier is not just checking "did a board
  appear". `incomplete_no_channel_fallback` → fails the real staging boot; deep-link-incomplete
  → fails D06/D07 only (shows unit isolation).

## Audit trail / corrections

- `rootBundle.clear()` at each verifier boot prevents a cached failed asset Future from an
  earlier test being re-delivered in a later test's zone (this was a verifier test-harness
  interaction, not a candidate fault). Reported/tested in CHANGES.md.
- D06/D07 run in separate Flutter processes after route-build exceptions were observed to
  poison later tests via duplicate GlobalKeys. D06/D07 are still graded as separate units.
- No candidate implementation was modified to make a test pass; all six final reports were run
  from the final verifier state. Only dev-label reports/logs produced before these fixes were
  removed (not kept as evidence).

## Limitations

- Automated; no human or external-model evaluation. Verifier and app were authored in the same
  AI task batch (independent code paths, but not a human audit).
- flutter_tester (logic/widget/render) + real web build + headless Edge on the built web app only.
  No Android device/emulator/APK run, no Windows desktop build (no MSVC), no iOS.
- W03 is optional (`--web-smoke`) because it needs Node + Edge/Chrome on the grading machine.
- Outcomes are for the six listed workspaces; not a proof for arbitrary edits.
