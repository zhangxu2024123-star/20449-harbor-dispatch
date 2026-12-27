# Harbor Dispatch — Quay 9 console

An offline Flutter dispatch console for the fictional **Little Heron Harbor**. Quay coordinators
see the day's sailing board, open an assignment, and check which deployment wiring the bundle
they are holding is actually running.

```
lib/
  main.dart                       startHarborDispatch() guarded production entry
  app.dart                        HarborDispatchApp (board / profile / clock + initialRoute)
  deployment/
    deployment_bootstrap.dart     real boot: env → release manifest → board asset → channel → app
    deployment_profile.dart       practice / staging / live profiles
    handheld_bridge.dart          harbor_dispatch/handheld shiftLabel handshake
    harbor_routes.dart            / and /assignment/<id> route table
  models/dispatch_board.dart      schema 1 + schema 2 board model
  screens/                        board, assignment detail, assignment not found
  ui/boot_failure_app.dart        guarded diagnostic page shown when assembly fails
  widgets/                        status chip, deployment sheet
assets/
  board/today.json                current registry export (schema 2)
  release/harbor_release.json     names the board asset for this release
  fonts/, licenses/               Roboto (Apache 2.0) + Material icon licence text
```

## Run

```powershell
$env:FLUTTER_ROOT  = 'D:\dev\flutter_windows_3.35.5-stable\flutter'
$env:PUB_CACHE     = "$env:LOCALAPPDATA\Pub\Cache"
& "$env:FLUTTER_ROOT\bin\cache\dart-sdk\bin\dart.exe" pub get --offline
& "$env:FLUTTER_ROOT\bin\flutter.bat" test --no-pub
& "$env:FLUTTER_ROOT\bin\flutter.bat" analyze --no-pub
```

Developer tests in `test/` build `HarborDispatchApp` directly from fixtures. They are a quick
baseline check, **not** the deployment check.

## Release builds (this is what staging runs)

```powershell
flutter build web --release --no-pub --no-wasm-dry-run `
  --dart-define=HARBOR_ENV=staging `
  --dart-define=HARBOR_BUILD=2026.12.28-rc3
```

`HARBOR_ENV` selects `practice` (the default for local builds), `staging` or `live`.
`HARBOR_BUILD` is the build label on the Deployment sheet (default `local-dev`).

## Deployment contract in one glance

| env | badge | gateway |
|---|---|---|
| practice | PRACTICE | https://practice.harbor-dispatch.invalid/v1 |
| staging | STAGING | https://staging.harbor-dispatch.invalid/v1 |
| live | LIVE | https://dispatch.harbor-dispatch.invalid/v1 |

- The board export is schema 2 (`harbor` + `board` objects). Old schema 1 fixtures must keep
  parsing: the console still opens archived/practice boards.
- `harbor_dispatch/handheld#shiftLabel` is answered only by the (separately deployed) rugged
  handheld shell. When no handler exists — web, CI, desktop — the console must fall back to
  `Device clock` instead of failing the boot.
- `/assignment/<id>` is a cold-start deep link (`#/assignment/HD-2203` on the web build). It must
  work without Navigator arguments.
- The Deployment sheet (the settings icon in the masthead) shows the live profile, gateway, build
  label, board schema and shift-clock source.

The release incident for this quay-board 2 build is written up in the task package's `TASK.md` /
`PROBLEM.md`; the acceptance harness is `verifier/verify.py`.
