# 第三方组件与许可边界

本文件说明《饿殍：余生渡》仓库与构建产物中不同部分的许可范围。它不是法律意见；分发任何构建或素材前，请自行确认拥有相应权利。

## 1. 项目自有内容

本仓库中由项目作者创作的文档、界面/蓝图配置及其他工程配置，按根目录 [`LICENSE`](LICENSE) 的 MIT 许可提供（Copyright (c) 2027 饿殍：余生渡 contributors）。

MIT 许可只覆盖项目作者有权许可的内容，不覆盖下列任何第三方引擎、组件、素材、剧情、翻译或商标。

## 2. NarraLeaf Studio 与构建运行时

- 本项目使用 **NarraLeaf Studio** 制作。本地生产包记录的运行时版本为 `2.0.5`，项目引擎版本为 `1.5.0`。
- NarraLeaf Studio 游戏运行时及内置插件（如 Quick Save）按 **Mozilla Public License 2.0（MPL-2.0）** 分发。源码与版本标签见 <https://github.com/NarraLeaf/NarraLeaf-Studio/tree/v2.0.5>，许可文本见 <https://mozilla.org/MPL/2.0/>。
- **引擎与运行时源码不在本仓库中**，本仓库只包含用 Studio 作者的数据文件。MIT 不适用于 NarraLeaf Studio 或其运行时。
- 本地 `.nlstudio/` 与 `dist/` 中的构建会打包 NarraLeaf Studio 运行时及若干第三方 npm/原生依赖。每个构建附带生成的 `THIRD-PARTY-NOTICES.txt`，列明当时打入的包、版本、许可证、源码地址与许可文本；它们不属于 Git 跟踪内容。分发构建时必须保留并遵守这些声明，不能把本仓库的 MIT `LICENSE` 当作整个成品的许可证。

## 3. 随仓库分发的 NarraLeaf Skills 与 MCP 配置模板

- `agent/narraleaf-skills/` 是 NarraLeaf Studio 官方 Agent Skill（`narraleaf-make-game`）、参考目录、使用说明与各 MCP 客户端配置模板的未修改快照。
- 来源：<https://github.com/NarraLeaf/NarraLeaf-Studio> 的 `resources/agent/skills/`，标签 `v2.0.5`，commit `3b2a3689d76b5dd7f0c38aae12dd382725bc6719`。仓库路径、固定版本与逐文件 SHA-256 见 [`agent/UPSTREAM.json`](agent/UPSTREAM.json)，接入说明见 [`agent/README.md`](agent/README.md)。
- 许可：**MIT**，Copyright (c) 2026 NarraLeaf；许可原文保存在 [`agent/narraleaf-skills/LICENSE`](agent/narraleaf-skills/LICENSE)。该许可不覆盖 NarraLeaf Studio 游戏运行时（MPL-2.0）、游戏素材或本项目自己的内容。
- 随附的 MCP 配置只是连接模板，内容为占位符，不包含真实令牌、Studio 可执行程序或引擎二进制。接入后生成的本机配置与令牌不属于本仓库，不得提交。
- 上游文件只做整版本同步，不在此目录内夹带项目说明或修改。项目自己的接入指南、仓库契约、CI 测试与上游清单生成脚本由本项目维护，按根 [`LICENSE`](LICENSE) 的 MIT 许可提供。

## 4. 游戏素材、剧情与翻译

以下内容不随本仓库分发，也不在 MIT 许可范围内：

- `assets/` 中的图像、音频、字体、视频及其元数据、分组与顺序文件；
- `resources/characters/` 中烘焙的角色头像/资源；
- `editor/story/stories/` 中的完整剧情正文，以及 `editor/localization/` 中的翻译全文；
- `.nlstudio/` 与 `dist/` 中打包了上述内容或运行时依赖的暂存、构建、APK、Web、Windows 文件。

这些内容的版权归各自权利人所有。项目作为《饿殍：明末千里行》的非官方同人二创，不主张对原作名称、角色、剧情、美术、音乐、字体或商标拥有权利；本地持有或构建不等于获得向公众再分发的授权。公开仓库不包含它们；如未来要发布可玩版本，应另行确认所有素材、字体、剧情与引擎运行时的再分发条件并随成品附上所需声明。

## 5. 历史版本

旧 Godot 4.7.2 版本及其 GDMaim 等组件的源码/许可见 Git 历史。迁移后的 `main` 不再包含这些文件，也不再把 GDMaim、Godot 或自编译脚本作为现行依赖。历史提交中原有的许可声明不因迁移而失效。
