#!/usr/bin/env python3
"""Independent verifier for order 20449, Harbor Dispatch (deployment triage).

What it does, per invocation:
  1. Copies the candidate workspace into a fresh temporary directory.
  2. Replaces the candidate's tests with verifier-owned Flutter tests and runs
     them with the real flutter_test engine. Three kinds of slice are graded:
       * deployment acceptance (staging build defines): boot, bundled board,
         schema 2 parsing, env profile, channel fallback, deep links
       * an env matrix run in four separate Flutter processes (no define,
         HARBOR_ENV=staging, HARBOR_ENV=live, HARBOR_ENV=qa)
       * frozen regression of the pre-incident console (schema 1 fixture,
         board/filter/detail/deployment sheet) built directly, no bootstrap
  3. Runs a real release web build with the documented staging defines and
     checks that the bundled board asset made it into the build output.
  4. Optionally (--web-smoke) opens that built web bundle in a headless
     Chromium/Edge and reads the painted Flutter semantics text back.
  5. Writes a JSON report (default verifier/reports/<label>.json) and exits 0
     only when every graded unit passed.

The verifier never imports candidate test code and never reads private
candidate fields. Its tests use the public contract promised in TASK.md.
"""
from __future__ import annotations

import argparse
import datetime as _dt
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
DEFAULT_FLUTTER_ROOT = r"D:\dev\flutter_windows_3.35.5-stable\flutter"
STAGING_DEFINES = {"HARBOR_ENV": "staging", "HARBOR_BUILD": "2026.12.28-rc3"}

DEPLOY_IDS = ["D%02d" % i for i in range(1, 12)]
DEPLOY_MAIN_IDS = ["D01", "D02", "D03", "D04", "D05", "D08", "D09", "D10", "D11"]
REGRESSION_IDS = ["R%02d" % i for i in range(1, 10)]
ENV_IDS = ["E01", "E02", "E03"]

SUITES = [
    {
        "name": "deploy",
        "file": "verifier_deploy_test.dart",
        "defines": STAGING_DEFINES,
        "ids": DEPLOY_MAIN_IDS,
    },
    {
        "name": "regression",
        "file": "verifier_regression_test.dart",
        "defines": STAGING_DEFINES,
        "ids": REGRESSION_IDS,
    },
    {
        # D06 and D07 live in their own Flutter processes: a route-generator
        # error during build can leave a broken widget tree behind and poison
        # later tests in the same process.
        "name": "route_known",
        "file": "verifier_route_known_test.dart",
        "defines": STAGING_DEFINES,
        "ids": ["D06"],
    },
    {
        "name": "route_unknown",
        "file": "verifier_route_unknown_test.dart",
        "defines": STAGING_DEFINES,
        "ids": ["D07"],
    },
    {
        "name": "env_practice",
        "file": "verifier_env_practice_test.dart",
        "defines": {},
        "ids": ["E01"],
    },
    {
        "name": "env_live",
        "file": "verifier_env_live_test.dart",
        "defines": {"HARBOR_ENV": "live", "HARBOR_BUILD": "live-smoke-7"},
        "ids": ["E02"],
    },
    {
        "name": "env_unknown",
        "file": "verifier_env_bogus_test.dart",
        "defines": {"HARBOR_ENV": "qa"},
        "ids": ["E03"],
    },
]

SUPPORT_FILES = [
    "verifier_support.dart",
    "verifier_deploy_test.dart",
    "verifier_regression_test.dart",
    "verifier_route_known_test.dart",
    "verifier_route_unknown_test.dart",
    "verifier_env_practice_test.dart",
    "verifier_env_live_test.dart",
    "verifier_env_bogus_test.dart",
]


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def make_env(flutter_root: str) -> dict:
    env = os.environ.copy()
    env["FLUTTER_SUPPRESS_ANALYTICS"] = "true"
    env["FLUTTER_ROOT"] = flutter_root
    env.setdefault(
        "PUB_CACHE", os.path.join(os.environ.get("LOCALAPPDATA", ""), "Pub", "Cache")
    )
    return env


def run(cmd, cwd, env, log: Path, timeout=900):
    started = time.time()
    log.parent.mkdir(parents=True, exist_ok=True)
    try:
        proc = subprocess.run(
            cmd,
            cwd=str(cwd),
            env=env,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=timeout,
        )
        raw = proc.stdout or b""
        rc = proc.returncode
    except subprocess.TimeoutExpired as exc:
        raw = (exc.stdout or b"") + b"\nTIMEOUT"
        rc = 124
    text = raw.decode("utf-8", "replace")
    log.write_text(text, encoding="utf-8")
    return rc, text, round(time.time() - started, 2)


def parse_machine(text: str):
    """Parse `flutter test --machine` JSON lines.

    Returns a list of {id, name, result, error}. `id` is the Dnn/Rnn/Enn token
    at the start of the test description, or None.
    """
    tests = {}
    results = []
    errors = {}
    done = None
    for line in text.splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            ev = json.loads(line)
        except Exception:
            continue
        t = ev.get("type")
        if t == "testStart":
            test = ev.get("test", {}) or {}
            tests[test.get("id")] = {
                "name": test.get("name", "") or "",
                "hidden": (test.get("name", "") or "").startswith("loading "),
                "skip": bool((test.get("metadata") or {}).get("skip")),
            }
        elif t == "testDone":
            tid = ev.get("testID")
            info = tests.get(tid, {})
            if info.get("hidden") and ev.get("hidden", False):
                continue
            result = ev.get("result")
            if ev.get("skipped") or info.get("skip"):
                result = "skipped"
            results.append(
                {
                    "tid": tid,
                    "name": info.get("name", ""),
                    "result": result,
                }
            )
        elif t == "error":
            tid = ev.get("testID")
            errors.setdefault(tid, []).append(str(ev.get("error", ""))[:2000])
        elif t == "done":
            done = ev.get("success")

    out = []
    for r in results:
        name = r["name"]
        m = re.match(r"^([DREW]\d\d)\b", name)
        ident = m.group(1) if m else None
        out.append(
            {
                "id": ident,
                "name": name,
                "result": r["result"],
                "error": "\n".join(errors.get(r["tid"], []))[:2000],
            }
        )
    return {"tests": out, "done": done}


def grade_suite(parsed, expected_ids):
    by_id = {}
    for t in parsed["tests"]:
        if t["id"]:
            by_id.setdefault(t["id"], []).append(t)
    checks = {}
    for ident in expected_ids:
        entries = by_id.get(ident, [])
        checks[ident] = len(entries) == 1 and entries[0]["result"] == "success"
    unexpected = [
        t["name"] for t in parsed["tests"] if not t["id"] or t["id"] not in expected_ids
    ]
    return checks, unexpected


_RUN_STARTED = None


def finish(report, report_path: Path) -> int:
    if _RUN_STARTED is not None:
        report["seconds_total"] = round(time.time() - _RUN_STARTED, 2)
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    c = report.get("counts", {})
    print(
        "[verifier] label=%s verdict=%s score=%s acceptance=%s/%s regression=%s/%s tests=%s/%s seconds=%s"
        % (
            report.get("label"),
            report.get("verdict"),
            report.get("score"),
            c.get("acceptance_units_passed", 0),
            c.get("acceptance_units_total", 0),
            c.get("regression_units_passed", 0),
            c.get("regression_units_total", 0),
            c.get("graded_tests_passed", 0),
            c.get("graded_tests_seen", 0),
            report.get("seconds_total"),
        )
    )
    for t in report.get("failed_tests", [])[:16]:
        msg = " ".join((t.get("error") or "").strip().splitlines())
        print("    FAIL [%s] %s: %s" % (t.get("suite"), t.get("name"), msg[:180]))
    for name, ok in (report.get("checks", {}).get("acceptance_units", {}) or {}).items():
        if not ok:
            print("    FAIL acceptance unit %s" % name)
    for name, ok in (report.get("checks", {}).get("regression_units", {}) or {}).items():
        if not ok:
            print("    FAIL regression unit %s" % name)
    if report.get("failure_reason"):
        print("    reason: %s" % report["failure_reason"])
    print("[verifier] report=%s" % report_path)
    return 0 if report.get("verdict") == "PASS" else 1


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--candidate", required=True, help="workspace to grade")
    ap.add_argument("--label", default="candidate")
    ap.add_argument("--report", default=None)
    ap.add_argument("--workdir", default=None, help="parent dir for the throw-away copy (default system temp)")
    ap.add_argument("--flutter-root", default=os.environ.get("FLUTTER_ROOT", DEFAULT_FLUTTER_ROOT))
    ap.add_argument("--keep", action="store_true", help="do not delete the throw-away workspace")
    ap.add_argument("--skip-analyze", action="store_true")
    ap.add_argument("--skip-build", action="store_true", help="diagnostic only: skip the web build gate")
    ap.add_argument("--web-smoke", action="store_true", help="also grade a headless-browser smoke of the built web bundle")
    args = ap.parse_args()

    candidate = Path(args.candidate).resolve()
    if not (candidate / "pubspec.yaml").is_file():
        print("FATAL: no pubspec.yaml under %s" % candidate, file=sys.stderr)
        return 2
    flutter_root = Path(args.flutter_root)
    dart = flutter_root / "bin" / "cache" / "dart-sdk" / "bin" / "dart.exe"
    flutter = flutter_root / "bin" / "flutter.bat"
    if not dart.is_file() or not flutter.is_file():
        print("FATAL: Flutter SDK not at %s" % flutter_root, file=sys.stderr)
        return 2
    is_windows = os.name == "nt"
    flutter_prefix = ["cmd.exe", "/d", "/c", str(flutter)] if is_windows else [str(flutter)]
    dart_prefix = [str(dart)]
    env = make_env(str(flutter_root))

    stamp = _dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    reports_dir = HERE / "reports"
    reports_dir.mkdir(exist_ok=True)
    report_path = Path(args.report).resolve() if args.report else reports_dir / ("%s.json" % args.label)
    logs_dir = reports_dir / "logs" / args.label
    if logs_dir.exists():
        shutil.rmtree(logs_dir)
    logs_dir.mkdir(parents=True)

    parent = Path(args.workdir).resolve() if args.workdir else Path(tempfile.gettempdir())
    parent.mkdir(parents=True, exist_ok=True)
    work = parent / ("verify_%s_%s" % (args.label, stamp))
    if work.exists():
        shutil.rmtree(work)
    started = time.time()
    global _RUN_STARTED
    _RUN_STARTED = started

    report = {
        "order": 20449,
        "label": args.label,
        "candidate": str(candidate),
        "candidate_pubspec_sha256": sha256(candidate / "pubspec.yaml"),
        "candidate_lib_dart_files": sorted(
            str(p.relative_to(candidate)).replace("\\", "/")
            for p in (candidate / "lib").rglob("*.dart")
        )
        if (candidate / "lib").exists()
        else [],
        "started_at": _dt.datetime.now().isoformat(timespec="seconds"),
        "tools": {"flutter_root": str(flutter_root)},
        "steps": {},
        "checks": {},
        "counts": {},
        "score": 0.0,
        "verdict": "FAIL",
        "green": False,
        "acceptance_units_total": 0,
        "regression_units_total": 0,
    }
    try:
        def ignore(dirpath, names):
            drop = {".dart_tool", "build", "ephemeral", ".idea", ".git", "__pycache__"}
            return [n for n in names if n in drop or n.endswith(".iml")]

        shutil.copytree(candidate, work, ignore=ignore)

        rc, text, secs = run(
            dart_prefix + ["pub", "get", "--offline"],
            work,
            env,
            logs_dir / "01_pub_get.log",
            timeout=600,
        )
        report["steps"]["pub_get_offline"] = {
            "exit": rc,
            "seconds": secs,
            "log": "logs/%s/01_pub_get.log" % args.label,
        }
        if rc != 0:
            report["failure_reason"] = "offline dependency resolution failed"
            return finish(report, report_path)

        if not args.skip_analyze:
            rc, text, secs = run(
                flutter_prefix + ["analyze", "--no-pub"],
                work,
                env,
                logs_dir / "02_analyze.log",
                timeout=600,
            )
            issues = [
                ln.strip()
                for ln in text.splitlines()
                if re.search(r"^\s*(error|warning|info)\s+-", ln)
            ]
            errs = [ln for ln in issues if re.match(r"^\s*error\s+-", ln)]
            warns = [ln for ln in issues if re.match(r"^\s*warning\s+-", ln)]
            infos = [ln for ln in issues if re.match(r"^\s*info\s+-", ln)]
            report["steps"]["analyze"] = {
                "exit": rc,
                "seconds": secs,
                "issues": issues[:80],
                "error_count": len(errs),
                "warning_count": len(warns),
                "info_count": len(infos),
                "log": "logs/%s/02_analyze.log" % args.label,
            }
            report["analyze_clean"] = rc == 0 and len(errs) == 0 and len(warns) == 0
        else:
            report["analyze_clean"] = None

        # Replace every candidate test with the verifier's own files.
        test_dir = work / "test"
        if test_dir.exists():
            shutil.rmtree(test_dir)
        test_dir.mkdir(parents=True)
        injected = {}
        for filename in SUPPORT_FILES:
            src = HERE / "tests" / filename
            shutil.copyfile(src, test_dir / filename)
            injected[filename] = sha256(src)
        report["graded_tests_sha256"] = injected

        all_tests = []
        suite_checks = {}
        unexpected = []
        step_no = 3
        for suite in SUITES:
            defines_args = []
            for k, v in suite["defines"].items():
                defines_args.append("--dart-define=%s=%s" % (k, v))
            log = logs_dir / ("%02d_%s.log" % (step_no, suite["name"]))
            cmd = (
                flutter_prefix
                + ["test", "--no-pub", "--machine", "--concurrency=1"]
                + defines_args
                + ["test/%s" % suite["file"]]
            )
            rc, text, secs = run(cmd, work, env, log, timeout=900)
            parsed = parse_machine(text)
            checks, unexpected_here = grade_suite(parsed, suite["ids"])
            suite_checks.update({("%s:%s" % (suite["name"], k)): v for k, v in checks.items()})
            unexpected.extend(unexpected_here)
            for t in parsed["tests"]:
                all_tests.append({"suite": suite["name"], **t})
            report["steps"]["suite_%s" % suite["name"]] = {
                "file": suite["file"],
                "defines": suite["defines"],
                "exit": rc,
                "seconds": secs,
                "count": len(parsed["tests"]),
                "passed": sum(1 for t in parsed["tests"] if t["result"] == "success"),
                "done": parsed["done"],
                "log": "logs/%s/%02d_%s.log" % (args.label, step_no, suite["name"]),
            }
            step_no += 1

        units = {}
        for suite in SUITES:
            for ident in suite["ids"]:
                units[ident] = bool(suite_checks.get("%s:%s" % (suite["name"], ident), False))

        # ---- real web build gate -------------------------------------------
        build_ids = []
        build_info = {}
        if not args.skip_build:
            build_log = logs_dir / ("%02d_build_web.log" % step_no)
            step_no += 1
            cmd = (
                flutter_prefix
                + [
                    "build",
                    "web",
                    "--release",
                    "--no-pub",
                    "--no-wasm-dry-run",
                    "--dart-define=HARBOR_ENV=staging",
                    "--dart-define=HARBOR_BUILD=2026.12.28-rc3",
                ]
            )
            rc, text, secs = run(cmd, work, env, build_log, timeout=1200)
            web = work / "build" / "web"
            manifest_path = web / "assets" / "AssetManifest.json"
            manifest_ok = False
            asset_on_disk = False
            asset_parses = False
            manifest_keys = []
            if manifest_path.is_file():
                try:
                    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
                    manifest_keys = sorted(manifest.keys())[:40]
                    manifest_ok = "assets/board/today.json" in manifest
                except Exception:
                    manifest_ok = False
            board_out = web / "assets" / "assets" / "board" / "today.json"
            asset_on_disk = board_out.is_file()
            if asset_on_disk:
                try:
                    decoded = json.loads(board_out.read_text(encoding="utf-8"))
                    asset_parses = isinstance(decoded, dict) and decoded.get("schema") == 2
                except Exception:
                    asset_parses = False
            w01 = rc == 0 and (web / "main.dart.js").is_file()
            w02 = bool(w01 and manifest_ok and asset_on_disk and asset_parses)
            build_ids = ["W01", "W02"]
            units["W01"] = bool(w01)
            units["W02"] = bool(w02)
            build_info = {
                "exit": rc,
                "seconds": secs,
                "main_dart_js": (web / "main.dart.js").is_file(),
                "asset_manifest_has_board": manifest_ok,
                "asset_on_disk": asset_on_disk,
                "asset_parses_schema2": asset_parses,
                "manifest_keys_sample": manifest_keys,
                "log": "logs/%s/%02d_build_web.log" % (args.label, step_no - 1),
            }
            report["steps"]["build_web"] = build_info

        # ---- optional real browser smoke ------------------------------------
        smoke_ids = []
        if args.web_smoke:
            smoke_ids = ["W03"]
            units["W03"] = False
            if build_ids and units.get("W01"):
                smoke_script = HERE / "web_smoke.mjs"
                smoke_dir = reports_dir / "web_smoke"
                smoke_dir.mkdir(exist_ok=True)
                shot = smoke_dir / ("%s.png" % args.label)
                smoke_json = smoke_dir / ("%s.json" % args.label)
                node = shutil.which("node")
                if node and smoke_script.is_file():
                    cmd2 = [
                        node,
                        str(smoke_script),
                        str(work / "build" / "web"),
                        str(shot),
                        "/",
                        "8000",
                        "--json-out",
                        str(smoke_json),
                    ]
                    rc2, text2, secs2 = run(
                        cmd2, work, env, logs_dir / "web_smoke.log", timeout=300
                    )
                    smoke = {}
                    if smoke_json.is_file():
                        try:
                            smoke = json.loads(smoke_json.read_text(encoding="utf-8"))
                        except Exception:
                            smoke = {}
                    sem = smoke.get("semanticsText", "") or ""
                    ok = bool(
                        rc2 == 0
                        and smoke.get("hadBoardText")
                        and "STAGING" in sem
                        and "HD-2201" in sem
                        and "HD-2206" in sem
                        and "Seats booked" in sem
                        and "could not start" not in sem.lower()
                    )
                    units["W03"] = ok
                    report["steps"]["web_smoke"] = {
                        "exit": rc2,
                        "seconds": secs2,
                        "screenshot": str(shot),
                        "json": str(smoke_json),
                        "had_board_text": bool(smoke.get("hadBoardText")),
                        "had_boot_failure_text": bool(smoke.get("hadBootFailureText")),
                        "semantics_excerpt": sem[:4000],
                        "log": "logs/%s/web_smoke.log" % args.label,
                    }
                else:
                    report["steps"]["web_smoke"] = {
                        "error": "node or web_smoke.mjs unavailable"
                    }
            else:
                report["steps"]["web_smoke"] = {"error": "web build gate failed; no bundle to smoke"}

        # ---- scoring ---------------------------------------------------------
        acc_ids = [
            i for i in (DEPLOY_IDS + ENV_IDS + build_ids + smoke_ids) if i in units
        ]
        reg_ids = [i for i in REGRESSION_IDS if i in units]
        acc_pass = sum(1 for i in acc_ids if units[i])
        reg_pass = sum(1 for i in reg_ids if units[i])
        acc_total = len(acc_ids)
        reg_total = len(reg_ids)
        all_ok = acc_pass == acc_total and reg_pass == reg_total and acc_total > 0

        report["checks"] = {
            "acceptance_units": {i: units[i] for i in acc_ids},
            "regression_units": {i: units[i] for i in reg_ids},
        }
        report["counts"] = {
            "graded_tests_seen": len(all_tests),
            "graded_tests_passed": sum(1 for t in all_tests if t["result"] == "success"),
            "acceptance_units_passed": acc_pass,
            "acceptance_units_total": acc_total,
            "regression_units_passed": reg_pass,
            "regression_units_total": reg_total,
        }
        report["graded_tests"] = [
            {"suite": t["suite"], "name": t["name"], "result": t["result"]}
            for t in all_tests
        ]
        report["unexpected_tests"] = unexpected
        report["failed_tests"] = [
            {
                "suite": t["suite"],
                "name": t["name"],
                "error": t.get("error", ""),
            }
            for t in all_tests
            if t["result"] != "success"
        ]
        report["acceptance_units_total"] = acc_total
        report["regression_units_total"] = reg_total
        report["build_gate_ran"] = not args.skip_build
        report["web_smoke_ran"] = bool(args.web_smoke)
        frac_acc = (acc_pass / float(acc_total)) if acc_total else 0.0
        frac_reg = (reg_pass / float(reg_total)) if reg_total else 0.0
        report["score"] = round(70.0 * frac_acc + 30.0 * frac_reg, 2)
        report["green"] = bool(all_ok)
        report["verdict"] = "PASS" if all_ok else "FAIL"
        return finish(report, report_path)
    except Exception as exc:  # make sure a crash still produces a report
        report["failure_reason"] = "verifier exception: %r" % (exc,)
        report["verdict"] = "FAIL"
        report["green"] = False
        return finish(report, report_path)
    finally:
        report["seconds_total"] = round(time.time() - started, 2)
        if args.keep:
            report["kept_workspace"] = str(work)
        else:
            shutil.rmtree(work, ignore_errors=True)
        # finish() is called before this finally; rewrite once so the report
        # on disk carries the final timing / kept_workspace fields too.
        try:
            report_path.parent.mkdir(parents=True, exist_ok=True)
            report_path.write_text(
                json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8"
            )
        except Exception:
            pass


if __name__ == "__main__":
    sys.exit(main())
