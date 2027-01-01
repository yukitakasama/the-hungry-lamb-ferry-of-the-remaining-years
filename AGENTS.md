# AI agent 协作入口

开始前先读 [`CONTRIBUTING.md`](CONTRIBUTING.md)、[`docs/NARRALEAF_PROJECT.md`](docs/NARRALEAF_PROJECT.md) 和 [`STATUS.md`](STATUS.md)。本文件只列必须遵守的硬约束；详细规范以 `CONTRIBUTING.md` 为准。

## 仓库定位

- 这是《饿殍：余生渡》的 **NarraLeaf Studio** 工程配置与文档仓库，当前版本基于引擎 `1.5.0` / 游戏运行时 `2.0.5` / 项目 `1.0.0`，不再使用 Godot 或 GDScript 工具链。
- 公开仓库只跟踪白名单里的工程配置与文档。`assets/`、`resources/characters/`、`editor/story/stories/`、`editor/localization/`、`.nlstudio/`、`.lore/`、`dist/` 都是本地私有/生成内容，已被 `.gitignore` 排除。
- 路径只写仓库相对路径；不要在任何入库文件中写本机绝对路径、用户名、主机名、联系邮箱、令牌或会话标识。

## 编辑边界

1. **不要手改工程内容。** 剧情、界面、蓝图、角色、变量、设置与素材导入必须通过 NarraLeaf Studio 的编辑接口完成；`.nlproj` 是二进制，JSON 中的 ID、蓝图归属和资源引用互相耦合。
2. **不要直接改 `.lore/` 或 `.nlstudio/`。** 前者是 Studio 内部本地版本库，后者是会话/构建缓存。`.loreignore` 是 Studio 生成的规则，Git 不读取它。
3. **不要绕过发布边界。** 禁用 `git add -f`、Git LFS、压缩包或编码规避把素材、完整剧情、翻译全文、构建物、`.lore/config.toml` 或会话日志加入暂存区。
4. 公开克隆只能直接处理文档与仓库规则。需要运行预览、导出或游戏流程验证时，让项目所有者在**完整私有工作区**操作；不要伪造缺失素材或把占位物提交进公开仓库。
5. 不改变远端仓库可见性、不发布 Release、不写 GitHub 仓库描述或主题，除非用户当前请求明确要求。本次迁移的授权已限定在新引擎配置/文档与 `origin` 绑定。

## Git 与验证

- 已有远端 `origin` 指向 `yukitakasama/the-hungry-lamb-ferry-of-the-remaining-years`；`main` 跟踪 `origin/main`。不强制推送、不重写共享历史。
- 提交前运行 `git status --short`、`git ls-files`、`git diff --cached --check`，确认暂存区无私有内容。
- 文档中的结构数字来自实际文件；验证结论只写实际执行过的命令和结果。没有重跑游戏/构建就写“未验证”，不要把旧 APK 存在说成当前真机验收。
- 每次任务结束更新 `STATUS.md` 的日期、状态、实际验证及限制（若任务改变状态），并在最终答复说明改了什么、怎样验证、还缺什么。
