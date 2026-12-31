# 项目状态｜饿殍：余生渡

> 状态快照：2027-01-01  
> 项目目录：仓库根目录（所有协作文档与索引仅使用仓库相对路径）  
> 状态口径：只把源码、测试脚本、实际验证记录支持的内容记为“完成”；本地素材、私有剧情与未完成的真机验证单独列出。

## 当前结论

- 工程为 Godot 4.7.2 的 1920×1080 UI 与序章视觉小说原型：标题主界面、5.2 秒序章入场演出、“继续旅途”、“驻足回想”、系统设置、退出确认，以及截止到原文 L310、共 299 句的序章视觉小说舞台。
- 序章已接入真实 32 档存读档（8 页 × 4 档）、剧情导图、历史记录、演出内设置与 8 个对白栏菜单按钮。
- 代码以 MIT 许可开源，见 `LICENSE`；所有素材与游戏剧情内容不在 MIT 许可范围内，不随仓库分发，由 `ASSET_INDEX.md` 与 `docs/assets.manifest.json` 以仓库相对路径列出期望位置、规格与 SHA-256。
- `tools/verify_assets.py` 可按相对路径校验本地素材；`tools/build_asset_index.py` 可从本地完整素材重建索引。
- 协作者入口见 `CONTRIBUTING.md`、`AGENTS.md`；第三方许可与素材边界见 `THIRD_PARTY.md`。

## 状态总览

| 模块 | 状态 | 范围 |
|---|---|---|
| 标题主界面 | 已实现、已验证 | 背景动态 Shader、Logo、6 个入口、标题 BGM 循环与设置页音量联动 |
| 序章入场演出 | 已实现、已验证 | 5.2 秒黑场入场：斜切人物画幅、墨纹横带、题签与滑入文字、淡入首句 |
| 继续旅途 | 已实现、已验证 | 8 个页签 × 4 档共 32 档，读取同一批本地存档 |
| 驻足回想 | 已实现、已验证 | CG/乐曲视图、2 张回想卡、全部回想、3 首乐曲、返回与 Esc |
| 系统设置 | 已实现、已验证 | 8 组滑块、5 条音频总线、模式/语言切换、重置与 `user://settings.cfg` 持久化 |
| 退出确认 | 已实现、已验证 | 标题页关闭按钮与设置页“结束游戏”共用确认弹窗 |
| 序章视觉小说 | 已实现、已验证 | 本地 `chapter.json` 驱动截止 L310 的 299 句/17 镜/29 素材；CG 独占、背景+满穗立绘+物品叠层、立绘与场景淡入淡出、角色名/旁白分栏、自适应字号、句末动态麦穗、自动/快进、8 按钮面板 |
| Android 隐藏与混淆导出链 | 已实现、未在本仓库内执行成品构建 | GDMaim 0.4.7 裁剪插件、硬化 APK 构建/补丁/校验脚本；需自备 Android SDK/JDK、keystore 与自编译模板 |
| Android 真机验证 | 未完成 | 本仓库不含签名密钥与模板，尚无公开构建的真机安装与交互记录 |
| 其他游戏素材处理 | 已移除 | 素材索引/质检/下载/夸克工具、可复用背景图脚本、顺序素材导出、补图落盘与历史初稿生成器已删除 |
| 完整游戏玩法 | 不在本工程范围 | 序章后续章节、探索、地图与跨章节存档未接入 |

## 已完成能力

### 标题主界面

- 主场景 `res://scenes/title_screen.tscn`，窗口 1920×1080 无边框。
- 标题背景使用 `title_bg.png` 与 RGBA 四通道遮罩 `title_motion_mask.png`，由 `title_motion.gdshader` 驱动人物呼吸/倾身、远景漂移、发丝飘带与衣摆风动。
- 启动后循环播放 `title_bgm.wav`（BGM 总线，响应设置页音量）；进入“驻足回想”暂停、离开恢复。
- 按键反馈声 4 条，统一输出 `SE` 总线并支持叠加。
- “继续旅途”“驻足回想”“设置”进入真实页面；“从头开始”进入序章；“思绪整理”为占位弹窗。

### 序章入场与舞台

- `prologue_intro.tscn` / `prologue_intro.gd`：黑场中右侧直边斜切人物画幅渐显，左侧墨纹横带展开题签并滑入章节题名与年份，5.2 秒内淡入序章首句；形成后可点击或键盘提前结束，Esc 返回标题；“继续旅途”读档不重复播放入场。
- `story_screen.tscn` / `story_screen.gd`：读取本地 `project/assets/ui/story/prologue/chapter.json`，当前内容截止到原文 L310，共 299 条非空文本、17 镜、29 张引用素材；无其他角色立绘。
- 画面规则：CG 独占舞台；背景可叠加满穗立绘或物品层；物品卡面显示时隐藏全部角色立绘；表情切换立绘先淡出再淡入；场景/CG 主画面先淡出至黑场再淡入。
- 对白：角色名 38 号加粗、正文 28–34 号自适应与智能换行；角色台词使用 `「」`、旁白去除外层 `()`；正文完成后末行句末麦穗以 1.1 秒周期亮暗循环。
- 对白栏 8 个按钮：剧情导图、读取、存档、自动、快进、历史记录、系统设置、隐藏界面；面板使用真实本地存档与历史数据。

### 其余界面

- `continue_screen` / `story_save_slot` / `story_saveload_panel` / `story_save_store`：32 档本地存读档，每档 JSON 元数据与 300×169 PNG 缩略图，目录 `user://saves/`（可用环境变量 `LINGSUI_SAVE_DIR` 覆盖）。
- `extra_screen`：CG 与乐曲视图切换、回想卡选中、“全部回想”信号、3 首乐曲播放、返回与 Esc。
- `settings_screen`：8 组滑块、5 条音频总线（Master/BGM/SE/Ambience/Voice）、跳过模式、语音断句、语言切换、重置与持久化。
- `exit_confirmation`：确认/取消/焦点恢复。

## 工程组成

| 项目 | 当前数量或配置 | 位置 |
|---|---|---|
| Godot 版本 | 4.7.2 stable | 由协作者本机安装或通过参数/PATH 提供 |
| 渲染方式 | GL Compatibility / OpenGL 3.3 | `project/project.godot` |
| 场景 | 11 个 | `project/scenes/` |
| UI 脚本 | 13 个 | `project/scripts/ui/` |
| 自动化回归脚本 | 14 个 headless | `tools/test_*.gd` |
| 真实窗口端到端检查 | 2 个 | `tools/e2e_story_check.gd`、`tools/e2e_ui_check.gd` |
| 截图脚本 | 2 个 | `tools/capture_story_ui.gd`、`tools/capture_prologue_intro.gd` |
| 章节数据生成与校验 | 1 个 | `tools/build_prologue_vn_data.py`（直接解析权威 Markdown，输出 `chapter.json` 与工程素材） |
| 素材索引与校验 | 2 个 | `tools/build_asset_index.py`、`tools/verify_assets.py` |
| 素材索引产物 | 2 个 | `ASSET_INDEX.md`、`docs/assets.manifest.json` |
| GDMaim 脚本混淆插件 | 0.4.7 裁剪版 | `project/addons/gdmaim/` |
| 混淆配置与保留标识符 | 1 份配置 | `project/.gdmaim/export.cfg`、`project/addons/gdmaim/user/ignore_tokens.txt` |
| 硬化 APK 构建工具 | 4 个 | `tools/harden_godot_source.py`、`tools/build_hardened_apk.py`、`tools/patch_hardened_apk.py`、`tools/test_obfuscated_export.py` |
| 标题素材制备脚本 | 2 个 | `tools/generate_title_motion_mask.py`、`tools/update_title_artwork.py` |
| 音频总线 | 5 条 | `project/default_bus_layout.tres` |
| Android 导出预设 | 模板/keystore/密码字段为空，构建时注入 | `project/export_presets.cfg` |
| 开源与协作文档 | 6 个 | `LICENSE`、`THIRD_PARTY.md`、`CONTRIBUTING.md`、`AGENTS.md`、`README.md`、`ASSET_INDEX.md` |

## 验证状态

### 开源整理后最终验证（2027-01-01）

- Python 工具语法：`python -m py_compile tools/build_asset_index.py tools/verify_assets.py tools/build_prologue_vn_data.py tools/build_hardened_apk.py tools/test_obfuscated_export.py`，退出码 `0`。
- 章节数据：`python tools/build_prologue_vn_data.py --check`，退出码 `0`，`shots=17 lines=299 assets=29 finished_assets=20 ... end_line=310`、`validation=PASS`。
- 本地素材校验：`python tools/verify_assets.py`，退出码 `0`，`ASSET CHECK OK: checked=129, statuses=required`。
- 素材索引重生成：`python tools/build_asset_index.py`，退出码 `0`，输出 218 条（129 必需、87 可选、2 历史遗留）。
- Godot 资源导入：`godot --headless --editor --quit --path project`，退出码 `0`，0 个脚本解析错误。
- Headless 回归：`tools/test_*.gd` 共 14 个，14/14 退出码 `0`。
- 真实窗口 E2E：`tools/e2e_story_check.gd` 与 `tools/e2e_ui_check.gd` 均退出码 `0`，全界面与交互检查通过。
- 仓库卫生：`git status --short` 无未提交改动；`git ls-files` 共 165 个文件，非第三方素材/剧情/`chapter.json`/密钥/压缩包/表格为 0；`.git` 约 1.3 MB。

### 历史已验证能力（摘要，详细记录保留在私有备份）

- 标题页、继续旅途、驻足回想、设置、退出确认与序章入场均有独立 headless 回归与真实窗口 E2E 覆盖。
- 序章 299 句逐句扫描无裁切，立绘尺寸与位置、物品层隐藏立绘、CG 独占、角色名/旁白分栏、动态麦穗、存读档与设置联动均有断言。
- 历史 APK 构建曾通过包级检查（显示名、包名、签名、对齐、加密索引与混淆回归）；该构建依赖本机私有密钥与模板，不属于公开仓库内容。

## 明确边界

- 公开仓库只包含代码、场景、Shader、工具、测试与文档；`project/assets/ui/**` 素材、`project/icon.png`、`chapter.json`、`序章.txt`、`序章_演出脚本_初稿.md`、补图清单与其他项目素材均被 `.gitignore` 排除，仅保留在本地。
- 直接克隆公开仓库后打开 Godot 会因本地素材与 `chapter.json` 缺失提示资源缺失；按 `ASSET_INDEX.md` 补齐后运行 `tools/verify_assets.py`。
- 当前游戏内容截止到原文 L310；后续原文、序章后续流程、探索与跨章节存档未接入。
- 界面音频、图像、字体与剧情版权归原权利人，不适用 MIT 许可，不得公开再分发。
- `project/export_presets.cfg` 不保存模板/keystore 路径与密码；APK 构建需由协作者自备工具链并通过参数/环境变量注入。
- 本仓库不包含已签名 APK、keystore、`.export_tools/`、`build/`、`verification/` 或历史私有备份；历史私有备份与未跟踪素材仅保留在本地，不应推送。

## 下一步

### P0：公开协作起步

1. 在具备本地素材的机器上运行 `python tools/verify_assets.py --all --inputs`、`python tools/build_prologue_vn_data.py --check`、`tools/test_*.gd` 与 E2E，确认素材补齐与索引一致。
2. 建立 issue/PR 模板与 CI（Python 静态检查、素材索引一致性；有自托管素材环境的 runner 再跑 Godot 回归）。
3. 自备 keystore、自编译模板与 Android 工具链后执行 `tools/build_hardened_apk.py` 并做真机验收。

### P1：接入实际玩法

1. 扩展后续章节前统一立绘画布与 CG 裁切/黑边策略；为剧情导图解封后续节点，为历史记录补充语音回放。
2. 从 `user://settings.cfg` 读取窗口透明度和模式值并驱动后续玩法；文字速度与自动速度已接入序章。
3. 扩展存档缩略图/校验/迁移策略，为驻足回想接入收集进度与解锁数据；为场景切换补充加载、错误处理与返回栈。

### P2：工程质量

1. 清理退出时的 `ObjectDB` 与资源未释放提示。
2. 为自动化测试增加统一执行入口与可保存日志。
3. 为发布构建增加可追踪的校验清单与变更记录。

## 维护规则

- 项目记忆入口为 `AGENTS.md`；任务完成前同步更新本文件。
- 更新时同步核对 `project/`、`tools/` 与实际验证记录，不把计划写成完成项。
- 仓库内路径一律相对仓库根目录；禁止写入机器绝对路径、用户名、桌面路径、密钥或私有素材位置。
- 协作者运行说明与验证命令放在 `README.md` 与 `CONTRIBUTING.md`；本文件只保留状态、证据、边界与下一步。

## 最近记录

- 2027-01-01：GitHub 仓库更名为 `the-hungry-lamb-ferry-of-the-remaining-years`（中文标题“饿殍：余生渡”；“饿殍”沿用《饿殍：明末千里行》官方英文译名 The Hungry Lamb，“余生渡”译作 Ferry of the Remaining Years），仓库描述改为双语版“《饿殍：明末千里行》的同人二创作品 | A fan-made derivative work of The Hungry Lamb: Traveling in the Late Ming Dynasty”，本地 `origin` 与 README 英文标题同步更新。
- 2027-01-01：完成开源仓库准备与公开化。
代码以 MIT 开源（`LICENSE`）；新增 `THIRD_PARTY.md`、`CONTRIBUTING.md`、`ASSET_INDEX.md`、`docs/assets.manifest.json`、`tools/build_asset_index.py`、`tools/verify_assets.py`，重写 `AGENTS.md` 与 `README.md`；`.gitignore` 排除全部素材、剧情、`chapter.json`、导入缓存、私有清单与其他项目文件，Git 索引中移除 444 个素材/导入文件与 4 个根目录私有剧情文件（本地物理文件保留）；移除其他游戏/废弃工具与文档 26 项，并将数据模型内联到 `tools/build_prologue_vn_data.py`；`project/export_presets.cfg` 清空模板/keystore 路径与密码，`tools/build_hardened_apk.py` 与 `tools/test_obfuscated_export.py` 改为参数/环境变量注入；公开历史重建为单一初始提交（仅公开内容，旧私有历史单独备份且不推送）。验证：5 个 Python 工具 `py_compile` 退出码 `0`；`build_prologue_vn_data.py --check` 退出码 `0`（`validation=PASS`）；`verify_assets.py` 退出码 `0`（checked=129）；Godot 4.7.2 导入退出码 `0`；14/14 headless 回归退出码 `0`；两条真实窗口 E2E 退出码 `0`；`git ls-files` 无素材/剧情/密钥文件。限制：公开仓库不含素材与 `chapter.json`，完整运行需按 `ASSET_INDEX.md` 补齐；未执行新的 APK 实际构建。
