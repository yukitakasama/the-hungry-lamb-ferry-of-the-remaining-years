# 协作规范（CONTRIBUTING）

本仓库是《饿殍：余生渡》NarraLeaf Studio 版本的公开工程配置与文档仓库。目标：`main` 上的文档与白名单工程配置始终自洽、可解析、边界清晰。开始工作前请读本文件、[`AGENTS.md`](AGENTS.md)、[`docs/NARRALEAF_PROJECT.md`](docs/NARRALEAF_PROJECT.md) 和 [`STATUS.md`](STATUS.md)。

## 1. 先确认发布边界

| 内容 | 是否进入 Git | 说明 |
|---|---|---|
| 根 `饿殍：余生渡.nlproj`、Studio 的 `.loreignore` | 是 | 项目清单与 Studio 版本控制配置 |
| `editor/` 白名单配置、角色引用、界面/蓝图与索引 | 是 | 按当前 `.gitignore` 实际允许的 JSON 为准 |
| 文档、`LICENSE`、`.gitignore`、`.gitattributes` | 是 | 项目自有内容，MIT |
| `assets/**`、`resources/characters/**` | **否** | 版权素材与角色烘焙资源，仅本地 |
| `editor/story/stories/**`、`editor/localization/**` | **否** | 完整剧情与翻译全文，仅本地 |
| `.nlstudio/**`、`.lore/**`、`dist/**`、`editor/cache/**` | **否** | 本机状态、内部版本库、构建产物与缓存 |

**硬规则**：不得用 `git add -f`、Git LFS、压缩包、Base64 内嵌或改扩展名提交被排除内容；不得提交本机绝对路径、用户名、主机名、会话锁、令牌、密钥、签名材料或 `.lore/config.toml`。公开仓库不是可运行的发行包，缺少私有内容导致 Studio 无法完整预览是预期状态。需要分享完整工程时使用受控私有渠道，而不是本仓库。

## 2. 编辑方式

- 在完整本地工作区安装可打开当前工程基线的 NarraLeaf Studio（引擎 `1.5.0` / 运行时 `2.0.5` 基线，见 [`STATUS.md`](STATUS.md)）。
- 剧情、界面、蓝图、角色、变量和工程设置通过 Studio 修改，由 Studio 写入并保持 ID、资源引用和 schema 同步。**不要**手改二进制 `.nlproj`，不要脚本批量改写 `uidoc.json`、`uigraphs.json`、`character.json` 或完整剧情文件。
- `.loreignore` 是 Studio 内置版本控制的规则，不是 Git 的规则。Git 只认 `.gitignore`；二者不要混用。
- 工程配置是 Studio 产出的数据；如果 PR 包含大规模生成式差异，应在说明中写明由哪个 Studio 操作/版本产生，以及如何在预览中验证。
- 公开克隆只能直接改文档和仓库级规则。要改工程内容，请在私有完整工作区完成，再只导出/挑选白名单中的变更。

## 3. 分支、提交与评审

1. 不直接在 `main` 开发。分支名用 `docs/<主题>`、`fix/<主题>`、`chore/<主题>`；主题短横线分词，短于等于 40 字符。
2. 一分支一主题，频繁小步提交。提交信息采用 Conventional Commits：`docs:`、`fix:`、`chore:`、`feat:`；迁移/破坏性仓库调整可用 `feat!:`。
3. 一个 PR 只做一件事；涉及根工程或界面蓝图时，说明影响的界面、角色、变量和剧情节点，附上实际做过的 Studio 预览/构建验证；没做的写“未验证”。
4. 默认通过 Pull Request 合并，至少 1 名非作者审阅。合并后由集成者在 `main` 重跑受影响检查。
5. 不强制推送已共享的 `main`；不改写公开历史来隐藏迁移。需要回滚用 revert 或新提交。
6. 私有素材/剧情不进入 PR，评审者不需要也不应索要版权素材来审阅配置；如变更脱离私有内容无法验证，应在 PR 中明确说明验证限制。

## 4. 提交前检查

在仓库根目录执行（静态检查不依赖私有内容）：

```bash
git diff --check
git status --short
git ls-files
```

- 确认只暂存白名单文件；任何 `assets/`、`resources/characters/`、`editor/story/stories/`、`editor/localization/`、`.nlstudio/`、`.lore/`、`dist/` 路径都不应出现在暂存区。
- 修改了 `editor/*.json` 时，按 [`docs/BUILD_AND_VERIFY.md`](docs/BUILD_AND_VERIFY.md) 第 3 节解析 JSON，并核对文档中的版本、数量与路径。
- 构建/产物相关陈述必须来自实际命令结果；APK 哈希用 `(cd dist && sha256sum -c SHA256SUMS)` 验证。不要把他人的旧记录写成当前验证通过。
- 提交信息、PR 和文档里不写本机绝对路径或个人联系方式。

## 5. 变更后必须同步的文档

- 引擎/运行时/项目版本变化：更新 `README.md`、`docs/NARRALEAF_PROJECT.md`、`STATUS.md` 和本节第 2 节中的基线。
- 白名单或忽略规则变化：同时更新 `README.md`、`CONTRIBUTING.md`、`AGENTS.md`、`docs/NARRALEAF_PROJECT.md`、`docs/BUILD_AND_VERIFY.md`，并验证没有把私有内容放进版本库。
- 新构建或验证：只记录实际执行的命令、结果和未验证项到 `STATUS.md`；失效产物标明历史快照。
