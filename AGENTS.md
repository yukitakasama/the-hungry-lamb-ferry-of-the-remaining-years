# 项目记忆与协作约定（AI agent / 协作者入口）

开始任务前必须先读：`CONTRIBUTING.md`、`ASSET_INDEX.md`、`STATUS.md`。本文件只保留必要的协作约定与快速定位；详细规范以 `CONTRIBUTING.md` 为准。

## 仓库定位

- 开源范围（MIT）：`project/scripts/`、`project/scenes/`、Shader、`tools/`、测试、文档、`ASSET_INDEX.md`、`docs/assets.manifest.json`。
- **不随仓库分发**：所有图像/音频/字体/视频素材（`project/assets/ui/**`、`project/icon.png`）、剧情文本、`chapter.json`、`哀鸿素材/` 等其他项目素材、`.godot/`、`.export_tools/`、`build/`、`verification/`、`outputs/`、密钥与 keystore。
- 路径统一相对**仓库根目录**；禁止写入本机绝对路径、用户名、桌面路径或机器名。

## 常用命令

- 校验本地素材：`python tools/verify_assets.py`（`--all --inputs` 检查可选素材与私有输入）
- 重建索引（有完整本地素材时）：`python tools/build_asset_index.py`，只提交生成的 `ASSET_INDEX.md` 与 `docs/assets.manifest.json`
- 章节数据校验：`python tools/build_prologue_vn_data.py --check`（需要本地私有输入）
- 回归：`tools/test_*.gd`（headless）、`tools/e2e_story_check.gd` / `e2e_ui_check.gd`（真实窗口）
- 详见 `CONTRIBUTING.md` 第 6 节。

## 分支、并行与推送

1. `main` 只保留可运行、已验证的集成分支；不直接在 `main` 开发。
2. 分支命名：`feature/<主题>`、`fix/<主题>`、`chore/<主题>`；一分支一主题。
3. 并行任务按文件所有权划分；共享文件（`README.md`、`STATUS.md`、`AGENTS.md`、`CONTRIBUTING.md`、`ASSET_INDEX.md`、`docs/assets.manifest.json`、`project/project.godot`、`project/export_presets.cfg`、`.gitignore`）由集成负责人最终修改；多人/多 agent 使用独立 worktree。
4. 合并回 `main` 用 `git merge --no-ff <分支>`；合并后在 `main` 重跑受影响测试。
5. 不推送包含素材/密钥/构建产物/`chapter.json` 的提交；不得 `git add -f` 绕过 `.gitignore`。
6. 推送前执行 `git diff --check`、`python tools/verify_assets.py`、相关回归并记录退出码；不得强制推送已共享历史。
7. Review 清单见 `CONTRIBUTING.md` 第 7 节；至少 1 名非作者审阅。

## 冗余代码原则

- 只保留《饿殍：余生渡》游戏运行与协作必需的代码、测试、工具。
- 其他游戏/项目移植来的素材索引、质检、下载、夸克、哀鸿素材处理脚本与文档已移除；不要重新引入。
- 历史初稿生成器 `tools/build_prologue_script.py` 已删除，`tools/build_prologue_vn_data.py` 自带数据模型，直接解析权威 `序章_演出脚本_初稿.md`。
- 新增代码前先检查是否已有可复用实现，避免第二套约定。

## 每次任务结束时

1. 更新 `STATUS.md`：状态快照日期、当前结论/能力范围/边界、最近记录（实际执行的验证命令与退出码；未执行不得写成通过）。
2. 产物变化时更新路径、大小、时间、SHA-256；失效产物标为历史产物。
3. 最终答复写清：改了什么、如何验证（命令 + 结果）、仍有哪些限制。
