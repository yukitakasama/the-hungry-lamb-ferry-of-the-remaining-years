# 第三方组件与许可说明

本仓库的**源代码**以 MIT 许可开源，见 `LICENSE`。但仓库中存在第三方组件与不属于开源许可范围的内容，分别说明如下。

## 1. 不在 MIT 许可范围内的内容

以下内容**不随本仓库分发**，也不在 MIT 许可范围内：

- **游戏素材**：`project/assets/ui/**` 下的图像、音频、字体、视频以及 `project/icon.png`（材质文件由 `.gitignore` 排除）。
- **游戏剧情内容**：`project/assets/ui/story/prologue/chapter.json`、`序章.txt`、`序章_演出脚本_初稿.md`、补图清单等。
- **其他项目素材**：`哀鸿素材/`、`哀鸿素材索引*`、`哀鸿素材视觉小说质检*`、`可复用背景图*`（仅本机保留，已被 `.gitignore` 排除）。
- **构建与验收产物**：`build/`、`verification/`、`outputs/`、`.export_tools/`、`.godot/`。

上述内容的版权归原权利人所有；本地协作时请确认拥有合法使用权，不要通过 `git add -f` 提交到公开仓库。素材的仓库相对路径、规格与校验值见 `ASSET_INDEX.md` 与 `docs/assets.manifest.json`。

## 2. 随仓库分发的第三方代码

### GDMaim 0.4.7（`project/addons/gdmaim/`）

- 用途：导出时把游戏脚本与回归脚本转换为随机化标识符的压缩二进制 `.gdc`；本仓库保留 Windows x64 编辑器与 Android arm64 运行所需组件，以及厂商提供的预编译原生库。
- 许可：MIT，见 `project/addons/gdmaim/LICENSE.md`。
- 其中 `gdbc` 原生组件的许可：MIT，见 `project/addons/gdmaim/gdbc/LICENSE.md`。
- 修改情况：按发布构建需要裁剪组件子集；未修改其许可声明。

### Ma Shan Zheng 字体许可文本

- `project/assets/ui/story/intro/OFL-MaShanZheng.txt`：SIL Open Font License 1.1 许可文本（字体文件 `MaShanZheng-Regular.ttf` 本身属于素材，不随仓库分发）。保留该文本用于履行该字体协作时的署名与许可说明；如需补齐字体文件，请从权利来源获取并同样遵守 OFL 1.1。

## 3. 参考实现与未分发资源

- 项目源码中的界面逻辑按公开可见的界面行为与本地私有素材还原重写；原始商业游戏及其素材、代码未包含在本仓库中。
- 任何未出现在 `LICENSE` 文本中的素材、文本、音频、视频、字体文件均不属于 MIT 授权范围。
