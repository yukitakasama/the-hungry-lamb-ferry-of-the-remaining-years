# 项目状态｜饿殍：余生渡

> 状态快照：2027-01-01
> 工程版本：1.0.0（NarraLeaf Studio，引擎 1.5.0 / 运行时 2.0.5）
> 口径：只把实际读取的工程数据、实际执行过的命令和真实存在的本地产物记为已验证；公开仓库不包含私有内容与构建产物，仓库 CI 也不等于游戏运行验收。

## 当前结论

- 项目已从旧 Godot 4.7.2 原型迁移为 **NarraLeaf Studio** 工程，公开仓库的 `main` 已更新为新引擎版本的工程配置与文档；旧 Godot 源码与工具链只保留在 Git 历史。
- NarraLeaf Studio 官方引擎源码上游为 [`NarraLeaf/NarraLeaf-Studio`](https://github.com/NarraLeaf/NarraLeaf-Studio)（默认分支 `master`，最新 Release `v2.0.5`，许可证 `MPL-2.0`），与本游戏项目仓库分开维护；升级引擎前需核对 Release 与工程版本兼容性。
- 当前内容为 1 个章节、1 个场景「序章·同舟」，界面覆盖标题、序章入场、对话与存读档等 14 个 surface；完整剧情、繁中翻译、素材和角色烘焙资源仍只在本地，公开仓库缺少它们，不能独立运行或重新构建。
- 仓库协作体系已补充：写作规范、PR 准备与风险分级、Review 规范、合并标准、PR 模板与 CODEOWNERS 已加入 `main` 的版本控制；默认分支合入门槛见 [`docs/MERGE_CRITERIA.md`](docs/MERGE_CRITERIA.md)。
- 仓库 CI 已配置：`.github/workflows/ci.yml` 在 PR、推送到 `main` 和手动触发时以 Node.js 22 运行 `npm test`，必需检查名为 `repository-checks`。检查覆盖工程契约、边界/隐私、Markdown、契约数字同步及上游 Skill/MCP 快照；不运行游戏或 Studio。
- NarraLeaf Studio 官方 Agent Skill 与 MCP 配置模板已按上游 `v2.0.5`（commit `3b2a3689d76b5dd7f0c38aae12dd382725bc6719`）固定版本纳入 `agent/narraleaf-skills/`：共 57 个文件、990,549 字节，保留上游 MIT 许可与所有客户端占位符模板，不含真实令牌或引擎运行时。接入说明见 [`agent/README.md`](agent/README.md)。
- GitHub `main` 的**分支保护已启用并回读核对**：必须通过 PR；要求 1 个批准、CODEOWNER 审查、新提交使旧批准失效、最近推送批准；必须通过来自 GitHub Actions（app id `15368`）的 `repository-checks` 且分支与 `main` 保持最新；必须解决对话、保持线性历史；禁止强制推送与删除分支。
- 分支保护设置 `enforce_admins=false`：当前仓库管理员/所有者（与唯一 CODEOWNER 为同一人）在技术上可绕过 PR、审查与检查；这是为了不把单人维护锁死。对非管理员协作者，平台会强制执行上述规则；维护者仍须按合并标准仅在记录的紧急/单人维护例外下绕过，不能把可绕过说成独立双人审查。
- 平台对每个受保护 PR 统一要求 1 个批准和 CODEOWNER 批准，比 R0 的“作者自检”更严格；作者不能批准自己的 PR，且当前只有一名 CODEOWNER，所以所有者提交的 PR 需要走管理员绕过并记录单人维护例外。风险分级对应的额外审查仍是人工治理要求，不由平台按标签自动区分。
- 本次启用分支保护并同步文档；继续只修改仓库规则、文档、测试与上游公开 Agent 资源，不改动本地游戏工程内容，不重新构建或重跑游戏流程。

## 状态总览

| 模块 | 状态 | 范围与依据 |
|---|---|---|
| NarraLeaf Studio 工程 | 已迁移，可解析 | 本地工程与生产包存在；9 个白名单工程 JSON 解析通过；`.nlproj` 原样保留 |
| 剧情数据 | 本地完整，公开仓库仅索引 | 1 章 / 1 场景；1,568 个块（670 action、599 control、299 nodeAction）；正文 `editor/story/stories/` 被忽略 |
| 界面与交互蓝图 | 配置已迁移 | `uidoc.json`：14 个界面、4 个组件、299 个元素；`uigraphs.json`：321 个蓝图对象；本次未逐项交互回归 |
| 角色、变量与设置 | 配置已迁移 | 5 名角色（2 名有立绘，共 16 个姿态）、4 个变量、3 条音频总线、1 个保存字段；头像资源本地私有 |
| 本地化 | 繁体中文机器翻译存在 | 注册语言 `zh` 与 `zh-Hant`；`zh-Hant.json` 的 343 个单元全部为 `machine`，未人工审校，全文不入库 |
| 素材库 | 本地完整，未公开分发 | 1,386 图像、4 字体、11 音频、1 视频；`assets/` 约 2.6 GB 被忽略 |
| Android 构建 | 本地 APK 存在，哈希校验通过 | 151,490,414 字节，`SHA256SUMS` 校验 OK；本次未重新构建或真机安装 |
| Web / Windows 构建 | 本地目录存在，未运行验证 | Web 约 222 MB、`win-unpacked` 约 505 MB 且主程序存在；本次未启动 |
| 仓库自动化检查 | 已配置并在本地通过 | Node 内置测试 3 个文件、26 项；GitHub Actions `repository-checks`；仅覆盖公开静态/完整性，不测试游戏行为 |
| 写作与审查规范 | 已写入仓库 | 写作规范、PR 规范、Review 规范、合并标准、PR 模板、CODEOWNERS |
| Agent Skill / MCP | 已收录，需本机配置 | 官方 57 文件快照，`agent/UPSTREAM.json` 记录每个文件大小与 SHA-256；MCP 由本机 Studio 提供，仓库只有模板与说明 |
| 分支保护 | 已启用并回读核对（管理员例外） | `main`：必需 PR + 1 批准 + CODEOWNER + 最新批准 + 会话解决 + 线性历史 + 禁止强推/删除；必需 `repository-checks` 且要求分支最新。`enforce_admins=false`，所有者可绕过，须按标准记录例外 |
| NarraLeaf Studio 引擎上游 | 已登记 | 官方仓库 `NarraLeaf/NarraLeaf-Studio`，默认分支 `master`，最新 Release `v2.0.5`，许可证 `MPL-2.0`；本轮未克隆或升级引擎 |
| 自动化游戏测试 / CI 游戏回归 | 未配置 | 没有 Studio 自动试玩、剧情可达性、存档兼容或目标平台构建测试 |

## 工程组成

| 项目 | 当前值 |
|---|---|
| 制作工具 | NarraLeaf Studio |
| 引擎版本 / 运行时版本 | 1.5.0 / 2.0.5 |
| 工程格式 / 版本 | 生产包 schema 2；项目版本 1.0.0 |
| 设计分辨率 | 1920×1080 |
| 语言 | `zh`（源）、`zh-Hant`（追加） |
| 章节 / 场景 | 1 / 1（序章·同舟） |
| 剧情块 / `nodeAction` | 1,568 / 299 |
| 界面 / 元素 / 组件 | 14 / 299 / 4 |
| 蓝图对象 | 321 |
| 角色 / 有立绘角色 / 姿态 | 5 / 2 / 16 |
| 变量 / 保存字段 | 4 / 1 |
| 素材登记总数 | 1,402（图像 1,386、字体 4、音频 11、视频 1） |
| 角色烘焙资源 | 16 个文件，约 3.1 MB |
| 本地产出 | Android APK、Web 目录、Windows 解包目录，均在 `dist/`，不入库 |

公共基线数值登记在 [`config/repo-contract.json`](config/repo-contract.json)，`npm test` 将工程 JSON、文档与它核对；完整私有工作区额外核对本地剧情、素材、翻译、生产包和 APK 哈希。

## 仓库治理与 Agent 资源

- **写作**：[`docs/WRITING_STYLE_GUIDE.md`](docs/WRITING_STYLE_GUIDE.md) 规定术语、格式、事实与验证表述、隐私/版权和同步矩阵。
- **PR 与风险**：[`docs/PR_GUIDELINES.md`](docs/PR_GUIDELINES.md) 与 [`.github/pull_request_template.md`](.github/pull_request_template.md) 规定 R0/R1/R2 分级、必填证据和分类型要求。
- **Review**：[`docs/REVIEW_GUIDELINES.md`](docs/REVIEW_GUIDELINES.md) 规定评审流程、评论等级、检查清单与审批含义。
- **合并**：[`docs/MERGE_CRITERIA.md`](docs/MERGE_CRITERIA.md) 规定 CI、批准矩阵、squash/rebase、单人维护例外、紧急回滚和分支保护目标；[`.github/CODEOWNERS`](.github/CODEOWNERS) 指定维护者。
- **CI**：[`.github/workflows/ci.yml`](.github/workflows/ci.yml) 使用 Node.js 22、`permissions: contents: read`，运行 `npm test`；无第三方 npm 依赖，不需要 `npm install`。
- **测试**：`tests/repo-integrity.test.mjs`（契约、工程结构、本地产物可选核验、边界、忽略、凭据/路径扫描）、`tests/docs.test.mjs`（Markdown 与文档同步）、`tests/agent-resources.test.mjs`（上游快照、许可、模板占位符）。
- **Agent 资源**：`agent/narraleaf-skills/` 为上游原文；`agent/README.md` 是本项目接入说明；`agent/UPSTREAM.json` 是 57 个文件的来源与哈希清单；`scripts/refresh-upstream-manifest.mjs` 只用于有意同步上游后重建清单。MCP 服务器由本机 NarraLeaf Studio 提供，不在仓库内、不随仓库启动。

## 验证记录

### NarraLeaf Studio 上游登记（2027-01-01）

- GitHub API 读取 `NarraLeaf/NarraLeaf-Studio`：默认分支 `master`，最新 Release `v2.0.5`（标签提交 `3b2a3689d76b5dd7f0c38aae12dd382725bc6719`），许可证 `MPL-2.0`。
- 公开基线（无私有内容）执行 `npm test`：Node.js `v26.14.0`，26 项中 22 通过、4 项因无私有内容按条件跳过、0 失败，退出码 `0`。GitHub Actions 使用 Node.js 22，远端结果以该 PR 最新提交的 `repository-checks` 为准。
- 本轮只登记引擎上游和核对元数据；未克隆引擎源码、未下载 Release、未升级 Studio，也未修改游戏工程内容或构建产物。

### 本轮规范、CI 与 Agent 资源补充（2027-01-01）

实际执行：

- `npm test`（完整本地工作区，Node.js）：26 个测试项，26 通过、0 失败，包含公开静态检查及仅完整工作区可做的私有剧情/素材/翻译/生产包/APK 哈希核对。CI 环境无私有内容时，对应项会显式跳过。
- 干净公开克隆（无私有内容）的 `npm test`：26 项中 22 通过、4 项按条件显式跳过、0 失败；说明公开 CI 可独立运行，私有的剧情/素材/翻译/生产包/APK 校验不被误报为通过。
- `npm run agent:manifest` 与快照 SHA-256：实际重建清单成功（57 个文件），随后 `npm test` 验证每个上游文件的字节数、SHA-256 与 `agent/UPSTREAM.json` 一致；MCP JSON/TOML/Shell 模板均保留占位符，测试全部通过。
- GitHub Actions：提交 `259c06f` 的首次 `Repository CI` 运行（run `53153199629`，<https://github.com/yukitakasama/the-hungry-lamb-ferry-of-the-remaining-years/actions/runs/53153199629>）在 `repository-checks` 任务成功，日志汇总 26 项、22 通过、4 跳过、0 失败。随后把 `actions/checkout`、`actions/setup-node` 升级到 `v7.0.1`/`v7.2.0` 以消除 Node 20 Action 弃用警告；新提交的远端结果以该次 Actions 页面为准。
- 分支保护：执行 `gh api` 对 `branches/main/protection` 的 PUT 后 GET 回读，HTTP 200，确认 `required_status_checks.strict=true`、检查 `repository-checks`（`app_id=15368`）、`required_approving_review_count=1`、`require_code_owner_reviews=true`、`dismiss_stale_reviews=true`、`require_last_push_approval=true`、`required_conversation_resolution=true`、`required_linear_history=true`、`allow_force_pushes=false`、`allow_deletions=false`、`enforce_admins=false`。启用本身是 GitHub 设置变更；实际合并流程按合并标准执行并记录。
- `git diff --check`、暂存文件清单与 `git ls-files`：本次只新增/更新规范、测试、CI、契约、上游公开 Skill/MCP 模板及说明；无私有素材/剧情/翻译/构建产物或真实令牌。
- 本地 APK 哈希与产物存在性：与迁移时一致，APK 校验 OK；本轮未重新构建、未启动成品、未做真机测试。
- 远端 CI 只验证公开内容；每次新提交的远端结果以对应提交在 GitHub Actions 中的 `repository-checks` 实际结果为准，不在提交前预写。

### 迁移时验证（2027-01-01）

| 检查 | 方法 | 结果 |
|---|---|---|
| 工程 JSON 语法 | Node `JSON.parse` 读取 9 个白名单 `editor/**/*.json` | 全部通过 |
| APK 哈希 | `(cd dist && sha256sum -c SHA256SUMS)` | `饿殍：余生渡-1.0.0-android.apk: OK` |
| 产物存在性 | 检查 Web 目录与 `dist/win-unpacked/饿殍：余生渡.exe` | 均存在；未启动 |
| 私有内容忽略 | `git check-ignore -v` 检查 `.nlstudio`、`.lore`、`dist`、`assets`、角色资源、完整剧情、翻译、缓存 | 全部命中 `.gitignore` |
| 暂存边界 | `git ls-files` 与暂存差异 | 无私有路径；迁移提交保留旧历史为父提交 |
| 远端落地 | `git ls-remote origin refs/heads/main` 对照本地 `HEAD` | 推送后一致；`main` 跟踪 `origin/main` |

## 限制与未验证

- 公开仓库不含完整剧情、翻译全文、素材与角色烘焙资源，克隆后不能直接打开成完整可玩/可构建工程；这是有意维持的版权边界。
- 本次没有在 Studio 中打开工程做预览、没有重新构建任何平台、没有在 Android 真机/模拟器安装 APK、没有启动 Web/Windows 产物，也没有逐路由通关或验证自动存档/全部界面交互。
- 仓库 CI 只检查公开仓库的静态结构、文档/契约、边界与上游资源；它不能验证游戏玩法、音画、存读档或构建产物可运行。26/26 的仓库测试通过不等于游戏运行通过。
- 分支保护虽已启用，但 `enforce_admins=false` 且当前所有者同时是唯一管理员和唯一 CODEOWNER：所有者的 PR 无法取得独立批准（也不能自批），只能以管理员权限绕过平台审查；平台不会记录绕过理由，因此单人维护例外、公示等待期与替代验证仍由维护者在 PR/本状态中人工记录。对协作者 PR，平台可强制批准、CODEOWNER 与必需检查；平台不能自动区分 R0/R1/R2，统一 1 个批准比 R0 自检更严格。
- 繁体中文是机器翻译初稿，尚未人工校审。
- 上游 Skill/MCP 快照固定在 `v2.0.5`；Studio 升级后应按 `agent/README.md` 同步并重新生成清单，不能假定旧快照覆盖新版本的接口或设置。
- 新引擎或项目内容后续变化时，应更新本快照并重新执行验证；历史结果不代表未来版本。
