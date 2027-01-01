# 构建、本地产物与验证

本文记录《饿殍：余生渡》NarraLeaf Studio 版本的构建产物现状和可以独立执行的检查。完整工程只在项目所有者的本机工作区；公开仓库不含剧情正文、翻译全文、素材或构建产物。

## 1. 如何构建

1. 准备完整本地工作区（包含本机私有剧情、翻译、素材与角色资源）。
2. 使用支持 `runtimeVersion 2.0.5` / `engineVersion 1.5.0` 工程基线的 NarraLeaf Studio 打开 `饿殍：余生渡.nlproj`，先在预览/试玩中确认工程可运行。
3. 通过 Studio 的构建/导出功能选择目标平台。目标平台所需工具链、签名材料和设备由构建者在本机准备，不属于本仓库，也不在本文中记录任何本机路径或凭据。
4. Studio 将暂存/记录写入 `.nlstudio/`，把成品发布到 `dist/`。两者都在 `.gitignore` 中，不提交。

仓库迁移以及后续规范/CI 补充都只整理版本、描述、文档与仓库检查，没有重新构建，也没有执行游戏流程回归。下面的产物是迁移前本地已存在的版本，不能据此推断每一种目标都经过真机验证。

## 2. 本机已有产物（2027-01-01 快照）

| 目标 | 相对路径 | 观测大小 | 本次核验 |
|---|---|---|---|
| Android | `dist/饿殍：余生渡-1.0.0-android.apk` | 151,490,414 字节 | `sha256sum -c dist/SHA256SUMS` 通过 |
| Web | `dist/饿殍：余生渡-1.0.0-web/` | 约 222 MB | 目录及 `index.html`、`pack.json`、运行时资源存在；未启动试玩 |
| Windows 解包目录 | `dist/win-unpacked/`，主程序 `饿殍：余生渡.exe` | 约 505 MB | 目录与主程序存在；未启动试玩 |

`dist/SHA256SUMS` 只有 Android APK 一条记录：

```text
126b2c734f688f67520a9ed4f64348defb599d421c1315c9b6fecb942bea1dc4  饿殍：余生渡-1.0.0-android.apk
```

`.nlstudio/build/last-run.json` 记录最近一次构建为 Android，产出上述 APK 与 `dist/SHA256SUMS`；该文件同时含本机绝对路径，只是本地构建日志，不入库。Web 与 Windows 输出同样不随仓库分发。

在这些输出内部：

- `pack.json` 记录 `project.version = 1.0.0`、`runtimeVersion = 2.0.5`、`engineVersion = 1.5.0`、`schemaVersion = 2`，入口是标题界面（surface），注册语言为 `zh` 与 `zh-Hant`。
- 构建自带 `THIRD-PARTY-NOTICES.txt`，列出 NarraLeaf Studio 游戏运行时 2.0.5（MPL-2.0）及随包第三方组件。若要分发构建，请随成品保留这些声明并遵守各组件许可；源码仓库的忽略规则不改变构建物内部的许可义务。

## 3. 仓库级验证命令

### 3.0 一键检查与 CI

需要 Node.js 22+ 与 Git；检查没有第三方 npm 依赖，不需要 `npm install`，不访问网络、不启动 Studio：

```bash
npm test
```

`npm test` 依次运行三组 Node 内置测试：

- `tests/repo-integrity.test.mjs`：契约版本/数量与 `editor/` 数据一致性、公开边界与受控文件白名单、忽略规则、常见凭据与个人绝对路径扫描、CI/CODEOWNERS/模板存在性。完整工作区存在私有内容时额外核对剧情、素材、翻译、生产包和 `dist/SHA256SUMS`；公开克隆中这些私有检查显式跳过，不计为通过。
- `tests/docs.test.mjs`：文档清单、LF 与尾随空格、单 H1、相对链接、README/STATUS/工程说明的版本与关键数字和契约同步、入口文档互链。
- `tests/agent-resources.test.mjs`：上游 Skill/MCP 快照完整性，逐文件大小与 SHA-256 匹配 `agent/UPSTREAM.json`，配置模板只含占位符，许可与说明齐全。

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) 在 `pull_request`、推送到 `main`、手动触发时运行 `npm test`（Node 22，`contents: read`），任务/必需状态检查名为 `repository-checks`。合并要求见 [`MERGE_CRITERIA.md`](MERGE_CRITERIA.md)。工作流定义存在不等于保护已启用；实际保护状态由维护者记录在 `STATUS.md`（2027-01-01 已回读确认启用）。

以下手工命令用于理解各项检查与补充核对，CI 已覆盖其中可自动化的部分。它们可在公开克隆中执行（在 Windows 上可用 Git Bash）：

### 3.1 工程 JSON 可解析

对入库的 9 个 `editor/*.json` 做语法解析，并核对关键版本/数量：

```bash
for f in \
  editor/audio-tracks.json editor/brand.json editor/save-schema.json editor/variables.json \
  editor/services/character.json editor/ui/uidoc.json editor/ui/uigraphs.json \
  editor/story/index.json editor/story/animations/index.json; do
  node -e "JSON.parse(require('fs').readFileSync(process.argv[1], 'utf8'))" "$f" || exit 1
done
```

`docs/NARRALEAF_PROJECT.md` 中的 14 个界面、299 个元素、321 个蓝图对象、5 个角色、1 章节/1 场景、1,568 个剧情块与 299 个 `nodeAction` 都来自这些文件（剧情统计来自本地私有的 `storydoc.json`，公开克隆无法重算该项）。

### 3.2 发布边界没有被绕过

```bash
git ls-files
git check-ignore -v assets/content/ resources/characters/ editor/localization/zh-Hant.json \
  editor/story/stories/ .nlstudio/ dist/ .lore/ node_modules/ \
  .mcp.json opencode.json .cursor/mcp.json .gemini/settings.json agent/example.local.json
```

应满足：

- `git ls-files` 只包含根工程文件、白名单内的 `editor/` JSON、`.gitignore`、`.gitattributes`、`.loreignore`、`LICENSE`、文档、协作规范、CI/测试、契约以及 `agent/` 下的上游 Skill/MCP 模板与说明（无真实令牌）。
- 不存在 `assets/**`、`resources/**`、`editor/localization/**`、`editor/story/stories/**`、`.nlstudio/**`、`.lore/**`、`dist/**` 的任何被跟踪路径。
- 项目根的本机 MCP 配置（`.mcp.json`、`opencode.json`、`.cursor/mcp.json`、`.gemini/settings.json` 等）与 `*.local.*` 被忽略；上游模板位于 `agent/narraleaf-skills/mcp-configs/`，只含占位符。
- `git status --porcelain` 为空；完整本地工作区的私有文件只表现为被忽略，不表现为待提交或已修改。

### 3.3 提交卫生

```bash
git diff --cached --check
git diff --cached --stat
```

确认无行尾空白错误、暂存内容与发布边界一致。

### 3.4 本地 APK 校验

在保有 `dist/` 的完整工作区中：

```bash
(cd dist && sha256sum -c SHA256SUMS)
```

预期只检查 APK 并输出 `饿殍：余生渡-1.0.0-android.apk: OK`。Web 与 Windows 产物没有登记在同一校验文件中，本次仅确认入口文件/主程序存在。

## 4. 没有验证的内容

- 仓库 CI 只做公开内容的静态/完整性、文档/契约、边界/敏感信息与上游快照校验；不包含游戏运行时自动化测试、类型检查器、Studio UI 自动试玩、构建流程或旧 Godot 回归。`npm test` 通过不等于游戏运行通过。
- 公开 CI 没有私有素材/剧情/翻译，因此涉及它们的检查在 CI 中跳过；本机完整工作区的 `npm test` 会额外验证这些数据与生产包、APK 哈希。
- 本次没有重新构建任何目标，没有启动 Web/Windows 成品，也没有在 Android 真机或模拟器安装 APK；因此不声称完整流程通过、所有分支可达或所有平台可运行。
- `zh-Hant` 翻译条目带 `machine` 状态，尚未经人工逐条审校；公开仓库也不包含翻译全文。
- 真实玩法验收应在本机完整 Studio 工程中按剧情、界面交互、音画、存档兼容性与目标平台分别执行，并另记结果。

## 5. 实际执行的检查结果

2027-01-01 迁移、规范与 CI 补充时实际执行的检查及结果记录在 [`../STATUS.md`](../STATUS.md) 的“验证记录”一节；若后续修改工程、文档或工作流，以届时重新运行的结果为准。
