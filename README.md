# 饿殍：余生渡 · 序章视觉小说与系统 UI 工程

**The Hungry Lamb: Ferry of the Remaining Years** — Prologue Visual Novel & System UI Prototype

Godot 4.7.2 工程：标题主界面、5.2 秒“同舟 1645年”序章入场演出、“继续旅途”“驻足回想”、系统设置、退出确认，以及截止到原文 L310、共 299 句的序章视觉小说舞台。序章已支持真实 32 档存读档、剧情导图、历史记录与演出内设置。

## 开源许可与仓库边界

- **源代码以 MIT 许可开源**，见 [`LICENSE`](LICENSE)。
- **所有素材文件与游戏剧情内容不随本仓库分发，也不在 MIT 许可范围内**：`project/assets/ui/**`（png/jpg/wav/ogv/webm/otf/ttf）、`project/icon.png`、`chapter.json`、`序章.txt`、`序章_演出脚本_初稿.md`、补图清单、`哀鸿素材/` 等均被 `.gitignore` 排除。
- 本地协作时按 [`ASSET_INDEX.md`](ASSET_INDEX.md) 的**仓库相对路径**补齐素材（机器可读版本：[`docs/assets.manifest.json`](docs/assets.manifest.json)），再运行 `python tools/verify_assets.py` 校验存在性、字节数与 SHA-256。
- 第三方组件与许可范围见 [`THIRD_PARTY.md`](THIRD_PARTY.md)。**不要**用 `git add -f` 提交被忽略的素材、剧情文本、密钥或构建产物。

## 快速开始

1. 安装 Godot **4.7.2**，打开 `project/project.godot`，主场景 `res://scenes/title_screen.tscn`，窗口 1920×1080 无边框。
2. 在仓库根目录准备本地素材：
   - 按 `ASSET_INDEX.md` 放置 `project/assets/ui/**` 素材；
   - 生成或放入 `project/assets/ui/story/prologue/chapter.json`（需私有 `序章.txt`、`序章_演出脚本_初稿.md` 与成品素材包，执行 `python tools/build_prologue_vn_data.py`）；
   - 运行 `python tools/verify_assets.py` 确认必需素材齐全。
3. 用 Godot 打开工程，编辑器会自动为本地素材重建 `.import` 与 `.godot/` 缓存。
4. 未生成 `chapter.json` 时，`story_screen.gd` 会提示章节资源缺失；其余界面（标题、继续旅途、驻足回想、设置、退出确认）可先运行。

### 仅看代码 / 不本地部署素材

仓库本身可用于阅读源码与参与代码协作；Godot 导入时缺少被忽略的素材/`chapter.json` 会报资源缺失，这是预期行为，不代表源码错误。不要用占位图提交进仓库来消除该提示。

## 目录结构

| 路径 | 说明 |
|---|---|
| `project/scenes/` | 11 个场景：标题、继续旅途、驻足回想、设置、退出确认、序章入场、序章舞台与 4 个功能面板 |
| `project/scripts/ui/` | 13 个 UI 脚本：页面逻辑、存读档、历史记录、剧情导图、按键音、序章舞台 |
| `project/assets/ui/` | **本地素材目录（不提交）**：标题、继续旅途、驻足回想、设置、退出、序章对白/立绘/背景/CG/物品/面板/字体 |
| `project/assets/ui/story/prologue/chapter.json` | **本地生成（不提交）**：299 句章节数据、镜头与素材引用 |
| `project/addons/gdmaim/` | GDMaim 0.4.7 脚本混淆插件（MIT，裁剪版；见 `THIRD_PARTY.md`） |
| `project/.gdmaim/` | 混淆配置与保留标识符 |
| `project/export_presets.cfg` | Android 导出预设（不含模板/keystore 路径与密码） |
| `tools/build_prologue_vn_data.py` | 由私有脚本/原文/成品图 zip 生成 `chapter.json`；`--check` 校验 |
| `tools/build_asset_index.py` | 扫描本地素材，生成 `ASSET_INDEX.md` 与 `docs/assets.manifest.json` |
| `tools/verify_assets.py` | 按相对路径校验本地素材存在性、大小与 SHA-256 |
| `tools/harden_godot_source.py`、`build_hardened_apk.py`、`patch_hardened_apk.py` | 硬化 APK 构建链（需自建模板与 Android 工具链） |
| `tools/test_*.gd` | 14 个 headless 回归脚本 |
| `tools/e2e_story_check.gd` / `e2e_ui_check.gd` | 真实窗口端到端检查 |
| `tools/capture_story_ui.gd` / `capture_prologue_intro.gd` | 真实窗口截图脚本 |
| `tools/generate_title_motion_mask.py` / `update_title_artwork.py` | 标题遮罩与背景/Logo 素材制备脚本（可选） |

## 测试与验证

```bash
# Python 工具语法检查
python -m py_compile tools/build_asset_index.py tools/verify_assets.py tools/build_prologue_vn_data.py tools/build_hardened_apk.py tools/test_obfuscated_export.py

# 本地素材校验（需已按 ASSET_INDEX.md 放置素材）
python tools/verify_assets.py

# headless 回归（全部 14 个）
for f in tools/test_*.gd; do "$GODOT" --headless --path project --script "../$f"; done

# 真实窗口 E2E
"$GODOT" --path project --script ../tools/e2e_story_check.gd --audio-driver Dummy
"$GODOT" --path project --script ../tools/e2e_ui_check.gd --audio-driver Dummy

# 章节数据校验（需本地私有输入与 chapter.json）
python tools/build_prologue_vn_data.py --check
```

## 关键行为

- **标题**：循环播放 `title_bgm.wav`（BGM 总线，进入“驻足回想”暂停/离开恢复）；6 个入口；“思绪整理”为占位弹窗。
- **序章入场**：5.2 秒黑场 → 右侧直边斜切人物画幅 → 左侧墨纹横带“良 / 序章”题签 → “同舟 1645年”滑入与高光 → 淡入首句；形成后左键/`Enter`/`Space`/右方向键提前结束，`Esc` 返回标题。
- **序章舞台**：读 `chapter.json`，截止 L310（299 句、17 镜、29 张引用素材）；CG 独占、背景叠满穗立绘/物品层、物品显示时隐藏立绘、立绘表情 0.16s 淡出/0.22s 淡入、场景/CG 0.28s 黑场淡出/0.38s 淡入；角色名 38 号加粗、正文 28–34 号自适应、台词 `「」`、旁白去外层 `()`、句末动态麦穗；8 个对白菜单按钮（剧情导图/读取/存档/自动/快进/历史记录/系统设置/隐藏界面）。
- **设置**：`user://settings.cfg` 持久化；5 条音频总线（Master/BGM/SE/Ambience/Voice）；文字与自动速度驱动序章；退出确认弹窗共用。
- **存读档**：`user://saves/`，32 档（8 页 × 4 档）JSON + 300×169 PNG 缩略图；标题“继续旅途”读取同一批文件。

## Android 硬化 APK 构建（可选）

需要 Godot 4.7.2 源码、SCons、`cryptography`、Android SDK Platform 36、Build Tools 36.1.0、NDK 29.0.14206865 与 JDK 17；签名密钥与 keystore 自行准备，不随仓库分发。

```powershell
# 工具链通过参数或环境变量注入
$env:ANDROID_SDK_ROOT = "C:\path\to\android-sdk"
$env:JAVA_HOME = "C:\path\to\jdk-17"
$env:APK_KEYSTORE_PASSWORD = "<your-keystore-password>"
python tools\build_hardened_apk.py --keystore C:\path\to\release.keystore --keystore-user <alias>

# 已有自编译模板时
python tools\build_hardened_apk.py --skip-template-build --keystore ... --keystore-user ...
```

构建脚本会临时覆盖 `project/export_presets.cfg` 中的模板/keystore/密码（结束后还原，不会写回仓库），生成 `.export_tools/pck.key`、`.export_tools/apk_security.json`、`.export_tools/custom_templates/android_release.apk`，最终 APK 写入 `build/饿殍：余生渡_<版本>_<时间戳>_signed_release.apk`。混淆导出回归：`python tools\test_obfuscated_export.py`（需自编译模板与工具链）。

## 协作

贡献流程、并行协作、评审与推送规则见 [`CONTRIBUTING.md`](CONTRIBUTING.md)；AI agent 入口见 [`AGENTS.md`](AGENTS.md)；当前状态与验证记录见 [`STATUS.md`](STATUS.md)。

## 素材与版权

界面、音频、字体、图像素材版权归原权利人，仅用于本地开发与内部协作，**不在 MIT 许可范围内，不应公开再分发**。详见 `THIRD_PARTY.md` 与 `ASSET_INDEX.md`。
