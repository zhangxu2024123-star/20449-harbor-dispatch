# 20449 · HANDOFF — Harbor Dispatch deployment triage (v1, complete)

## Status

**Complete / ready for lead review and platform submission.** No platform, GitHub or Feishu
calls were made from this sub-agent; no tokens were read; nothing outside `b2_20261228/20449/`
was modified except the final zip/sha sidecar under `b2_20261228/`.

- Package root: `b2_20261228/20449/` (this directory)
- Final zip: `b2_20261228/20449_harbor_dispatch_v1.zip` (root folder `20449/`, no `build/`,
  `.dart_tool/`, `_work/`, caches). SHA-256 is in the delivery message and the sibling
  `20449_harbor_dispatch_v1.zip.sha256` file.
- Result matrix: initial FAIL 34.12, reference PASS 100, alternative PASS 100, three
  incomplete/bypass variants FAIL (60.62 / 91.25 / 82.50).

## What the lead should know in 30 seconds

- Original fictional app **Harbor Dispatch** (Little Heron Harbor · Quay 9), Flutter 3.35.5,
  5 layered deployment faults in `initial/`, full reference in `solution/workspace/` +
  `solution/reference.patch` (validated by `git apply --check` and full apply).
- Verifier is real: 7 `flutter test --machine` processes (staging defined build, legacy
  regression, two isolated route tests, 3 separate env-matrix builds) + a real release
  `flutter build web` + optional headless-Edge semantics smoke of the built bundle. Reports and
  raw logs are in `verifier/reports/`.
- Evidence: 8 flutter_tester phone renders (`renders/reference/`), 3 headless browser shots
  (`renders/web/`) plus verifier smoke shots in `verifier/reports/web_smoke/`; `logs/` has
  initial/reference self-test + analyze + build logs and manual smoke JSONs.
- Honest limit: no Android device/APK build (offline Gradle cache lacks androidx AARs), no
  Windows build (no MSVC), no iOS; runtime verified on flutter_tester and real web build in
  headless Edge. See ENVIRONMENT.md.

## Files a reviewer will want

| file | why |
|---|---|
| `TASK.md` | solver-facing statement + public contract + keys/copy + grading summary |
| `PROBLEM.md` | Chinese overview: faults, reference fix, unit list, result table |
| `verifier/REPORT.md` | what each D/E/W/R unit asserts, results per label, browser excerpts |
| `verifier/reports/{initial,reference,alternative,...}.json` | machine-readable final verdicts/log paths |
| `verifier/verify.py` + `verifier/tests/` | re-run the independent grader |
| `solution/reference.patch` | 7-file diff against initial (apply at initial root) |
| `renders/reference/01..08*.png`, `renders/web/*.png` | real renders/screenshots |
| `SHA256SUMS.txt` | hashes of every packaged file (verify from package root) |

## Re-run the grade (≈75–100 s per label on this box)

```powershell
$py = 'C:\Users\Zhangxu\AppData\Local\Programs\Python\Python312\python.exe'
& $py -X utf8 verifier\verify.py --candidate solution\workspace --label reference --web-smoke
& $py -X utf8 verifier\verify.py --candidate initial --label initial --web-smoke
& $py -X utf8 verifier\verify.py --candidate variants\alternative\workspace --label alternative --web-smoke
& $py -X utf8 verifier\verify.py --candidate variants\incomplete_no_channel_fallback --label incomplete_no_channel_fallback
& $py -X utf8 verifier\verify.py --candidate variants\incomplete_deep_link_unresolved --label incomplete_deep_link_unresolved
& $py -X utf8 verifier\verify.py --candidate variants\bypass_hardcoded_staging --label bypass_hardcoded_staging
```

(These labels overwrite the matching reports/logs; any other label writes new files and is safe.)

## Package assembly notes

- Zip was built from a clean staging copy: `initial/`, `solution/` (incl. patch), `variants/`,
  `verifier/` (tests, verify.py, web_smoke.mjs, REPORT.md, reports incl. logs & web_smoke PNGs),
  `logs/`, `renders/`, root docs, `SHA256SUMS.txt`. Excluded: `build/`, `.dart_tool/`, `.idea/`,
  `_work/` (author scratch), `*.iml`, `.flutter-plugins-dependencies`.
- Workspace-level builds were cleaned from all shipped workspaces before hashing. `pubspec.lock`
  is kept (offline reproducibility). `android/local.properties` (offline machine paths) removed.
- If you need a solver-only archive, take `initial/` + `TASK.md` only; the reference/verifier
  live at package root and would be answers. (Not produced here to avoid changing the requested
  package shape.)

## Remaining for the lead

1. Optionally package/publish this zip (GitHub repo + Release were done by the lead for sibling
   orders, not by this sub-agent).
2. Submit order 20449 with the zip asset + SHA, update the platform text/attachment per usual
   flow, notify buyer if that is the standing procedure.
3. Nothing technical is known-blocking in this package. The only disclosed gaps are the
   platform-build limitations above.
