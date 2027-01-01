# 协作规范（CONTRIBUTING）

本仓库是《饿殍：余生渡》NarraLeaf Studio 版本的公开工程配置与协作文档仓库。目标：`main` 上的文档、规范、白名单工程配置、Agent 资源与自动检查始终一致、可核对、边界清晰。开始工作前请读本文件、[`AGENTS.md`](AGENTS.md)、[`docs/NARRALEAF_PROJECT.md`](docs/NARRALEAF_PROJECT.md) 和 [`STATUS.md`](STATUS.md)。

## 1. 先确认发布边界

| 内容 | 是否进入 Git | 说明 |
|---|---|---|
| 根 `饿殍：余生渡.nlproj`、Studio 的 `.loreignore` | 是 | 项目清单与 Studio 版本控制配置 |
| `editor/` 白名单配置、角色引用、界面/蓝图与索引 | 是 | 按当前 `.gitignore` 实际允许的 JSON 为准 |
| 文档、规范、CI、`LICENSE`、`.gitignore`、`.gitattributes` | 是 | 项目自有内容，MIT |
| `assets/**`、`resources/characters/**` | **否** | 版权素材与角色烘焙资源，仅本地 |
| `editor/story/stories/**`、`editor/localization/**` | **否** | 完整剧情与翻译全文，仅本地 |
| `.nlstudio/**`、`.lore/**`、`dist/**`、`editor/cache/**` | **否** | 本机状态、内部版本库、构建产物与缓存 |
| `.mcp.json`、`opencode.json`、`.cursor/mcp.json`、`.gemini/settings.json`、`*.local.*`、`.env*` | **否** | 本机 Agent 配置，可能含访问令牌或本机路径 |

**硬规则**：不得用 `git add -f`、Git LFS、压缩包、Base64 内嵌或改扩展名提交被排除内容；不得提交本机绝对路径、用户名、主机名、会话锁、令牌、密钥、签名材料或 `.lore/config.toml`。公开仓库不是可运行的发行包，缺少私有内容导致 Studio 无法完整预览是预期状态。需要分享完整工程时使用受控私有渠道，而不是本仓库。

## 2. 我们的协作规范

| 主题 | 规范文档 | 什么时候读 |
|---|---|---|
| 写作、术语、事实与格式 | [`docs/WRITING_STYLE_GUIDE.md`](docs/WRITING_STYLE_GUIDE.md) | 写文档、PR 描述、评审意见、提交说明之前 |
| PR 准备、风险分级与分类型要求 | [`docs/PR_GUIDELINES.md`](docs/PR_GUIDELINES.md) | 开分支/PR、准备证据、收到审查后 |
| 评审职责、评论分级、检查清单 | [`docs/REVIEW_GUIDELINES.md`](docs/REVIEW_GUIDELINES.md) | 审查 PR 或回应评审时 |
| 批准、合并方式、例外与分支保护 | [`docs/MERGE_CRITERIA.md`](docs/MERGE_CRITERIA.md) | 合并前和设计仓库规则时 |
| 引擎 Skill / MCP 接入 | [`agent/README.md`](agent/README.md) | 用 AI Agent 共创或升级上游快照时 |
| 本机构建、产物与静态检查 | [`docs/BUILD_AND_VERIFY.md`](docs/BUILD_AND_VERIFY.md) | 改动工程数据、脚本或验证时 |

核心规则速览：

- 默认分支通过 PR 合并；分支用 `docs/<主题>`、`fix/<主题>`、`chore/<主题>`，一分支一主题。直接向 `main` 推送只用于仓库初始化、紧急回滚或平台故障恢复，不作为日常流程。
- PR 标题使用 Conventional Commits（`docs:`、`fix:`、`chore:`、`feat:`、`ci:`、`test:`）；默认 **Squash and merge**，PR 标题就是最终提交标题。
- 每个 PR 标注 R0/R1/R2 风险等级：R0 可由作者自检后合并；R1 需要 1 名非作者批准；R2（边界、许可、CI 门禁、合并规则、Agent 快照、Studio 工程数据）需要 CODEOWNER 批准。CODEOWNER 不能批准自己的 PR，单人维护例外见合并标准。
- 必须等最新提交上的 CI `repository-checks` 通过、阻塞讨论解决、分支与 `main` 同步后才能合并。不得删检查、跳过失败测试或伪造证据换取绿灯。
- 发现真实令牌或未授权内容时停止合并并先处理泄露/移除；不要在公开 PR 中复述令牌或上传版权内容。

## 3. 怎么改

### 3.1 公开克隆中可以直接做的

文档、写作规范、评审/合并规则、仓库检查脚本、CI 工作流、Agent 接入说明与上游公开模板的同步。先运行 `npm test`，再按 PR 规范准备可核对的证据。

### 3.2 NarraLeaf Studio 工程数据

- 在**完整本地工作区**安装可打开当前工程基线的 Studio（引擎 `1.5.0` / 运行时 `2.0.5` 基线，见 [`STATUS.md`](STATUS.md)）。
- 剧情、界面、蓝图、角色、变量和工程设置通过 Studio 修改，由 Studio 写入并保持 ID、资源引用与 schema 同步。**不要**手改二进制 `.nlproj`，不要脚本批量改写 `uidoc.json`、`uigraphs.json`、`character.json` 或完整剧情文件。
- 公开 PR 只带白名单中的必要差异，并在描述中说明受影响的界面/场景/变量、实际 Studio 预览或试玩证据与未验证项。不能公开的截图/素材/剧情不要上传；只在完整私有工作区验证并概括结果。
- 工程数据变化导致 `config/repo-contract.json` 的数字或版本变化时，同步契约、文档和测试；仅改文档而测试仍期待旧数不算通过。

### 3.3 AI Agent 共创

- 先读 [`agent/README.md`](agent/README.md) 启用 Studio 内置 MCP，再按 [`agent/narraleaf-skills/narraleaf-make-game/SKILL.md`](agent/narraleaf-skills/narraleaf-make-game/SKILL.md) 的顺序使用引擎工具。Skill、MCP 模板和接入说明均为公开资源，不含真实令牌。
- Agent 与人类协作者受同一套边界、写作与评审规范约束；生成内容同样需要证据与人工复核，不能自动批准自己的 PR。

## 4. 本地检查

需要 Node.js 22 或更高版本与 Git；仓库检查没有第三方 npm 依赖，不需要 `npm install`。

```bash
npm test
```

该命令检查：

- 仓库契约与 `editor/` 工程 JSON 的版本/数量一致性；完整工作区存在私有内容时额外核对剧情、素材、翻译、生产包与本地产物哈希，公开克隆自动跳过这些仅本机可做的检查并明确标明。
- 公开边界、受控文件白名单、忽略规则与常见凭据/个人绝对路径扫描。
- 项目 Markdown 的单 H1、LF/换行/尾随空格、相对链接有效性与契约版本/数字同步。
- 上游 Skill 和 MCP 模板的完整性、SHA-256、占位符与许可；不访问网络、不启动 Studio。

修改上游快照后才需要 `npm run agent:manifest` 重新生成 `agent/UPSTREAM.json`；普通文档/代码变更不应无故重写它。APK 哈希校验、Studio 手工预览与本机产物检查见 [`docs/BUILD_AND_VERIFY.md`](docs/BUILD_AND_VERIFY.md)。

## 5. 提交前与合并前

- 提交前：`git status --short`、`git diff --check`、`git ls-files`、`npm test`；确认暂存区只有本 PR 需要的文件，无私有内容、无本地 Agent 配置、无真实令牌。
- 开 PR 时按 [`.github/pull_request_template.md`](.github/pull_request_template.md) 写背景、摘要、风险、验证与未验证项、文档同步和边界确认；Draft 不能入合并队列。
- 评审按 [`docs/REVIEW_GUIDELINES.md`](docs/REVIEW_GUIDELINES.md) 给出 `[必须]`/`[建议]`/`[提问]`；批准仅针对最新实质版本。
- 合并按 [`docs/MERGE_CRITERIA.md`](docs/MERGE_CRITERIA.md)。合并后确认 `main` CI 实际通过；状态或门槛变化更新 [`STATUS.md`](STATUS.md)，只写实际执行过的验证。

## 6. 许可与安全

- 项目自有文档与工程配置以 MIT 提供（[`LICENSE`](LICENSE)）；NarraLeaf Studio 运行时为 MPL-2.0，上游 Skill/MCP 模板为 NarraLeaf 的 MIT 许可，游戏素材/剧情/翻译不在本项目 MIT 范围内。详见 [`THIRD_PARTY.md`](THIRD_PARTY.md)。
- MCP 令牌只存在你的本机配置。怀疑泄露时立即在 Studio 重新生成并通知项目所有者，不在 Issue/PR 中贴原值；提交历史里的令牌视为已泄露，删除当前文件不足以补救。
