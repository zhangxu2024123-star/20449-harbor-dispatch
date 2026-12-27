# 20449 · Rights, provenance and compliance

## Original work

Everything specific to this task was authored for order 20449 (2026-12-27) by the task author:

- **Harbor Dispatch**, the fictional Little Heron Harbor / Quay 9 launch-dispatch business, its
  vessels (Mistral, Petrel, Puffin, Tern), assignment ids `HD-2101..HD-2104` /
  `HD-2201..HD-2206`, masters, timestamps, notes, board schemas, API/invalid gateway URLs,
  profile copy and all UI code / widget keys / documentation / verifier tests.
- The verifier (`verify.py`, `tests/*.dart`, `web_smoke.mjs`) and all evidence reports, logs and
  renders. Screenshots are rendered from this project's own widgets (flutter_tester Skia render
  or a headless browser opening this project's own `build/web`).

No real production data, real harbour schedule, real customer/person data, access token, cookie,
secret, API key or private URL is present. Gateway hostnames use the reserved `.invalid` TLD and
are only display metadata; the app makes **no network calls** at build/run time (board data is
bundled; fonts are bundled; the web build is served from localhost during smoke tests).

## Third-party / pre-existing material

| material | source | licence | in package |
|---|---|---|---|
| Flutter project scaffolding (`android/`, `web/`, `.metadata`, gradle wrapper) | generated with local `flutter create` (Flutter 3.35.5) | Flutter is BSD-3-Clause; Gradle wrapper Apache-2.0 | yes |
| Roboto font faces (`roboto-regular/medium/bold/black.ttf`) | Flutter SDK `bin/cache/artifacts/material_fonts/` | Apache-2.0 | yes (`assets/fonts/`), licence text `assets/licenses/roboto_license.txt` |
| Material Icons glyph font | bundled by Flutter via `uses-material-design: true` | Apache-2.0 | licence text `assets/licenses/materialicons_license.txt` |
| `flutter_lints` 5.0.0 (dev dependency, not vendored) | pub.dev | BSD-3-Clause | referenced in pubspec.lock only |
| `flutter_test` / SDK packages | Flutter SDK | BSD-3-Clause | referenced, not vendored |

No other third-party artwork, copy, datasets, models, or paid assets were used. No GitHub,
ClawHunt or Feishu content was consulted or modified while producing this task (per instructions);
the previous agent's `_work/probe` material is all local `flutter create` output.

## Grant / intended use

This is commissioned, work-for-hire benchmark content produced for the order 20449 customer. It is
intended to be used for AI model training and evaluation, may be edited, adapted and redistributed
by the customer under the platform's terms, and contains no content that is not owned/authorised
by the author. Attribution for the Apache-2.0 fonts and the Flutter BSD-3-Clause scaffolding is
preserved by this file and the included licence texts.
