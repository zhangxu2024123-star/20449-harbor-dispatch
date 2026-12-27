# 20449 · Harbor Dispatch — staging release stops at boot (Flutter deployment triage)

**Task type:** deployment troubleshooting · Flutter mobile/web console · medium
**Workspace to fix:** `initial/` (a normal Flutter 3.35.5 project, package name `harbor_dispatch`)

## The product

Harbor Dispatch is the Quay 9 launch-dispatch console for the fictional **Little Heron Harbor**.
It shows the day's sailing board (vessel, berth, departure, destination, passengers / seats,
master, status, desk note), an assignment detail screen, a small "Ahead" filter and a Deployment
sheet showing which environment/build a bundled console is actually running.

The console is offline: its board comes from a bundled JSON export, so the two "gateway" URLs in
the profiles are deployment metadata only (they use the reserved `.invalid` TLD and are never
dialled).

## The incident

The old local workflow is green:

```
flutter test --no-pub          # 4 legacy widget tests pass on the initial tree
```

Those tests build `HarborDispatchApp` directly with an in-memory **schema 1** fixture. They never
exercise the deployment boot path.

The release pipeline builds the staging console as:

```
flutter build web --release \
  --dart-define=HARBOR_ENV=staging \
  --dart-define=HARBOR_BUILD=2026.12.28-rc3
```

After the quay-board 2 release was packaged, the staging console no longer reaches the board. It
paints the guarded failure page instead:

```
This release could not start
Unable to load asset: "assets/board/today.json".
The asset does not exist or has empty data.
```

Fix the deployed release **at its root causes** so the staging build boots into the real staging
board with its real configuration. There is more than one deployment defect in the chain: expect
to work through the boot path (environment → release manifest → asset bundle → board schema →
platform channel handshake → routing) and to keep the pre-incident console behaviour intact.

Do not paper over the failure: no swallowing boot errors to show a fake board, no hard-coded
environment or labels, no deleting access guarantees. The verifier runs the same boot path in
four different build environments and also opens the finished web build in a real browser.

## What to deliver

Fix the project in place under `initial/` (or provide a `solution/workspace/` copy built from it —
the grader takes a workspace directory that contains `pubspec.yaml`). Use only packages already
available in the offline pub cache (Flutter SDK, `flutter_test`, `flutter_lints`); the app needs
no network at build or run time beyond the local SDK.

## Public contract (stable names — the verifier imports these)

The verifier is a black-box customer of the following public API. Keep the names, paths and
semantics; you may add or refactor internals freely.

### Entry point and assembly

- `lib/main.dart` exports `Future<void> startHarborDispatch()`.
  `main()` awaits it. It must boot through `DeploymentBootstrap.boot()` and render
  `HarborDispatchApp` on success, or `BootFailureApp(error: ...)` (with the diagnostic text, keys
  below) on a real assembly failure such as an unknown `HARBOR_ENV`.
- `lib/deployment/deployment_bootstrap.dart`: `DeploymentBootstrap.boot()` resolves the
  build environment, reads `assets/release/harbor_release.json`, loads the `boardAsset` it names,
  parses it and reads the handheld shift clock. `HarborBoot` carries `profile`, `board`, `clock`,
  `buildLabel`.
- `lib/app.dart`:

  ```dart
  const HarborDispatchApp({
    Key? key,
    required DispatchBoard board,
    required DeploymentProfile profile,
    required ShiftClock clock,
    String buildLabel = 'local-dev',
    String? initialRoute,
  })
  ```

### Board data (`lib/models/dispatch_board.dart`)

- `DispatchBoard.fromJson(Map<String, dynamic>)` must accept **both** wire schemas:
  - schema 1 (legacy, flat): `schema: 1` (or absent), `harborName`, `harborCode`, `quay`,
    `serviceDate`, `tide`, `notice`, `assignments: [...]`.
  - schema 2 (current, see `assets/board/today.json`): top-level `schema: 2`, `exportedBy`,
    `harbor: {name, code, quay}` and `board: {serviceDate, tide, notice, assignments}`.
    Assignment objects have the same fields in both schemas.
- Keep `Assignment` / `AssignmentStatus` fields and the existing getters (`orderedAssignments`,
  `aheadAssignments`, `departureCount`, `seatsBooked`, `heldCount`, `findById`). Unknown schema
  numbers, missing sections or malformed records must throw `FormatException` — never silently
  produce an empty board.
- The bundled staging board is `assets/board/today.json` and must make it into the built bundle
  (real web build + `AssetManifest.json`).

### Environment (`HARBOR_ENV` / `HARBOR_BUILD`)

- `HARBOR_ENV` is the compile-time environment define: `practice` (default when unset), `staging`,
  `live`. An unknown value must **fail the boot** with a diagnostic that names `HARBOR_ENV` and the
  offending value — never silently degrade to practice.
- `HARBOR_BUILD` is the build label shown on the Deployment sheet; default `local-dev`.
- `DeploymentProfile.practice/staging/live` keep these records (copy/labels/gateways are part of
  the contract):

  | env | badge | banner | gateway |
  |---|---|---|---|
  | practice | `PRACTICE` | `Practice harbour · dry-run console · no sailings are moved` | `https://practice.harbor-dispatch.invalid/v1` |
  | staging | `STAGING` | `Staging mirror · read-only rehearsal board` | `https://staging.harbor-dispatch.invalid/v1` |
  | live | `LIVE` | `Live dispatch desk · Quay 9 operations` | `https://dispatch.harbor-dispatch.invalid/v1` |

- `DeploymentProfile.fromKey(String)` / `fromEnvironment()` keep resolving a `DeploymentProfile`.

### Handheld shift clock (`lib/deployment/handheld_bridge.dart`)

- Channel name `harbor_dispatch/handheld`, method `shiftLabel`. The rugged handheld shell is a
  separately deployed host; a web build, desktop preview, CI test or a phone without the shell has
  no handler. That is **normal** and must never block or fail the boot.
- A non-empty string answer becomes the shift label with `source == 'handheld'`.
  Missing handler (`MissingPluginException`), `PlatformException`, a null/blank answer or other
  channel failure must resolve to `ShiftClock.device` — label `Device clock`, `source == 'device'`.
- `ShiftClock(label: ..., source: ...)` and its `fromHandheld` getter stay public.

### Routing (`lib/deployment/harbor_routes.dart`)

- `/` is the board.
- `/assignment/<id>` is a real cold-start deep link: an app started with
  `HarborDispatchApp(..., initialRoute: '/assignment/HD-2102')` has no Navigator arguments. The
  assignment must be resolved from the loaded board. A known id opens that assignment's detail;
  an unknown id shows the friendly `AssignmentNotFoundScreen` (no exception, no red error page)
  and its Back action returns to the board.
- In-app card taps keep working, and Back from a deep-linked detail returns to the board.
- The Android manifest already declares the `harbordispatch://quay9` app-link filter for
  `/assignment/<id>`; the Flutter route table is the piece under test.

## Visible contract (Keys and copy the verifier finds)

Put these `ValueKey<String>` keys on the widget/text they describe (they already exist in the
initial UI except where noted). Do not rename them.

- Main app: `harbor_board_screen` (Scaffold), `env_badge` (Text), `env_banner` (Text),
  `board_harbor`, `board_title`, `board_service_date`, `board_tide`, `board_notice`,
  `summary_departures`, `summary_seats`, `summary_held`,
  `shift_clock_label`, `shift_clock_source` (`HANDHELD` / `DEVICE FALLBACK`),
  `deployment_button` (open sheet), `deployment_sheet`,
  `deployment_env_value`, `deployment_gateway_value`, `deployment_build_value`,
  `deployment_schema_value`, `deployment_clock_value` (`handheld` / `device`),
  `filter_all`, `filter_ahead`, `assignment_card_<id>`, `board_empty`.
- Assignment detail: `assignment_screen_<id>` (Scaffold), `detail_vessel`, `detail_destination`,
  `detail_master`, `detail_seats`, `detail_status`, `detail_note`, `back_to_board`.
  The AppBar back action has the tooltip `Back`; the detail body also has a `back_to_board` button.
- Not-found: `assignment_not_found` (Scaffold), `not_found_back`.
- Boot failure: `boot_failure_screen` (Scaffold), `boot_failure_message` (Text containing the
  diagnostic).

The exact labels and copy already present in the initial UI are part of the contract; fix
behaviour, don't restyle or rename copy.

## Pre-incident behaviour that must keep working (regression)

- A schema 1 board still parses and its summary is right (`4` departures, `45` seats booked,
  `1` held on the frozen legacy fixture used by the verifier).
- Board renders every assignment card; harbour name, quay title, service date, tide, notice.
- `Ahead` hides arrived sailings; `All` restores them.
- Tapping a card opens detail, the AppBar back returns to the board.
- Detail shows vessel/destination/master/status/passenger ratio/desk note; an empty note shows
  `No desk note for this sailing.`
- The Deployment sheet opens for a directly built app (profile, gateway, build label, board schema
  version, clock source).
- An empty board (zero assignments) shows `board_empty` and its empty-state copy.
- Unknown / malformed board documents throw `FormatException`.

## How you are graded (summary)

`verifier/verify.py --candidate <workspace>` copies the workspace, replaces every test file with
verifier-owned tests, resolves deps offline, runs Flutter's real test engine and a real
`flutter build web`. Graded units:

- **Acceptance (70%)** — staging boot reaches the board; STAGING profile/badge/banner/gateway/build
  on the Deployment sheet; all six bundled staging assignments and totals (`6` / `90` / `1`);
  schema 2 parsing; cold deep links (known + unknown); handheld label used; no-handler / blank /
  platform-error fallbacks; default practice build; LIVE build; unknown `HARBOR_ENV=qa` rejected
  with a diagnostic naming `HARBOR_ENV` and `qa`; a successful web build whose asset manifest
  contains the board asset; optional headless-browser smoke of the built bundle.
- **Frozen regression (30%)** — the legacy console behaviour above, built directly from
  `HarborDispatchApp` with a schema 1 fixture (green on the broken initial tree too).
- The verdict is all-or-nothing: every graded unit must pass. Missing, skipped, duplicate or
  errored tests count as failures.

Run the same checks yourself:

```
python verifier/verify.py --candidate initial --label my-attempt
```

(Use the Flutter SDK at the path in `ENVIRONMENT.md`; `--flutter-root` overrides it.)
