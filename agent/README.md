# 引擎 Skill 与 MCP 接入

本目录把 NarraLeaf Studio 官方的 Agent Skill（`narraleaf-make-game`）与各 MCP 客户端的连接配置模板随仓库分发，方便贡献者用 AI Agent 参与创作。这里只包含**上游公开的说明与配置模板**，不包含 NarraLeaf Studio 程序、MCP 服务器二进制、游戏素材或任何访问令牌。

## 1. 目录内容

| 路径 | 作用 | 是否上游原文 |
|---|---|---|
| `agent/narraleaf-skills/narraleaf-make-game/SKILL.md` | 制作/补全视觉小说的主 Skill；按步骤读取 `references/`，含故事格式、界面、蓝图、本地化、配音、验证与交付 | 是，逐字节保留 |
| `agent/narraleaf-skills/narraleaf-make-game/references/` | Skill 参考章节与完整目录（蓝图节点、控件、故事命令、快捷键、帮助主题） | 是 |
| `agent/narraleaf-skills/narraleaf-make-game/assets/brief-template.md` | 开工前确认需求的简要模板 | 是 |
| `agent/narraleaf-skills/mcp-configs/` | Claude Code、Claude Desktop、Codex CLI、opencode、Cursor、Gemini CLI 的 MCP 示例，全部使用占位符 | 是 |
| `agent/narraleaf-skills/README.zh-CN.md`、`README.md`、`AGENTS.md`、`LICENSE` | 上游使用说明与 MIT 许可 | 是 |
| `agent/UPSTREAM.json` | 上游仓库、标签、commit、来源目录、许可证及每个文件的字节数/SHA-256 | 本仓库生成 |
| `agent/README.md` | 本仓库自己的接入与同步指南 | 本仓库维护 |

上游快照固定在 **NarraLeaf Studio `v2.0.5`**（commit `3b2a3689d76b5dd7f0c38aae12dd382725bc6719`，来源目录 `resources/agent/skills/`），与当前工程记录的运行时 `2.0.5` / 引擎 `1.5.0` 基线相对应。快照与上游的完整差异校验由 `tests/agent-resources.test.mjs` 执行。

## 2. 先启用本机 Studio 的 Agent 接入

MCP 服务器内置在 NarraLeaf Studio 中，不需要从本仓库安装额外服务。每个贡献者在自己机器上：

1. 安装支持当前基线的 NarraLeaf Studio，并打开要协作的工程。
2. 在 **设置 ▸ Agent 接入** 打开 **允许 Agent 连接**；需要 Agent 修改工程时再打开 **允许 Agent 修改项目**。只读协作不必开启写权限。
3. 需要导入项目外素材时，只把实际素材目录加入 **允许 Agent 导入的文件夹**。**允许 Agent 完全访问** 会扩大文件访问范围，除非确有需要应当保持关闭。
4. 在 **Agent 应用** 选择所用客户端，从 Studio 复制生成的连接配置（或从菜单栏 **Agent ▸ 复制连接配置**）。令牌、端口和可执行路径在不同机器上不同，本仓库的模板不能直接作为真实配置。

默认监听地址是回环地址 `http://127.0.0.1:<PORT>/mcp`，常见端口 `47219`，但**必须使用 Studio 当前显示/复制的端口与令牌**。服务器只监听本机并拒绝无令牌请求。把令牌当作密码：不要提交到 Git、粘贴到 Issue/PR、放进截图或发到群聊；泄露后在 Studio 重新生成。详细界面说明见 [`narraleaf-skills/README.zh-CN.md`](narraleaf-skills/README.zh-CN.md)。

## 3. 配置 MCP 客户端

先复制对应的上游模板到**本机配置位置**，或复制成带 `.local.` 的本地文件，再把占位符替换为 Studio 给出的实际值。下表的用户名目录是操作系统用户目录，不是项目文件；不要把填好的文件放进仓库。

| 客户端 | 上游模板 | 使用位置与说明 |
|---|---|---|
| Claude Code | `mcp-configs/claude-code.mcp.json`、`claude-code.sh` | 按上游 README 用 `claude mcp add` 加入用户或项目范围，或把 JSON 写入本机使用的 `.mcp.json`。项目根 `.mcp.json` 已被 `.gitignore` 忽略。 |
| Claude Desktop | `mcp-configs/claude-desktop.json` | 把 `<STUDIO_EXECUTABLE>` 换成 Studio 程序路径，合并到 `claude_desktop_config.json`，让 Studio 以 `--mcp-stdio` 桥接；此模板不需要令牌。 |
| Claude Desktop（远程桥接） | `mcp-configs/claude-desktop-mcp-remote.json` | 需要 Node.js/`npx` 与第三方 `mcp-remote`；填入 `<PORT>`、`<TOKEN>`。仅在 stdio 桥不可用时选用。 |
| Codex CLI | `mcp-configs/codex.toml` | 追加到 `~/.codex/config.toml`；也可按模板注释改用环境变量 `NARRALEAF_TOKEN`，避免令牌落盘。 |
| opencode | `mcp-configs/opencode.json` | 合并到项目根 `opencode.json` 或用户配置；项目根 `opencode.json` 已被忽略。 |
| Cursor | `mcp-configs/cursor.mcp.json` | 复制到项目 `.cursor/mcp.json` 或用户 `~/.cursor/mcp.json`；项目路径已被忽略，然后在 Cursor MCP 设置中启用。 |
| Gemini CLI | `mcp-configs/gemini-settings.json` | 合并到 `~/.gemini/settings.json` 或项目 `.gemini/settings.json`；项目路径已被忽略。 |
| 其他 Streamable HTTP 客户端 | 无单独模板 | 传输使用 Streamable HTTP；URL `http://127.0.0.1:<PORT>/mcp`，请求头 `Authorization: Bearer <TOKEN>`。客户端若只支持启动本地程序，使用 `<STUDIO_EXECUTABLE> --mcp-stdio`（Studio 未运行时由连接唤起）或 `mcp-remote` 桥接。 |

模板只决定**如何连接本机 Studio**。客户端是否支持某个字段、其配置文件位置与是否需要重启，以该客户端当前版本为准；上游说明也列出了各客户端的检查命令。若某客户端未提供官方模板，不要凭猜测提交新配置，先在 Issue 讨论并用实际客户端验证。

安全边界：

- `.gitignore` 忽略项目根的 `.mcp.json`、`opencode.json`、`.cursor/mcp.json`、`.gemini/settings.json`、`.env*`、`*.local.json`、`*.local.toml`、`*.local.sh` 与常见密钥文件；这仍是防误提交，不替代提交前检查。
- 不把真实令牌写入任何跟踪文件；文档/PR/测试只使用 `<TOKEN>`、`<PORT>` 等占位符。若怀疑泄露，立即让项目所有者轮换并暂停相关提交，不要试图只删文件了事。
- 不把 Studio 程序复制进仓库来“附带 MCP”；需要引擎运行时从 NarraLeaf Studio 官方渠道获取并遵守其 MPL-2.0 许可（见 [`../THIRD_PARTY.md`](../THIRD_PARTY.md)）。

## 4. 使用 Skill

- 在本仓库工作的 Agent 读取根 [`AGENTS.md`](../AGENTS.md) 后，如需在 Studio 中创作或修改视觉小说内容，应阅读 [`narraleaf-skills/narraleaf-make-game/SKILL.md`](narraleaf-skills/narraleaf-make-game/SKILL.md)，并按其中顺序读取对应 `references/`。不要跳过工作流直接批量改工程文件。
- 需要客户端自动发现 Skill 时，把整个 `narraleaf-make-game/` 文件夹（不是只有 `SKILL.md`）复制到该客户端读取的位置。例如 Claude Code 项目级目录 `.claude/skills/narraleaf-make-game/`，Codex/opencode/Cursor/Gemini CLI 常用的用户级目录 `~/.agents/skills/narraleaf-make-game/`；具体位置以上游 README 的“安装 Skill”表为准。也可以使用 Studio 的 **安装 Agent Skill** 或上游提供的安装方式。
- 仓库内快照是固定版本，方便审阅与复现；Studio 自带的安装副本会跟随当前 Studio 版本。如果二者的功能描述不一致，以运行中的 Studio 与原版 MCP 指南为准：MCP 提供 `make_game` 提示词、`agent_guide` 工具与 `narraleaf://guide/<chapter>` 资源，即使没有安装本地 Skill 也能获取对应指南。
- 不要把真实 token 或本机用户路径写进 Skill 或其引用；上游快照目录只做整版本同步，项目自己的接入说明写在本文件。

## 5. 在本仓库共创时的边界

- **公开克隆不完整。** 它缺少完整剧情、翻译全文、素材与角色烘焙资源；详细原因见 [`../docs/NARRALEAF_PROJECT.md`](../docs/NARRALEAF_PROJECT.md)。Agent 可以在公开克隆中协助文档、CI、模板审查与配置结构核对，但不能在这里预览/导出完整游戏。
- **完整创作在完整私有工作区进行。** 需要 Studio MCP 写剧情、导入美术、跑试玩/构建或验收时，使用项目所有者保留完整内容的本地工程；权限按最小需要打开。公开 PR 只在 Studio 验证后携带白名单内的必要差异。
- **Agent 不绕过仓库规则。** `AGENTS.md`、[写作规范](../docs/WRITING_STYLE_GUIDE.md)、[PR 规范](../docs/PR_GUIDELINES.md)、[评审规范](../docs/REVIEW_GUIDELINES.md) 与 [合并标准](../docs/MERGE_CRITERIA.md) 同样约束自动生成的文档、提交和 PR。不得让 Agent 提交素材/剧情/令牌、手改缓存、跳过检查或伪造验证。

## 6. 校验与同步上游快照

仓库检查（无需 Studio、私有素材或网络）：

```bash
npm test
```

测试会验证：上游文件集合与 `UPSTREAM.json` 的字节数/SHA-256 一致；全部 MCP JSON 模板可解析且仍使用占位符；Skill、README、许可与各客户端模板齐全；仓库未跟踪本地令牌配置。CI 在每次 PR 与 `main` 推送时运行同一命令。

同步上游时，单独开一个 R2 PR（见 [PR 规范第 6.4 节](../docs/PR_GUIDELINES.md)）：

1. 选择与工程基线匹配、已发布的 NarraLeaf Studio 标签，记录仓库、标签、commit 与来源目录；不要从未知 fork 或本机修改副本复制。
2. 用该标签的 `resources/agent/skills/` 整体替换 `agent/narraleaf-skills/`，保留上游 LICENSE，不夹带项目说明或手工编辑。
3. 若上游新增/删除了文件，同步更新本文件与测试中的预期；更新 `config/repo-contract.json` 的 `upstreamRef`/`upstreamCommit`（以及工程基线确有变化时的版本字段）与相关文档。
4. 运行 `npm run agent:manifest` 重新生成文件哈希与来源信息（会读取 `config/repo-contract.json` 的上游字段），再运行 `npm test`。
5. 在 PR 描述列出上游版本、文件数量变化、模板/许可变化和实际测试结果；由 CODEOWNER 按受控变更审查。

上游 Skill 与模板的许可证是 MIT（Copyright (c) 2026 NarraLeaf），原文保存在 `agent/narraleaf-skills/LICENSE`；不能删除该文件或用本仓库的 MIT 声明替代它。
