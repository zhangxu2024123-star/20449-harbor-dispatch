# 20449 · Harbor Dispatch — Flutter 部署排障（B5 · 中等）完整题包 v1

原创虚构 **Little Heron Harbor · Quay 9** 的 Flutter 调度台：看板 6 班船、单条任务详情、
Ahead 过滤、Deployment 面板；数据来自打包的 schema 2 JSON。部署背景是 quay-board 2 staging
Web 发布"能编出来、启动即停"：本地 widget 测试绿，真实 web 构建打开只看到 boot-failure 诊断。

| 路径 | 内容 |
|---|---|
| `TASK.md` | 给解题者的完整英文任务书 + 稳定公共契约 + Key/文案列表 + 评分概览 |
| `PROBLEM.md` | 中文题面总览、5 个层层遮蔽的真实部署故障、参考修复、验收单元与结果表 |
| `initial/` | 故障基线 Flutter 工程（`flutter test` 4/4 绿；真实 web build 成功但 boot 停在资产错误） |
| `solution/workspace/` | 完整参考解；`solution/reference.patch` 可 `git apply` 到 initial |
| `variants/alternative/workspace/` | 不同正确实现（schema 归一化解析、查表式 profile、显式异常分支等），真实重跑 100 分 |
| `variants/incomplete_no_channel_fallback/` | 缺 channel 降级 → FAIL 60.62 |
| `variants/incomplete_deep_link_unresolved/` | 缺深链按 id 解析 → FAIL 91.25 |
| `variants/bypass_hardcoded_staging/` | 绕过装配、硬编码 staging → FAIL 82.50（环境矩阵/通道抓出） |
| `verifier/` | `verify.py`、`tests/*.dart`、`web_smoke.mjs`、`REPORT.md`、`reports/*.json` + 原始 logs |
| `logs/` | initial/reference 的 pubget/analyze/test/build 原始日志 + 手工 web smoke JSON |
| `renders/reference/` | 8 张真实 flutter_tester 手机画幅渲染 PNG（看板/详情/部署面板/空/未找到/失败页） |
| `renders/web/` | 3 张真实 headless Edge 打开 `build/web` 的截图（参考看板、参考深链、基线失败页） |
| `ENVIRONMENT.md` `RIGHTS.md` `CHANGES.md` `HANDOFF.md` `PLAYTEST_RUBRIC.md` | 环境/授权与来源/变更与纠错轨迹/交接/人工评审 rubric |
| `SHA256SUMS.txt` | 交付包内全部文件的 SHA-256 清单 |

## 最终实测（真实 Flutter 3.35.5 / Dart 3.9.2；数据来自 `verifier/reports/`）

| 候选 | verdict | score | acceptance | regression | graded tests |
|---|---|---|---|---|---|
| **reference** `solution/workspace` | **PASS** | 100.00 | 17/17（含浏览器 W03） | 9/9 | 23/23 |
| **alternative** | **PASS** | 100.00 | 17/17 | 9/9 | 23/23 |
| **initial** | **FAIL** | 34.12 | 1/17（只有 W01 build 成功） | 9/9 | 9/23 |
| incomplete_no_channel_fallback | FAIL | 60.62 | 7/16 | 9/9 | 14/23 |
| incomplete_deep_link_unresolved | FAIL | 91.25 | 14/16 | 9/9 | 21/23 |
| bypass_hardcoded_staging | FAIL | 82.50 | 12/16 | 9/9 | 19/23 |

- `verify.py`：复制候选到临时目录 → 用 verifier 自带 tests 替换候选 tests → 离线 pub get →
  5 个真实 Flutter test 进程（`--machine` 解析）→ 真实 `flutter build web --release`（资产
  manifest 门禁）→ 可选 headless Edge 打开 build/web 读 Flutter semantics 文本（W03）。
- reference/alternative 的 W03 读回 `HARBOR DISPATCH`、`STAGING`、`HD-2201`、`HD-2206`、
  `Seats booked` 等真实绘制文本；initial 的 W03 只读到 `BOOT STOPPED` / `Unable to load asset`。
- 真实浏览器另测深链 `#/assignment/HD-2203` 成功（`logs/web_smoke_reference_deeplink.json`）。

## 快速复现

```powershell
python verifier\verify.py --candidate solution\workspace --label reference --web-smoke
python verifier\verify.py --candidate initial --label initial --web-smoke
python verifier\verify.py --candidate variants\alternative\workspace --label alternative --web-smoke
```

## 照实披露的局限

真实引擎为 flutter_tester + 真实 web build + headless Edge；**未**做 Android 真机/模拟器首启或
APK 构建（离线 Gradle 缓存缺 androidx AAR），**未**做 Windows 桌面 build（本机无 MSVC），无 iOS，
无外部模型或人工评审。只交付 android/web 两个平台目录；平台通道 native 端按设定属于独立的
手持壳，不在仓库内。详见 `ENVIRONMENT.md`、`PROBLEM.md` 末节。
