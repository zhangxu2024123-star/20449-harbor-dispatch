# 20449 · Environment / reproduction

## Machine

- Windows 11, PowerShell.
- Flutter **3.35.5 stable** at `D:\dev\flutter_windows_3.35.5-stable\flutter`
  (framework revision `ac4e799d237041cf905519190471f657b657155a`,
  engine `d3d45dcf251823c1769909cd43698d126db38deb`), embedded Dart **3.9.2** windows_x64.
- Offline pub cache: `C:\Users\ZhangXu\AppData\Local\Pub\Cache` (27 cached packages: only the
  Flutter SDK / flutter_test / flutter_lints 5.0.0 dependency closure; **no third-party app
  dependency**). `PUB_HOSTED_URL`/mirror can differ, but `dart pub get --offline` works.
- Node v22.22.1 (global `WebSocket`) and Microsoft Edge at
  `C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe` — used only for the optional
  browser smoke.
- Python 3.12 (`C:\Users\Zhangxu\AppData\Local\Programs\Python\Python312\python.exe`) for
  `verifier/verify.py`.

## Commands (any candidate workspace that contains pubspec.yaml)

```powershell
$env:FLUTTER_ROOT = 'D:\dev\flutter_windows_3.35.5-stable\flutter'
$env:PUB_CACHE    = "$env:LOCALAPPDATA\Pub\Cache"
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'

cd <workspace>
& "$env:FLUTTER_ROOT\bin\cache\dart-sdk\bin\dart.exe" pub get --offline
& "$env:FLUTTER_ROOT\bin\flutter.bat" analyze --no-pub
& "$env:FLUTTER_ROOT\bin\flutter.bat" test --no-pub
```

`test/render_screens_test.dart` (solution only) writes PNGs to `$env:HARBOR_RENDER_DIR`
(default `renders`); set it to `...\renders\reference` to refresh the shipped renders.

## Real web build (the deployment target of this task)

```powershell
& "$env:FLUTTER_ROOT\bin\flutter.bat" build web --release --no-pub --no-wasm-dry-run `
  --dart-define=HARBOR_ENV=staging --dart-define=HARBOR_BUILD=2026.12.28-rc3
```

Observed on this machine: 25–33 s, exit 0, `build/web/main.dart.js` + `build/web/assets/...`.
Solved build's `AssetManifest.json` contains `assets/board/today.json`; the initial build's does
not (its asset list lacks `assets/board/`).

Browser smoke (serves the build dir on a random 127.0.0.1 port, fresh headless Edge profile):

```powershell
node verifier\web_smoke.mjs <build\web dir> shot.png / 8000 --json-out smoke.json
node verifier\web_smoke.mjs <build\web dir> detail.png "/#/assignment/HD-2203" 8000 --json-out detail.json
```

It captures a real screenshot, then enables Flutter Web's semantics placeholder and reads the
painted text back via the semantics DOM. Reference staging: `STAGING`, `Harbor Dispatch`,
`HD-2201..2206`, `Seats booked`, `DEVICE FALLBACK`; initial staging: `BOOT STOPPED`,
`Unable to load asset: "assets/board/today.json".`

## Independent verifier

```powershell
python verifier\verify.py --candidate solution\workspace --label reference --web-smoke
python verifier\verify.py --candidate initial --label initial --web-smoke
python verifier\verify.py --candidate variants\alternative\workspace --label alternative --web-smoke
python verifier\verify.py --candidate variants\incomplete_no_channel_fallback --label incomplete_no_channel_fallback
python verifier\verify.py --candidate variants\incomplete_deep_link_unresolved --label incomplete_deep_link_unresolved
python verifier\verify.py --candidate variants\bypass_hardcoded_staging --label bypass_hardcoded_staging
```

- `--candidate` can be any directory with `pubspec.yaml`; the verifier copies it to the temp
  directory (`--workdir` overrides parent) and never edits the candidate.
- `--web-smoke` adds unit W03 (headless browser) to acceptance; it needs Node + Edge/Chrome.
- `--skip-build` skips W01/W02 for quick diagnosis; `--keep` preserves the scratch copy.
- Report: `verifier/reports/<label>.json`; raw logs `verifier/reports/logs/<label>/`;
  browser screenshots `verifier/reports/web_smoke/`.
- Default flutter root is the path above; override with `--flutter-root` or `FLUTTER_ROOT`.
- The verifier takes ~75–100 s per label on this machine (5 Flutter test processes + web build;
  +~11 s for browser smoke).

## What is NOT verified here (honest limits)

- **No Android device/emulator run, no APK build.** The earlier probe (preserved as
  `logs/probe_android_gradle_offline_failure.log`) reached Gradle but
  `:app:checkDebugAarMetadata` failed offline:
  `Could not download fragment-1.7.1.aar ... No cached version available for offline mode` (plus
  window/activity AARs). So `android/` is generated Flutter scaffolding plus a manifest label and
  app-link intent filter; it is **not compiled** in this task. The Android-side handheld channel
  handler is not in this repo by design (separate handheld shell).
- **No Windows desktop build.** `flutter build windows` fails here with
  `Unable to find suitable Visual Studio toolchain` (`logs/probe_windows_toolchain_missing.log`).
  Therefore `windows/` is not shipped and no Windows claim is made.
- No iOS folder/toolchain, no real device first-run, no human reviewer, no external solver run.
- Android/web are the two shipped platform folders; the graded runtime is flutter_tester +
  headless Chromium/Edge on the real web build.

## Raw exploration material

`logs/probe_*.log` keeps the few previous-agent probe results that document the limits above
(template web build success, missing MSVC, offline Android Gradle failure). `_work/` is now only
the author's small helper scripts + manual smoke JSONs (the huge probe/build caches were
removed); it is **not** part of the deliverable zip and is not needed for reproduction. The
canonical evidence is under `logs/`, `renders/`, `verifier/reports/`.
