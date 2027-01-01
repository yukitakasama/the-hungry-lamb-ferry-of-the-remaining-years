# NarraLeaf Studio 工程说明

本文说明《饿殍：余生渡》当前版本的工程组成、各类文件的职责，以及公开仓库为什么只保留其中一部分。

## 1. 引擎与工程基线

- 制作工具：NarraLeaf Studio。
- 引擎源码上游：[`NarraLeaf/NarraLeaf-Studio`](https://github.com/NarraLeaf/NarraLeaf-Studio)，默认分支 `master`；本次核对到最新 Release 为 `v2.0.5`（标签提交 `3b2a3689d76b5dd7f0c38aae12dd382725bc6719`）。该仓库是独立引擎上游，不是本游戏项目远端。
- 本地生产包（桌面与 Web 暂存包的 `pack.json`）记录 `runtimeVersion: "2.0.5"`、`engineVersion: "1.5.0"`、包 `schemaVersion: 2`。
- 工程版本 `1.0.0`，应用标识 `the-hungry-lamb-ferry-of-the-remaining-years`，设计分辨率 1920×1080。
- 编辑器数据的结构版本：剧情文档 `schemaVersion: 33`，界面文档 `schemaVersion: 15`，蓝图文档 `schemaVersion: 14`，角色服务 `version: 2`。

这些版本号来自本机 Studio 生成的文件。升级 Studio 后应先让 Studio 自行迁移并验证工程，再把新的版本记录更新到文档。

## 2. 目录与数据流

### 根工程文件

`饿殍：余生渡.nlproj` 是 Studio 的二进制项目清单，保存项目名称、标识符、版本、图标、窗口、输入、网络策略、偏好默认值、语言与安全策略等工程级设置。它是 Studio 管理的文件，不应手工改写，也不应通过文本替换修改设置。

### `editor/`：Studio 维护的工程数据

| 路径 | 职责 | 是否纳入 Git |
|---|---|---|
| `editor/audio-tracks.json` | 三条音频总线：音乐 `bgm`、音效 `sound`、语音 `voice` | 是 |
| `editor/brand.json` | 品牌色板与字体引用 | 是 |
| `editor/save-schema.json` | 保存到存档的字段；NarraLeaf 的字段名、默认值与存储键 | 是 |
| `editor/variables.json` | 剧情变量与作用域；本工程有 `saved` 与 `persistent` 两类 | 是 |
| `editor/services/character.json` | 角色分组、角色资料、姿态、头像和入口变换，使用资源 ID 引用素材 | 是 |
| `editor/ui/uidoc.json` | 14 个界面（`appSurface` / `stageSurface`）和 299 个元素的布局、样式、交互绑定 | 是 |
| `editor/ui/uigraphs.json` | 界面蓝图：321 个蓝图对象，挂在全局、界面、组件和元素上的事件图 | 是 |
| `editor/story/index.json` | 剧情文档索引、默认剧情 ID | 是 |
| `editor/story/animations/index.json` | 剧情动画索引；当前列表为空 | 是 |
| `editor/story/stories/**` | 完整剧情正文与结构。当前只有「序章·同舟」一个场景 | **否，本地私有** |
| `editor/localization/**` | 翻译全文。当前为 `zh-Hant.json`，343 个翻译单元全部标记为机器翻译（`machine`） | **否，本地私有** |
| `editor/cache/**` | 媒体支持等缓存 | **否，生成数据** |

`uidoc.json` 与 `uigraphs.json` 均由 Studio 的界面/蓝图编辑器维护。它们可以出现在文本 diff 中，但不代表可以安全地只手改一侧：元素 ID、蓝图归属和动作绑定互相关联，修改应通过 Studio 完成并在运行预览中验证。

### `assets/` 与 `resources/`：本地内容

- `assets/content/` 是内容寻址的素材存储，路径由哈希分段；图像、音频、字体、视频的实际字节都在这里。
- `assets/assets.metadata.*.json`、`assets/assets.groups.*.json`、`assets/assets.order.*.json` 记录素材 ID、名称、哈希、分组与排序。当前登记图像 1,386 项、字体 4 项、音频 11 项、视频 1 项，共 1,402 项。
- `resources/characters/` 是 Studio 为角色生成/烘焙的头像与相关资源，共 16 个文件。
- 角色、界面与剧情通过资源 ID 引用素材，而不是把图片内嵌进 JSON。缺少素材库时这些引用无法解析。

整个 `assets/` 与 `resources/characters/` 当前都被 `.gitignore` 排除。它们包含受版权保护的图像、音频、字体以及带角色形象的资源，不应推送到公开仓库；素材元数据也不单独入库，避免留下不完整的半套引用。

### 运行与构建生成物

| 路径 | 内容 | 处理 |
|---|---|---|
| `.nlstudio/` | 编辑器会话、锁、场景历史、构建暂存、`session.last`、`last-run.json`、平台图标等 | 忽略；含本机状态与绝对路径 |
| `.lore/` | Studio 内置本地版本控制的数据库/配置 | 忽略；`config.toml` 含本机身份 |
| `.loreignore` | Studio 内置版本控制自己生成的忽略规则 | 保留在仓库；**Git 不读取它**，Git 只读取 `.gitignore` |
| `dist/` | 面向用户的 APK、Web 目录、Windows 解包目录、校验文件 | 忽略；发布物与受版权素材不进入源码仓库 |
| `editor/cache/`、`scripts/.narraleaf/` | 可再生成的缓存/运行目录 | 忽略 |

`.nlstudio/build/staging*/app/pack.json` 是本地生产包记录，本文的 `engineVersion`、`runtimeVersion` 与项目版本即来自这些文件；不要把整个 staging 目录当成工程源文件提交，它包含打入包的素材、运行时与第三方声明。

## 3. 当前工程数据概览

### 剧情

- 1 个章节「良·序章」，1 个场景「序章·同舟」，入口场景即该场景。
- 剧情文档共 1,568 个块：670 个 `action`、599 个 `control`、299 个 `nodeAction`。
- 完整正文与逐句文本只存在于本地 `editor/story/stories/`；公开仓库只保留剧情索引，不保留正文。

### 角色

| 角色 | 分组 | 姿态数 | 说明 |
|---|---|---|---|
| 满穗 | 主角 | 7 | 使用预设姿态与头像，立绘资源 ID 在 `character.json` 中 |
| 良 | 主角 | 9 | 使用预设姿态与头像 |
| 店小二 | 配角 | 0 | 无立绘配角 |
| 船夫 | 配角 | 0 | 无立绘配角 |
| 车夫 | 配角 | 0 | 无立绘配角 |

公开仓库保留角色名、分组、姿态名和资源引用关系，不包含角色图像本身。

### 变量与存档

| 变量 | 作用域 | 用途 |
|---|---|---|
| `prologue_read` | persistent | 跨存档记录序章已读最大句序号，供剧情导图统计 |
| `prologue_line` | saved | 存档内记录序章当前句序号（1–299） |
| `地点` | persistent | 跨存档保留的地点字段，也是当前保存结构登记的字段 |
| `语音断句` | persistent | 语音中断方式，默认 `next` |

### 界面

14 个界面（按工程中的名称）：标题、记录、设置、加载、保存、选择、对话、通知、确认、序章入场、退出确认、思绪整理、驻足回想、剧情导图。标题是入口界面。界面文档包含 4 个组件与 299 个元素，蓝图文档包含 321 个蓝图对象。

这些数量是 2027-01-01 快照，会随 Studio 编辑变化；更新文档时应以工程文件为准。

## 4. 编辑与私有内容恢复

1. 用 Studio 打开根工程文件；让 Studio 负责工程设置、剧情、界面、蓝图、角色和变量的持久化。
2. 在完整工作区中，本地内容包含 `editor/story/stories/`、`editor/localization/`、`assets/` 与 `resources/characters/`。这些内容应由项目所有者通过私有备份/补入完整目录恢复，不能从公开 Git 历史取得，也不应通过 PR 上传。
3. 缺少私有内容的公开克隆可以用于阅读配置与文档、审查界面蓝图结构和参与文档协作，但 Studio 无法解析完整剧情、翻译与素材，也不能据此生成可玩发行包。这是版权边界造成的预期状态，不是构建脚本故障。
4. 不要用 `git add -f`、Git LFS、私有压缩包或把素材转成 Base64 写入 JSON 的方式绕过边界。需要共享完整工程时使用受控的私有渠道，并先确认对全部第三方内容拥有再分发权限。

## 5. 与 Git 的关系

- Git 只记录白名单中的工程配置与文档；`.lore/` 是 Studio 自己的本地版本库，不是 Git 的替代远端，也不随 Git 提交。
- `.loreignore` 由 Studio 生成，仅约束 Studio 内置版本控制；`git check-ignore` 只依据 `.gitignore` 与 `.git/info/exclude` 等 Git 自己的规则。
- 修改 `.gitignore` 不会改变 Studio 内的版本控制行为，反之亦然。
- 提交前用 `git status --short` 和 `git ls-files` 核对实际入库文件；不要根据 `.loreignore` 推断 Git 会跟踪什么。
