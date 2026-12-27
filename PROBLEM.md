# 20449 · Harbor Dispatch — Flutter 部署排障（B5 · 中等 · $88）

## 一句话

虚构港口调度台 **Harbor Dispatch** 的 quay-board 2 staging 发布包在真实构建后"启动即停"：
本地 `flutter test` 全绿，`flutter build web --release --dart-define=HARBOR_ENV=staging ...`
也能编出来，但打开页面只看到 boot-failure 诊断页。根因贯穿整条部署装配链（资产 bundle →
发布 manifest → 板面导出 schema → 编译期环境 → 平台通道路由握手 → 冷启动深链路由）。
要求在不破坏旧控制台功能的前提下，把真实发布路径修通。

- 领域：Flutter 移动端 / Web 目标部署排障；**原创虚构业务** Little Heron Harbor · Quay 9。
- 初始 workspace：`initial/`（完整可运行的 Flutter 3.35.5 工程；`flutter test` 4/4 绿；真实 web build
  可成功，但运行时进 boot-failure 页）。
- 参考解：`solution/workspace/` + `solution/reference.patch`（7 个文件改动，可 `git apply` 到 initial）。
- 独立 verifier：`verifier/verify.py` + `verifier/tests/*.dart` + `verifier/web_smoke.mjs`。
- 任务书：`TASK.md`（英文，含稳定公共契约与 Key 列表）；本文件为中文总览。

## 业务与工程

Harbor Dispatch 是给港口值班员用的离线 Flutter 调度台：显示当天 6 班船的看板（船名、泊位、
离港时间、目的地、载客/座位、船长、状态、备注），可点开单条任务、按 Ahead 过滤、打开
Deployment 面板看当前 build 实际生效的环境/网关/构建号/板面 schema/时钟来源。

- 数据：`assets/board/today.json`，**schema 2** 导出（`harbor{}` + `board{assignments[]}`）。
- 发布 manifest：`assets/release/harbor_release.json` 指向 `boardAsset`。
- 环境：`--dart-define=HARBOR_ENV=practice|staging|live`（默认 practice）；
  `--dart-define=HARBOR_BUILD=...`（默认 local-dev）。
- 平台通道：`harbor_dispatch/handheld#shiftLabel`（只有独立部署的手持终端壳会应答；
  web/CI/桌面无 handler 属正常）。
- 深链：`/assignment/<id>`（Web 上 `#/assignment/HD-2203`）；Android manifest 已声明
  `harbordispatch://quay9` app link。
- 旧功能：schema 1 平铺板面仍能读取渲染；看板统计、Ahead 过滤、详情/返回、Deployment
  面板、空板提示、畸形文档抛 `FormatException`。

## 故意埋下的真实部署故障（initial）

1. **资产 bundle 未声明**：`pubspec.yaml` 的 `flutter.assets` 列了 release/licenses，却漏了
   `assets/board/`。debug 测试直接用内存 fixture 构造 `HarborDispatchApp`，不下 `rootBundle`，
   所以全绿；发布后 boot 读 `assets/board/today.json` 抛
   `Unable to load asset: "assets/board/today.json".` → BootFailureApp。
2. **板面导出 schema 漂移**：`DispatchBoard.fromJson` 只认旧的 schema 1 平铺结构，对 staging
   注册中心当前的 schema 2（`harbor`/`board` 嵌套）抛
   `Unsupported dispatch board schema 2.`。旧 fixture 仍是 schema 1，因此开发测试不暴露。
3. **编译期环境读错变量**：发布流水线传 `HARBOR_ENV`，代码却读 `HARBOR_MODE`，于是 staging
   永远落到 practice；且 `fromKey` 对未知值静默回退 practice，而不是让 boot 失败。
4. **平台通道没有降级**：boot 里直接 `await invokeMethod('shiftLabel')`，web/CI 无 handler 时
   `MissingPluginException` 直接把 boot 打断（连板面也到不了）。
5. **冷启动深链依赖 Navigator arguments**：`/assignment/<id>` 的 route 直接
   `settings.arguments! as Assignment`，看板点卡片（带 arguments）没问题，冷启动 URL 无
   arguments 就抛 `Null check operator used on a null value`；也没有不存在的 id 的友好页。

五处**互相遮蔽**：修好 1 才能看到 2，再看到 3/4/5。正常开发 widget 测试因只直接构造
`HarborDispatchApp(board: schema1Fixture, ...)` 而完全绕过整条部署装配链。

## 参考修复（solution）

- `pubspec.yaml`：补 `- assets/board/`。
- `lib/models/dispatch_board.dart`：`DispatchBoard.fromJson` 同时支持 schema 1 与 schema 2；
  未知 schema/缺字段/非法 status 一律 `FormatException`。
- `lib/deployment/deployment_profile.dart`：读 `HARBOR_ENV`；未知 key 抛
  `DeploymentConfigurationError("Unknown HARBOR_ENV ...")`。
- `lib/deployment/handheld_bridge.dart`：`readShiftClock()` 捕获
  `MissingPluginException`/`PlatformException`/空答/超时，降级 `ShiftClock.device`。
- `lib/deployment/harbor_routes.dart`：`/assignment/<id>` 按 id 从 `board` 解析；未知 id 渲染
  `AssignmentNotFoundScreen`；保 in-app 点击与返回。
- 另加两份开发者回归测试 `test/deployment_today_test.dart`、`test/render_screens_test.dart`。

## 验收入口与结果（真实运行，非模拟）

`verify.py` 把候选复制到临时目录 → 删除候选 tests 换成 verifier 自带 tests → 离线
`dart pub get --offline` → 真实 Flutter test engine（`--machine` 解析）→ 真实
`flutter build web --release` 资产门禁 → 可选 headless Edge CDP 打开 build/web 读语义树。

| 候选 | verdict | score | acceptance | regression | graded tests |
|---|---|---|---|---|---|
| `initial`（故障基线） | **FAIL** | 34.12 | 1/17 | 9/9 | 9/23 |
| `solution/workspace`（参考解） | **PASS** | 100.0 | 17/17 | 9/9 | 23/23 |
| `variants/alternative/workspace`（不同正确实现） | **PASS** | 100.0 | 17/17 | 9/9 | 23/23 |
| `variants/incomplete_no_channel_fallback` | **FAIL** | 60.62 | 7/16 | 9/9 | 14/23 |
| `variants/incomplete_deep_link_unresolved` | **FAIL** | 91.25 | 14/16 | 9/9 | 21/23 |
| `variants/bypass_hardcoded_staging`（绕过装配） | **FAIL** | 82.50 | 12/16 | 9/9 | 19/23 |

- 带 `--web-smoke` 的 reference / alternative / initial 报告额外有 W03（真实浏览器）：
  reference、alternative PASS；initial 的 W03 只在真实浏览器里读到 boot-failure 文案，FAIL。
- 报告原文：`verifier/reports/*.json`；逐 label 原始日志：`verifier/reports/logs/<label>/`；
  浏览器截图/语义摘录：`verifier/reports/web_smoke/`。
- initial 的 1/17 是 W01（web build 本身能成功）；W02（build 里含 board 资产）FAIL。
- 所有变体的 regression 均为 9/9：旧看板/过滤/详情/面板/空态/解析错误在故障基线与修复版都绿，
  说明 verifier 的 30 分回归没有"修新坏旧"。

### acceptance 单元（必须全过；70 分）

- **D01–D05**：staging 生产 boot 到看板；STAGING 徽标/横幅/港名；Deployment 面板显示
  staging gateway + build `2026.12.28-rc3` + schema v2 + clock device；6 条 staging 任务与
  汇总 `6 / 90 / 1`、日期/tide/notice；纯 schema 2 解析逐字段断言。
- **D06–D07**：冷启动 `/assignment/HD-2102` 无 arguments 能开详情并返回；未知 id 显示
  `Assignment not found` 并可返回。（各自独立 Flutter 进程，避免一个 route build 异常污染后续）
- **D08–D11**：通道返回非空串时显示该 label + `HANDHELD` + 面板 `handheld`；无 handler、
  空白回答、平台异常时都能 boot 到板面并显示 `Device clock` / `DEVICE FALLBACK` / `device`。
- **E01–E03**：单独进程编译：无 define → PRACTICE + practice gateway + build `local-dev`；
  `HARBOR_ENV=live` + `HARBOR_BUILD=live-smoke-7` → LIVE + live gateway + live-smoke-7；
  `HARBOR_ENV=qa` → BootFailureApp，诊断文案含 `HARBOR_ENV` 与 `qa`。
- **W01–W02**：真实 `flutter build web --release --no-pub --no-wasm-dry-run` 成功并产出
  `main.dart.js`；构建产物的 `AssetManifest.json` 含 `assets/board/today.json` 且落盘可解析。
- **W03**（`--web-smoke` 时计分）：headless Edge 打开 `build/web`，启用 Flutter semantics 后
  从 DOM 读回 `STAGING`、`HD-2201`、`HD-2206`、`Seats booked` 等真实绘制文本，且没有
  "could not start"。

### frozen regression 单元（30 分；initial 也全过）

**R01–R09**：schema 1 旧板解析（4 班/45 人/1 held/排序/Ahead/isAhead）；旧看板渲染全部 key
与文案；汇总 4/45/1；Ahead 隐藏 arrived 后 All 恢复；点卡进详情 AppBar 返回；详情
master/seats/status/note 及空备注文案；直接构造 app 打开 Deployment 面板；空板空态两种
过滤文案；未知 schema/缺字段/坏 list/坏 status 均 `FormatException`。

## 可复现命令

```powershell
# 候选自测
cd <candidate>
flutter test --no-pub

# 独立 verifier（默认 flutter root 在 ENVIRONMENT.md）
python verifier/verify.py --candidate solution/workspace --label reference --web-smoke
python verifier/verify.py --candidate initial --label initial --web-smoke
python verifier/verify.py --candidate variants/alternative/workspace --label alternative --web-smoke
python verifier/verify.py --candidate variants/incomplete_no_channel_fallback --label incomplete_no_channel_fallback
# ... incomplete_deep_link_unresolved / bypass_hardcoded_staging 同理

# 真实 web build + 浏览器烟测（不经 verify.py）
flutter build web --release --no-pub --no-wasm-dry-run `
  --dart-define=HARBOR_ENV=staging --dart-define=HARBOR_BUILD=2026.12.28-rc3
node verifier/web_smoke.mjs build/web shot.png / 8000 --json-out shot.json
```

## 局限（照实）

- 真实执行的是 **flutter_tester** 引擎（逻辑/Widget/渲染）+ **真实 `flutter build web`** +
  headless Edge 对构建产物的浏览器运行；**没有** Android 真机/模拟器首启、没有 APK 构建验证
  （离线 Gradle 缓存缺 androidx AAR，探针失败，见 ENVIRONMENT.md）。
- Windows 桌面 build 因本机缺 MSVC 工具链无法进行（`flutter build windows` 报
  "Unable to find suitable Visual Studio toolchain"）；故只发布 web 目标，不含 windows/ 平台目录。
- 没有人类评审或外部模型试做记录；验收来自独立 verifier 自动测试（同批 AI 产出，非人类审计）。
- 只有 1 个 reference、1 个 alternative、3 个不完整/规避变体的对比，不是形式化证明。
- Android 侧只有 Flutter 模板 + manifest label / app-link intent-filter（未编译验证）；平台通道
  的 native handler 不在本仓库内（故事设定为独立部署的手持壳）。

原始 build/render/smoke 证据见 `logs/`、`renders/`、`verifier/reports/`。
