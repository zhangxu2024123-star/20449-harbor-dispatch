# 20449 · CHANGES — what was built, in what order, and what was corrected

Version **v1** (2026-12-27). No earlier submitted version of order 20449 exists; the previous
agent had only left a default `flutter create` template in `solution/workspace` and probes in
`_work/`. That scaffold was replaced by this complete task package.

## Built for v1

- **Product**: original Harbor Dispatch Flutter app (board / assignment detail / not-found /
  boot-failure / deployment sheet), schema 1+2 model, 3 deployment profiles, offline bundled
  staging board (`assets/board/today.json`, 6 sailings), release manifest, Roboto font assets.
- **Initial faults** (5, layered):
  1. `pubspec.yaml` omits the `assets/board/` bundle declaration → boot asset load fails.
  2. `DispatchBoard.fromJson` only handles legacy schema 1 → schema 2 raises `FormatException`.
  3. `DeploymentProfile.fromEnvironment` reads `HARBOR_MODE` instead of `HARBOR_ENV`; unknown
     env keys silently fall back to practice.
  4. `readShiftClock()` does not guard `MissingPluginException`/`PlatformException`/blank answer.
  5. `/assignment/<id>` route casts `settings.arguments! as Assignment` (cold deep link has none);
     no user-facing not-found route.
- **Reference solution** `solution/workspace` + `solution/reference.patch` (applies cleanly to
  `initial/` with `git apply`), plus two developer test files added by the fix
  (`test/deployment_today_test.dart`, `test/render_screens_test.dart`).
- **Independent verifier**: 5 Flutter test processes (deploy D01–D05,D08–D11; frozen regression
  R01–R09; D06 and D07 each isolated in their own process; env matrix E01/E02/E03 in three
  separate builds), real web build gate W01/W02, optional headless-Edge smoke W03.
- **Variants**: `alternative` (different correct implementation), `incomplete_no_channel_fallback`,
  `incomplete_deep_link_unresolved`, `bypass_hardcoded_staging`.
- **Evidence**: `verifier/reports/*.json` + raw logs, 8 Flutter-rendered phone screenshots
  (`renders/reference/`), 3 real browser screenshots (`renders/web/`, plus verifier
  `reports/web_smoke/*.png`), build/test logs (`logs/`), docs and `SHA256SUMS.txt`.

## Measured results (real runs on this machine)

| label | verdict | score | acceptance | regression | tests |
|---|---|---|---|---|---|
| reference | PASS | 100.00 | 17/17 (with W03 smoke) | 9/9 | 23/23 |
| alternative | PASS | 100.00 | 17/17 (with W03 smoke) | 9/9 | 23/23 |
| initial | FAIL | 34.12 | 1/17 (only W01) | 9/9 | 9/23 |
| incomplete_no_channel_fallback | FAIL | 60.62 | 7/16 | 9/9 | 14/23 |
| incomplete_deep_link_unresolved | FAIL | 91.25 | 14/16 | 9/9 | 21/23 |
| bypass_hardcoded_staging | FAIL | 82.50 | 12/16 | 9/9 | 19/23 |

`initial` acceptance failures: D01–D11, E01–E03, W02, W03. See `verifier/REPORT.md`.

## Corrections / audit trail during authoring (no result was massaged)

- Initial `flutter analyze` had real errors after the first draft (name shadowing in route
  generator; non-exhaustive switch; unnecessary casts). Fixed by changing `AssignmentStatus` to a
  real Dart enum, using `HarborRoutes.board`, removing unnecessary casts; final source: analyze
  clean for initial, solution, alternative.
- A solution self-test tapped the off-screen `back_to_board` button at 800×600; switched the test
  to the AppBar `Back` tooltip (which the verifier also uses). No production behaviour changed.
- First full verifier run on `initial` hung after D01. Cause: `rootBundle` caches a failed asset
  Future; a later test boot re-threw the cached error in the earlier test's zone
  ("test failed after it had already completed"). Fixed **verifier-side** by `rootBundle.clear()`
  at the start of each `bootProduction` (a real process boots once; this does not change what the
  candidate code does). No candidate code was changed to accommodate it.
- D06/D07 failures in the route-bug variant left Flutter's widget tree poisoned for later tests in
  the same process (duplicate GlobalKey exceptions cascaded into D08). Moved D06 and D07 into
  their own single-test Flutter processes; both remain graded via their D06/D07 ids. After this
  split the deep-link-incomplete variant fails exactly D06+D07 (14/16), proving unit isolation.
- Verifier `finish()` originally wrote the report before the `finally` set `seconds_total` /
  `kept_workspace`; now `finish()` stamps seconds and the finally rewrites the JSON so the report
  carries final timing.
- Render test analyzer noise (`dart:typed_data` unnecessary import, unused optional param) fixed;
  solution analyze is clean.
- `reference.patch` first written with PowerShell `>` (UTF-16) and rejected by `git apply`; rewritten
  via `git diff --cached --output=` (UTF-8), validated by `git apply --check` and a full apply on
  a fresh initial copy. Line-ending-normalised content equals the solution.

## Not changed / not done

- No platform submission, no GitHub repo/Release, no ClawHunt/Feishu calls, no tokens read, no
  edits outside `b2_20261228/20449/` (except the requested final zip path under
  `b2_20261228/`). The lead is responsible for publishing/submitting.
- No Android APK/device verification, no Windows build, no human review (see ENVIRONMENT.md).
