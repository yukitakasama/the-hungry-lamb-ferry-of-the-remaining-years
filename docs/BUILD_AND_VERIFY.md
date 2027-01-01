# 构建、本地产物与验证

本文记录《饿殍：余生渡》NarraLeaf Studio 版本的构建产物现状和可以独立执行的检查。完整工程只在项目所有者的本机工作区；公开仓库不含剧情正文、翻译全文、素材或构建产物。

## 1. 如何构建

1. 准备完整本地工作区（包含本机私有剧情、翻译、素材与角色资源）。
2. 使用支持 `runtimeVersion 2.0.5` / `engineVersion 1.5.0` 工程基线的 NarraLeaf Studio 打开 `饿殍：余生渡.nlproj`，先在预览/试玩中确认工程可运行。
3. 通过 Studio 的构建/导出功能选择目标平台。目标平台所需工具链、签名材料和设备由构建者在本机准备，不属于本仓库，也不在本文中记录任何本机路径或凭据。
4. Studio 将暂存/记录写入 `.nlstudio/`，把成品发布到 `dist/`。两者都在 `.gitignore` 中，不提交。

本次仓库迁移只整理版本、描述与文档，没有重新构建，也没有执行游戏流程回归。下面的产物是迁移前本地已存在的版本，不能据此推断每一种目标都经过真机验证。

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

以下检查不依赖本地私有内容，可在公开克隆中执行（需要 Git、Node.js 和常见 shell 工具；在 Windows 上也可用 Git Bash）：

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
  editor/story/stories/ .nlstudio/ dist/ .lore/ node_modules/
```

应满足：

- `git ls-files` 只包含根工程文件、白名单内的 `editor/` JSON、`.gitignore`、`.gitattributes`、`.loreignore`、`LICENSE` 与文档。
- 不存在 `assets/**`、`resources/**`、`editor/localization/**`、`editor/story/stories/**`、`.nlstudio/**`、`.lore/**`、`dist/**` 的任何被跟踪路径。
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

- 没有在本仓库内配置或运行游戏自动化测试、CI、类型检查器或旧 Godot 回归。
- 本次没有重新构建任何目标，没有启动 Web/Windows 成品，也没有在 Android 真机或模拟器安装 APK；因此不声称完整流程通过、所有分支可达或所有平台可运行。
- `zh-Hant` 翻译条目带 `machine` 状态，尚未经人工逐条审校；公开仓库也不包含翻译全文。
- 真实玩法验收应在本机完整 Studio 工程中按剧情、界面交互、音画、存档兼容性与目标平台分别执行，并另记结果。

## 5. 迁移时可复现的检查结果

2027-01-01 迁移时实际执行的检查及结果记录在 [`../STATUS.md`](../STATUS.md) 的“验证记录”一节；若后续修改工程或文档，以届时重新运行的结果为准。
