# 协作规范（CONTRIBUTING）

本仓库是《饿殍：余生渡》主界面、系统设置与序章视觉小说舞台的 Godot 4.7.2 工程。目标：**main 始终可运行、已验证、结构清晰**。所有协作者（含 AI agent）在开始工作前读本文件、`AGENTS.md` 和 `ASSET_INDEX.md`。

---

## 1. 仓库边界（先看）

| 内容 | 是否进入仓库 | 说明 |
|---|---|---|
| `project/scripts/`、`project/scenes/`、Shader、`tools/`、测试 | **是**（MIT） | 源码、配置、自动化测试、工具 |
| `ASSET_INDEX.md`、`docs/assets.manifest.json` | **是** | 素材相对路径索引与校验清单 |
| `project/assets/ui/**`（png/jpg/wav/otf/ttf/ogv/webm）、`project/icon.png` | **否**（`*.png` 等规则排除） | 版权素材，仅本地保留；补齐后由 Godot 重新生成 `.import` |
| `project/assets/ui/story/prologue/chapter.json`、`序章.txt`、`序章_演出脚本_初稿.md`、各类清单 | **否** | 剧情/文字内容，不随 MIT 仓库分发 |
| `.godot/`、`build/`、`.export_tools/`、`verification/`、`outputs/`、密钥、keystore、APK | **否** | 本地产物与敏感文件 |

**硬规则**：不得用 `git add -f` 提交上述排除内容；不得提交密钥、密码、keystore、签名材料（`export_presets.cfg` 中的 `keystore/release*` 与 `custom_template/release` 必须保持空值，构建时通过参数或环境变量注入）。

---

## 2. 环境

- Godot **4.7.2 stable**（主场景 `res://scenes/title_screen.tscn`，1920×1080）。
- Python 3.12+；`tools/build_asset_index.py` 可选使用 Pillow 读取图片尺寸。
- 可选：Android SDK / NDK 29.0.14206865 / JDK 17 / 自编译模板（仅 APK 发布构建需要，不随仓库提供）。

---

## 3. 分支与并行协作

多人/多 agent 并行改代码时，按以下规则避免互相覆盖：

1. **不直接在 `main` 上开发**。从最新 `main` 开分支：
   - 功能：`feature/<主题>`（如 `feature/settings-voice-slider`）
   - 缺陷：`fix/<主题>`
   - 文档/配置/工具：`chore/<主题>`
   - 主题用短横线分词，<= 40 字符，不复用他人分支名。
2. **一个分支只做一件事**。提交主题单一，便于 review 与回滚。
3. **按文件所有权划分并行任务**（one integration owner）：
   - 共享文件（`project/project.godot`、`project/export_presets.cfg`、`.gitignore`、`AGENTS.md`、`README.md`、`STATUS.md`、`ASSET_INDEX.md`、`docs/assets.manifest.json`）尽量只由集成负责人修改；必须改时在分支说明中声明，合并前由负责人复核冲突。
   - 不同 agent 尽量在**独立 worktree** 中工作（`git worktree add ../godot-game-feat-x feature/x`），避免同一工作区并发写。
   - 素材/剧情脚本不进入仓库，不得用 git 解决二进制冲突。
4. **频繁小步提交，保持分支可运行**。提交信息使用 Conventional Commits：
   - `feat:` / `fix:` / `chore:` / `docs:` / `test:` / `refactor:`
   - 正文写清行为变化与验证命令；不要写“WIP 合并”。
5. **同步与变基**：
   - 合并前先 rebase 到最新 `main`（或合并 `main` 回分支），本地解决冲突后再提交。
   - 不使用 `git push --force` 覆盖已共享历史；必须改写时仅限个人分支并提前告知协作者。
6. **默认 `--no-ff` 合并回 `main`**，保留分支边界（便于审计并行任务）；合并后由集成负责人在 `main` 重新运行最小验证集合。
7. 公开仓库为干净起点；如本地另有私有历史备份，它不属于协作与发布依据，不得推送到公开远端。

---

## 4. 代码与测试约定

- 遵循现有模式：`project/scenes/*.tscn` + 对应 `project/scripts/ui/*.gd`；节点命名通过 `%UniqueName` 访问。
- **不要**把素材路径硬编码成机器绝对路径；仓库相对路径与 `res://` 路径是唯一允许形式。
- **禁止**让代码直接依赖 `chapter.json` 之外的私有文档路径；`chapter.json` 属于本地私有内容，测试需要它时应检测存在或使用 fixture，并在缺失时清晰报错/跳过（不影响代码开源）。
- 用户可见文本保持简体中文；新增文案统一 UTF-8。
- 修改 `project/scripts/ui/*.gd` 时，先检查对应回归脚本：`tools/test_<模块>.gd` 与 `tools/e2e_story_check.gd` / `e2e_ui_check.gd`。
- 回归脚本都运行于 `--headless`（E2E 需真实窗口），命令见第 6 节。
- 不要为了通过测试而删除或弱化现有断言；行为有意变化时同步更新断言与说明。
- 新增素材引用时，必须同步更新 `ASSET_INDEX.md` 与 `docs/assets.manifest.json`（见第 5 节）。

---

## 5. 素材与索引协作

1. 补齐本地素材：按 `ASSET_INDEX.md` 的相对路径放置，运行：
   ```bash
   python tools/verify_assets.py
   python tools/verify_assets.py --all --inputs
   ```
2. 新增/替换素材后重新生成索引（需本地完整素材）：
   ```bash
   python tools/build_asset_index.py
   ```
   只提交 `ASSET_INDEX.md` 与 `docs/assets.manifest.json` 的文本变更；**不要**提交素材文件本身。
3. `chapter.json` 由私有脚本与素材生成，校验/重建命令：
   ```bash
   python tools/build_prologue_vn_data.py --check
   ```
   该文件被 `.gitignore` 排除；需要时由本地素材重建。历史初稿生成器 `tools/build_prologue_script.py` 已移除，`build_prologue_vn_data.py` 直接解析权威 `序章_演出脚本_初稿.md`；不要另行保存会覆盖该 Markdown 的生成器。
4. `ASSET_INDEX.md` 中的路径始终是**相对仓库根目录**的 POSIX 路径（`project/assets/ui/...`），不得写入本机绝对路径、用户名、桌面路径或机器名；`docs/assets.manifest.json` 字段 `paths_are_relative_to` 固定为 `repository root`。

---

## 6. 验证命令（提交前 / 合并前）

在仓库根目录执行（设 `GODOT` 为 Godot 4.7.2 可执行文件路径）：

```bash
# 静态检查（Python 工具）
python -m py_compile tools/build_asset_index.py tools/verify_assets.py tools/build_prologue_vn_data.py tools/build_hardened_apk.py tools/test_obfuscated_export.py

# 素材索引一致性（本地有完整素材时）
python tools/verify_assets.py

# 单脚本回归（全部 headless，共 14 个）
for f in tools/test_*.gd; do "$GODOT" --headless --path project --script "../$f"; done

# 真实窗口 E2E（需桌面会话）
"$GODOT" --path project --script ../tools/e2e_story_check.gd --audio-driver Dummy
"$GODOT" --path project --script ../tools/e2e_ui_check.gd --audio-driver Dummy

# 章节数据校验（需本地私有素材与 chapter.json）
python tools/build_prologue_vn_data.py --check
```

**验证口径**：
- 纯文档/配置：至少运行 `python tools/verify_assets.py`（无素材时确认失败原因仅是本地缺素材）和 `py_compile`。
- 功能改动：相关 `test_*.gd` + 对应 E2E；涉及 `chapter.json` 时加 `build_prologue_vn_data.py --check`。
- 合并回 `main` 后：重跑受影响的测试；最终答复必须写明实际执行的命令与退出码，未执行的验证不得写成已通过。

---

## 7. Review 规范

所有进入 `main` 的改动必须经过 review（至少 1 名非作者审阅；AI agent 生成内容同样适用）。

### 7.1 提交者提供的内容

PR/分支说明必须包含：

1. **目标**：一句话说明用户可见行为或仓库状态变化。
2. **变更清单**：按文件列出关键改动与原因。
3. **素材/许可影响**：是否新增或替换素材、是否修改 `ASSET_INDEX.md` / `docs/assets.manifest.json`、是否触碰许可边界。
4. **并行冲突**：是否修改共享文件、是否与其他进行中分支重叠；何时 rebase 到 `main`。
5. **验证证据**：实际运行的命令、退出码、结果摘要（截图/哈希如适用）。
6. **风险与未覆盖项**：平台差异、缺失素材、仅 headless 验证等。

### 7.2 Review 检查清单

- [ ] **正确性**：状态机、焦点、存档/读档、输入推进、面板开关等路径正确；边界（空槽位、缺失资源、Esc/取消、自动/快进）有处理。
- [ ] **素材与许可**：没有提交素材/剧情/密钥/构建产物；`.gitignore` 未被绕过；`export_presets.cfg` 无明文密码或机器绝对路径；索引与 `ASSET_INDEX.md` 同步。
- [ ] **可移植性**：无本机绝对路径、用户名或桌面路径；路径使用 `res://` 或仓库相对路径；Windows/POSIX 路径分隔符可兼容。
- [ ] **无冗余代码**：不保留其他游戏/其他项目的工具、文档、素材引用；不保留被替代的旧实现、死脚本（确属当前游戏的占位弹窗等产品行为除外）。
- [ ] **测试**：行为改动有对应断言；没有削弱/删除既有断言；测试隔离（`user://` 临时文件清理，不污染真实存档/设置）。
- [ ] **性能与资源**：不重复加载纹理、不在每帧分配大对象；新增 preload 路径存在且已加入素材索引。
- [ ] **文档**：`STATUS.md` 按 `AGENTS.md` 更新；`README.md` 面向协作者的运行/验证说明准确。
- [ ] **提交卫生**：一题一分支、提交信息可读、无临时文件/日志/截图入库。

### 7.3 常见拒绝原因

- 在 `main` 直接提交或快进合并破坏并行边界；
- 提交了 `assets/ui/**` 图片/音频/字体或 `chapter.json`、`export_presets.cfg` 密钥；
- 新增本机绝对路径或依赖未安装的特定工具链才能启动；
- 只改代码不更新索引导致 `verify_assets.py` 与实际素材不一致；
- 测试通过但删除了断言或跳过了失败测试。

---

## 8. 推送规范

### 8.1 推送前检查

```bash
git status --short                      # 只应有预期改动
git diff --check                        # 无空白错误
python tools/verify_assets.py           # 有素材时通过；无素材时仅报缺失
# 按第 6 节跑相关测试并记录退出码
```

- 确认暂存区**不含**素材、`chapter.json`、`.import`/`.uid`（除源码/场景自带 `.uid`）、密钥、`.godot/`、`build/`、`verification/`、`outputs/`、`tmp/`。
- 确认 `git log origin/main..HEAD` 只包含本分支的相关提交。

### 8.2 分支推送

```bash
git push -u origin feature/<主题>
```

- 只推送自己的分支，**不要**向 `main` 直接 push（除非你是集成负责人且已完成 `--no-ff` 合并与 `main` 复验）。
- 不改写已推送的共享分支历史；需要更新时用普通合并或经协调后的 rebase。
- 推送后在 PR/协作渠道附上：分支名、目标、变更摘要、验证命令与结果、是否触碰共享文件。

### 8.3 合并到 `main`

1. 由集成负责人执行：
   ```bash
   git checkout main
   git pull --ff-only
   git merge --no-ff feature/<主题> -m "merge: <主题>"
   ```
2. 在 `main` 重跑第 6 节中受影响的验证并记录退出码。
3. `git push origin main`；同步删除已合并的远端功能分支（`git push origin --delete feature/<主题>`）。
4. 若合并后发现失败：不要直接改写已推送历史；用新分支 `fix/...` 追加修复。

---

## 9. 发布与安全

- 发布 APK 使用 `python tools/build_hardened_apk.py`（需要自建模板与 Android 工具链）。密钥材料（`.export_tools/`）与 keystore 永不入库；通过 `--keystore`、`--keystore-user`、环境变量 `APK_KEYSTORE_PASSWORD`、`ANDROID_SDK_ROOT`、`JAVA_HOME` 注入。
- 安全相关脚本变更（`tools/harden_godot_source.py`、`tools/build_hardened_apk.py`、`tools/patch_hardened_apk.py`、`tools/test_obfuscated_export.py`）必须由熟悉签名与导出链的人复核，并记录使用的 Godot 版本与模板哈希。
- 不得在 issue/PR/日志里粘贴 keystore 密码、`pck.key`、签名凭据或完整私有剧本。
