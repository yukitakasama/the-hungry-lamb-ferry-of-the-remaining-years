# AI agent 协作入口

开始前先读 [`CONTRIBUTING.md`](CONTRIBUTING.md)、[`docs/WRITING_STYLE_GUIDE.md`](docs/WRITING_STYLE_GUIDE.md)、[`docs/PR_GUIDELINES.md`](docs/PR_GUIDELINES.md)、[`docs/NARRALEAF_PROJECT.md`](docs/NARRALEAF_PROJECT.md) 和 [`STATUS.md`](STATUS.md)。若任务是用 NarraLeaf Studio 创作或修改视觉小说，还必须读 [`agent/README.md`](agent/README.md) 与 [`agent/narraleaf-skills/narraleaf-make-game/SKILL.md`](agent/narraleaf-skills/narraleaf-make-game/SKILL.md)，并按 Skill 的工作流和参考章节执行。评审/合并规则见 [`docs/REVIEW_GUIDELINES.md`](docs/REVIEW_GUIDELINES.md) 与 [`docs/MERGE_CRITERIA.md`](docs/MERGE_CRITERIA.md)。

## 仓库定位

- 这是《饿殍：余生渡》的 **NarraLeaf Studio** 工程配置与文档仓库，当前版本基于引擎 `1.5.0` / 游戏运行时 `2.0.5` / 项目 `1.0.0`，不使用 Godot、GDScript 或旧构建脚本。
- NarraLeaf Studio 官方引擎源码上游为 [`NarraLeaf/NarraLeaf-Studio`](https://github.com/NarraLeaf/NarraLeaf-Studio)，默认分支 `master`；它是独立引擎仓库，不是本游戏项目远端。升级引擎前先核对该仓库 Release 与当前工程 `engineVersion` / `runtimeVersion` 的兼容性，不把游戏素材、剧情或项目配置推送到引擎仓库。
- 公开仓库只跟踪白名单里的工程配置、CI、文档与上游 Agent 资源。`assets/`、`resources/characters/`、`editor/story/stories/`、`editor/localization/`、`.nlstudio/`、`.lore/`、`dist/` 都是本地私有/生成内容，已被 `.gitignore` 排除。
- 公开克隆缺少完整剧情、翻译、素材与角色资源，**不能独立预览/构建完整游戏**。完整创作、试玩与导出在项目所有者的完整私有工作区进行。Agent 在公开克隆中应限于文档、CI、模板与配置结构协作，不伪造缺失内容或提交占位素材来“让它能跑”。
- 路径只写仓库相对路径；不要在任何入库文件中写本机绝对路径、用户名、主机名、个人邮箱、真实令牌或会话标识。

## 编辑边界

1. **不要手改工程内容。** 剧情、界面、蓝图、角色、变量、设置与素材导入必须通过 NarraLeaf Studio 的 MCP/编辑接口完成；`.nlproj` 是二进制，JSON 中的 ID、蓝图归属和资源引用互相耦合。不要直接改 `.lore/` 或 `.nlstudio/`。
2. **不要绕过发布边界。** 禁用 `git add -f`、Git LFS、压缩包或编码规避把素材、完整剧情、翻译全文、构建物、`.lore/config.toml` 或会话日志加入暂存区。
3. **不要减少权限来图方便。** Studio 中只按任务需要打开写权限和导入目录；“允许完全访问”默认保持关闭。MCP 令牌只在本机配置，文档/示例/提交只写 `<TOKEN>`、`<PORT>` 等占位符；不要打印、回显或提交真实令牌，也不要把它写进补丁或测试夹具。
4. **上游资源只做整版本同步。** `agent/narraleaf-skills/` 内是官方原文，不在其中夹带项目说明或手改单个文件；项目接入说明写 `agent/README.md`。同步按 `agent/README.md` 第 6 节，重新生成 `agent/UPSTREAM.json` 并运行测试。
5. 不改变远端仓库可见性、不发布 Release、不写 GitHub 仓库描述或主题，除非用户当前请求明确授权这些操作；不改分支保护等仓库设置，除非任务明确要求并由维护者确认。

## 工作流程与验证

- 从最新 `main` 建主题分支，不直接把日常变更推到 `main`。PR 标题用 Conventional Commits，默认 squash 合并；作者不得批准自己的 PR，R2 需要 CODEOWNER，单人维护例外按合并标准记录。
- 写文档前读写作规范：简体中文、术语一致、只写有证据的事实、区分“本地存在/静态检查通过/运行通过/真机通过”。状态变化同步 `STATUS.md`；版本/数量变化同步 `config/repo-contract.json`、相关文档与测试。
- 提交前运行 `git status --short`、`git diff --cached --check`、`git ls-files` 与 `npm test`。CI 的必需检查是 `repository-checks`，它运行 `npm test`；不得删除、跳过检查或伪造输出换取绿灯。
- 修改写作/评审/合并/CI/忽略规则/许可/Agent 资源属于 R2，应单独、小范围、可审计；不要混进普通文档修正。
- 每次任务结束按实际结果更新 `STATUS.md` 的快照、已验证记录与限制（若状态改变），最终答复说明改了什么、怎样验证、哪些没有验证以及需要的下一步。
