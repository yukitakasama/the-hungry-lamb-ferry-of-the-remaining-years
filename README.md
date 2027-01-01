# 饿殍：余生渡

**The Hungry Lamb: Ferry of the Remaining Years**

《饿殍：余生渡》是以《饿殍：明末千里行》为原作创作的同人二创视觉小说，当前内容为序章「同舟」。项目已从旧 Godot 4.7.2 原型迁移到 **NarraLeaf Studio**，本仓库同步为新引擎版本的工程配置与协作文档。

> 本项目是非官方同人作品，与原作开发方、发行方无关。原作名称、角色、剧情、美术、音乐、字体等权利归各自权利人所有；详见 [`THIRD_PARTY.md`](THIRD_PARTY.md)。

## 引擎基线

以下版本取自本地 NarraLeaf Studio 生成的生产包记录：

| 项目 | 当前值 |
|---|---|
| 制作工具 | NarraLeaf Studio |
| 引擎核心版本（`engineVersion`） | 1.5.0 |
| 游戏运行时版本（`runtimeVersion`） | 2.0.5 |
| 项目包格式（`schemaVersion`） | 2 |
| 工程版本 / 应用标识 | 1.0.0 / `the-hungry-lamb-ferry-of-the-remaining-years` |
| 设计分辨率 | 1920×1080 |
| 源语言 / 追加语言 | 简体中文（`zh`） / 繁体中文（`zh-Hant`） |

旧版 Godot 工程、GDScript 工具链、GDMaim 混淆插件和自编译 APK 流程已从 `main` 的最新版本移除，只保留在 Git 历史中。当前版本不再需要 Godot、Python 工具链或旧构建脚本。

## 内容与能力

当前工程在 NarraLeaf Studio 中定义了：

- **章节与剧情**：1 个章节、1 个场景「序章·同舟」，剧情文档含 1,568 个块，其中 299 个为剧情动作节点（`nodeAction`）。
- **界面**：14 个界面，覆盖标题、序章入场、对话、选择、记录、保存、加载、设置、驻足回想、剧情导图、思绪整理、确认、通知与退出确认；界面文档含 299 个元素。
- **角色**：5 名角色，分为「主角」「配角」两组。满穗有 7 个立绘姿态，良有 9 个；店小二、船夫、车夫为无立绘配角。
- **变量与存档字段**：4 个变量（跨存档的 `prologue_read`、`地点`、`语音断句` 与存档内的 `prologue_line`）；保存结构另含持久化字段 `地点`。
- **音频与品牌**：音乐、音效、语音三条总线；独立的品牌色板与字体配置。
- **本地资源规模**：素材库登记 1,386 个图像、4 个字体、11 个音频和 1 个视频，共 1,402 项；角色目录含 16 个烘焙头像/立绘文件。这些文件只保存在本地，不入库。

以上是工程数据的快照与结构统计，不等同于逐项运行验收。当前状态、已验证事项和限制见 [`STATUS.md`](STATUS.md)。

## 公开仓库边界

本仓库是**公开的工程配置与文档仓库，不是可独立运行的发行包**。沿用旧仓库的版权边界：

| 内容 | 是否入库 | 说明 |
|---|---|---|
| 根工程文件 `饿殍：余生渡.nlproj`（NarraLeaf 二进制项目清单） | 是 | 用于识别工程与项目设置；不要手工改写 |
| `editor/` 中的工程配置、角色引用、界面布局与蓝图、索引 | 是（白名单） | 不含完整剧情正文与翻译全文 |
| `README.md`、`docs/`、`STATUS.md`、`CONTRIBUTING.md`、`AGENTS.md`、`THIRD_PARTY.md` | 是 | 迁移后的文档 |
| `assets/` 素材库、`resources/characters/` 烘焙角色资源 | 否 | 版权素材与运行资源，仅本地保存 |
| `editor/story/stories/`、`editor/localization/` | 否 | 完整剧情正文与繁中翻译全文不公开分发 |
| `.nlstudio/`、`dist/`、`editor/cache/` | 否 | Studio 构建/会话缓存、发行产物与本机路径 |
| `.lore/` | 否 | Studio 内置本地版本库，含本机身份信息 |

因此直接克隆公开仓库会缺少完整剧情、翻译和素材，不能作为完整运行或构建输入；请在本机完整工程中打开、编辑和构建。不要用 `git add -f`、提交压缩包或 Git LFS 绕过这条边界。具体规则见 [`docs/NARRALEAF_PROJECT.md`](docs/NARRALEAF_PROJECT.md)。

## 本地打开与构建

1. 安装支持上述版本基线的 NarraLeaf Studio。
2. 在**保留完整本地内容**的工作区中，用 Studio 打开 [`饿殍：余生渡.nlproj`](<饿殍：余生渡.nlproj>)，不要双击进入二进制文件或手工编辑。
3. 剧情、界面、角色、变量与设置应在 Studio 中修改；素材通过 Studio 导入。公开仓库里的 JSON 是 Studio 维护的工程数据，不是另一套需要手工同步的源码。
4. 在 Studio 中选择目标平台构建。本机已有的 Android、Web、Windows 输出在下节；它们不随仓库分发，重新构建和真机验收由项目所有者在本机环境完成。

本地已有产物（截至 2027-01-01，均被忽略）：

| 产物 | 位置 | 观测大小 |
|---|---|---|
| Android APK | `dist/饿殍：余生渡-1.0.0-android.apk` | 151,490,414 字节 |
| Web 构建目录 | `dist/饿殍：余生渡-1.0.0-web/` | 约 222 MB |
| Windows 解包目录 | `dist/win-unpacked/`（含 `饿殍：余生渡.exe`） | 约 505 MB |

`dist/SHA256SUMS` 只登记了 Android APK，本地校验通过；Web 与 Windows 目录只确认存在，本次没有重新构建或启动试玩。构建与校验细节见 [`docs/BUILD_AND_VERIFY.md`](docs/BUILD_AND_VERIFY.md)。

## 目录结构

```text
.
├─ 饿殍：余生渡.nlproj          # NarraLeaf Studio 项目清单（入库）
├─ editor/
│  ├─ audio-tracks.json         # BGM / 音效 / 语音总线
│  ├─ brand.json                # 色板与字体引用
│  ├─ save-schema.json          # 存档字段
│  ├─ variables.json            # 剧情变量
│  ├─ services/character.json   # 角色、分组、姿态与头像引用
│  ├─ story/
│  │  ├─ index.json             # 剧情索引（入库）
│  │  ├─ animations/index.json  # 剧情动画索引（入库）
│  │  └─ stories/**             # 完整剧情正文（本地忽略）
│  ├─ ui/uidoc.json             # 14 个界面与元素
│  ├─ ui/uigraphs.json          # 界面蓝图与交互逻辑
│  └─ localization/**           # 翻译全文（本地忽略）
├─ assets/                      # 私有素材库（本地忽略）
├─ resources/characters/        # 私有角色烘焙资源（本地忽略）
├─ .nlstudio/ .lore/            # Studio 本地状态（本地忽略）
├─ dist/                        # 构建产物（本地忽略）
├─ docs/
│  ├─ NARRALEAF_PROJECT.md      # 新引擎工程结构与编辑方式
│  └─ BUILD_AND_VERIFY.md       # 构建、产物与验证
├─ CONTRIBUTING.md
├─ AGENTS.md
├─ STATUS.md
├─ THIRD_PARTY.md
└─ LICENSE
```

## 文档入口

- [`docs/NARRALEAF_PROJECT.md`](docs/NARRALEAF_PROJECT.md)：NarraLeaf Studio 工程的数据模型、目录分工与私有内容边界。
- [`docs/BUILD_AND_VERIFY.md`](docs/BUILD_AND_VERIFY.md)：本机构建产物、哈希和可复现的静态检查。
- [`STATUS.md`](STATUS.md)：当前迁移状态、已验证记录与限制。
- [`CONTRIBUTING.md`](CONTRIBUTING.md) 与 [`AGENTS.md`](AGENTS.md)：人类协作者与 AI agent 的协作、提交和推送规则。
- [`THIRD_PARTY.md`](THIRD_PARTY.md)：引擎、素材、剧情与开源许可范围。

## 许可

本仓库中由项目作者创作的文档与工程配置以 MIT 许可提供，见 [`LICENSE`](LICENSE)。NarraLeaf Studio 运行时、第三方组件、游戏素材、完整剧情及翻译**不在 MIT 授权范围内**，详见 [`THIRD_PARTY.md`](THIRD_PARTY.md)。
